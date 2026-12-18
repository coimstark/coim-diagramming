import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

/// Server-side structural validator for BPMN collaboration rooms plugged into
/// `CollabServer` without coupling `coim_collab_server` to BPMN packages.
final class BpmnCollabServerValidator implements CollabServerDomainValidator {
  const BpmnCollabServerValidator();

  @override
  String get domain => 'bpmn';

  @override
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  }) {
    final errors = <String>[];
    final deleted = <String>{};
    for (final op in committedOps) {
      for (final m in op.mutations) {
        if (m is DeleteElementMutation) {
          deleted.add(m.elementId);
          deleted.addAll(m.cascadeChildIds);
        }
      }
    }

    for (final m in operation.mutations) {
      if (m is CreateConnectionMutation &&
          (deleted.contains(m.sourceId) || deleted.contains(m.targetId))) {
        errors.add('Connection "${m.connectionId}" references a deleted node.');
      }
      if (m is CreateElementMutation && deleted.contains(m.parentId)) {
        errors.add('Element "${m.elementId}" targets a deleted container.');
      }
    }
    return CollabValidationResult(structuralErrors: errors);
  }
}
