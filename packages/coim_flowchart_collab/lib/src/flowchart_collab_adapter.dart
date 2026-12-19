import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_flowchart_modeler/coim_flowchart_modeler.dart';

final class FlowchartCollabAdapter implements CollabDomainAdapter {
  FlowchartCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTransactionCommitted;
  }

  final HeadlessFlowchartModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final int Function() _revisionProvider;
  void Function(int, List<Map<String, Object?>>, List<DiagramElement>, String)? _previousHook;
  void Function(CollabOperation operation)? _onLocalOp;
  bool _suppress = false;
  int _seq = 0;

  @override
  String get domain => 'flowchart';
  @override
  String get snapshotFormat => 'flowchart-json';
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
  Set<String> elementIds() => modeler.document?.allIds ?? const <String>{};
  @override
  Map<String, String?> parentMap() => <String, String?>{
    for (final n in modeler.document?.nodes ?? const <FlowchartNode>[]) n.id: n.groupId ?? n.laneId,
  };
  @override
  CollabValidationResult validateOperation(CollabOperation op) => CollabValidationResult(
    lintWarnings: modeler.validate().map((i) => '${i.ruleId}: ${i.message}').toList(),
  );
  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    _suppress = true;
    try {
      for (final m in operation.mutations) {
        if (m is DomainCustomMutation && m.action == 'documentReplace' && m.payload['json'] is String) {
          final next = const FlowchartJsonCodec().decode(m.payload['json']! as String);
          modeler.flowchartModeling.mutate('collab.remote', (draft) {
            draft
              ..name = next.name
              ..direction = next.direction
              ..swimlanes.clear()
              ..swimlanes.addAll(next.swimlanes)
              ..groups.clear()
              ..groups.addAll(next.groups)
              ..nodes.clear()
              ..nodes.addAll(next.nodes)
              ..edges.clear()
              ..edges.addAll(next.edges);
          });
        } else if (m is DeleteElementMutation) {
          modeler.flowchartModeling.deleteElement(m.elementId);
        }
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      _suppress = false;
    }
  }

  void _handleTransactionCommitted(int txId, List<Map<String, Object?>> actions, List<DiagramElement> dirty, String trigger) {
    _previousHook?.call(txId, actions, dirty, trigger);
    if (_suppress || _onLocalOp == null || trigger == 'undo') return;
    final muts = <CollabMutation>[];
    final invs = <CollabMutation>[];
    for (final act in actions) {
      if (act['command'] == 'flowchart.model.mutate') {
        final ctx = act['context'] as Map<String, Object?>? ?? const {};
        final after = ctx['__after'];
        final before = ctx['__before'];
        if (after is FlowchartDocument) {
          muts.add(DomainCustomMutation(domain: 'flowchart', action: 'documentReplace', payload: {'json': const FlowchartJsonCodec().encode(after, pretty: false)}));
        }
        if (before is FlowchartDocument) {
          invs.add(DomainCustomMutation(domain: 'flowchart', action: 'documentReplace', payload: {'json': const FlowchartJsonCodec().encode(before, pretty: false)}));
        }
      }
    }
    if (muts.isEmpty) return;
    _onLocalOp?.call(CollabOperation(
      opId: '${clientId}_fc_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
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
