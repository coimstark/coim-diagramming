import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_workflow_modeler/coim_workflow_modeler.dart';

final class WorkflowCollabAdapter implements CollabDomainAdapter {
  WorkflowCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTx;
  }

  final HeadlessWorkflowModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final int Function() _revisionProvider;
  void Function(int, List<Map<String, Object?>>, List<DiagramElement>, String)? _previousHook;
  void Function(CollabOperation)? _onLocalOp;
  bool _suppress = false;
  int _seq = 0;

  @override
  String get domain => 'workflow';
  @override
  String get snapshotFormat => 'workflow-json';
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
          final next = const WorkflowJsonCodec().decode(m.payload['json']! as String);
          modeler.workflowModeling.mutate('collab.remote', (draft) {
            draft
              ..name = next.name
              ..variables.clear()
              ..variables.addAll(next.variables)
              ..groups.clear()
              ..groups.addAll(next.groups)
              ..nodes.clear()
              ..nodes.addAll(next.nodes)
              ..edges.clear()
              ..edges.addAll(next.edges);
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
      if (act['command'] == 'workflow.model.mutate') {
        final ctx = act['context'] as Map<String, Object?>? ?? const {};
        if (ctx['__after'] is WorkflowDocument) {
          muts.add(DomainCustomMutation(domain: 'workflow', action: 'documentReplace', payload: {'json': const WorkflowJsonCodec().encode(ctx['__after']! as WorkflowDocument, pretty: false)}));
        }
        if (ctx['__before'] is WorkflowDocument) {
          invs.add(DomainCustomMutation(domain: 'workflow', action: 'documentReplace', payload: {'json': const WorkflowJsonCodec().encode(ctx['__before']! as WorkflowDocument, pretty: false)}));
        }
      }
    }
    if (muts.isEmpty) return;
    _onLocalOp?.call(CollabOperation(
      opId: '${clientId}_wf_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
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
