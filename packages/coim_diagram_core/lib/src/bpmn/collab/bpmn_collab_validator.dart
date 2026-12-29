import '../../collab.dart';

/// Rejects BPMN operations that reference deleted elements or containers.
final class BpmnCollabValidator implements CollabDomainValidator {
  const BpmnCollabValidator();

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
        } else if (m is CreateElementMutation) {
          // Undoing a deletion recreates the element under the same ID.
          deleted.remove(m.elementId);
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
      if (m is CreateElementMutation) deleted.remove(m.elementId);
    }
    return CollabValidationResult(structuralErrors: errors);
  }
}
