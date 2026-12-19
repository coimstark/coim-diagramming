import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';

import 'workflow_collab_mutations.dart';

final class WorkflowCollabServerValidator
    implements CollabServerDomainValidator {
  const WorkflowCollabServerValidator({
    this.catalog,
    this.policy = const PortCompatibilityPolicy(),
  });

  final WorkflowNodeCatalog? catalog;
  final PortCompatibilityPolicy policy;

  @override
  String get domain => 'workflow';

  @override
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  }) {
    final effCatalog = catalog ?? WorkflowNodeCatalog();
    WorkflowDocument workingDoc;
    try {
      workingDoc =
          latestSnapshot != null && latestSnapshot.serializedDocument.isNotEmpty
          ? const WorkflowJsonCodec().decode(latestSnapshot.serializedDocument)
          : WorkflowDocument(id: operation.documentId);
    } catch (_) {
      workingDoc = WorkflowDocument(id: operation.documentId);
    }

    final baseRev = latestSnapshot?.revision ?? 0;
    for (final op in committedOps) {
      final rev = op.serverRevision;
      if (rev != null && rev <= baseRev) continue;
      for (final m in op.mutations) {
        try {
          applyWorkflowMutation(workingDoc, m);
        } catch (_) {
          // Best-effort reconstruction from prior committed ops.
        }
      }
    }

    return validateWorkflowOperation(
      operation: operation,
      workingDoc: workingDoc,
      catalog: effCatalog,
      policy: policy,
    );
  }
}
