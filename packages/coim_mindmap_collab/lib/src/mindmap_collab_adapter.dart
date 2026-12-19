import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_mindmap_modeler/coim_mindmap_modeler.dart';

final class MindMapCollabAdapter implements CollabDomainAdapter {
  MindMapCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTx;
  }

  final HeadlessMindMapModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final int Function() _revisionProvider;
  void Function(int, List<Map<String, Object?>>, List<DiagramElement>, String)? _previousHook;
  void Function(CollabOperation)? _onLocalOp;
  bool _suppress = false;
  int _seq = 0;

  @override
  String get domain => 'mindmap';
  @override
  String get snapshotFormat => 'mindmap-json';
  @override
  set onLocalOperation(void Function(CollabOperation)? cb) => _onLocalOp = cb;
  @override
  String exportSnapshot() => modeler.exportJson(pretty: false);
  @override
  void importSnapshot(String s) {
    _suppress = true;
    try {
      modeler.importJson(s);
    } finally {
      _suppress = false;
    }
  }
  @override
  Set<String> elementIds() => modeler.document?.allIds ?? const {};
  @override
  Map<String, String?> parentMap() => const {};
  @override
  CollabValidationResult validateOperation(CollabOperation op) => const CollabValidationResult();
  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    _suppress = true;
    try {
      for (final m in operation.mutations) {
        if (m is DomainCustomMutation && m.action == 'documentReplace' && m.payload['json'] is String) {
          final next = const MindMapJsonCodec().decode(m.payload['json']! as String);
          modeler.mindMapModeling.mutate('collab.remote', (draft) {
            draft
              ..layoutMode = next.layoutMode
              ..root = next.root
              ..relationships.clear()
              ..relationships.addAll(next.relationships);
          });
        }
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      _suppress = false;
    }
  }

  void _handleTx(int txId, List<Map<String, Object?>> actions, List<DiagramElement> dirty, String trigger) {
    _previousHook?.call(txId, actions, dirty, trigger);
    if (_suppress || _onLocalOp == null || trigger == 'undo') return;
    final muts = <CollabMutation>[];
    final invs = <CollabMutation>[];
    for (final act in actions) {
      if (act['command'] == 'mindmap.model.mutate') {
        final ctx = act['context'] as Map<String, Object?>? ?? const {};
        if (ctx['__after'] is MindMapDocument) {
          muts.add(DomainCustomMutation(domain: 'mindmap', action: 'documentReplace', payload: {'json': const MindMapJsonCodec().encode(ctx['__after']! as MindMapDocument, pretty: false)}));
        }
        if (ctx['__before'] is MindMapDocument) {
          invs.add(DomainCustomMutation(domain: 'mindmap', action: 'documentReplace', payload: {'json': const MindMapJsonCodec().encode(ctx['__before']! as MindMapDocument, pretty: false)}));
        }
      }
    }
    if (muts.isEmpty) return;
    _onLocalOp?.call(CollabOperation(
      opId: '${clientId}_mm_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
      clientId: clientId,
      userId: userId,
      documentId: documentId,
      baseRevision: _revisionProvider(),
      timestampUtc: DateTime.now().toUtc(),
      mutations: muts,
      inverseMutations: invs.isEmpty ? null : invs,
    ));
  }

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
