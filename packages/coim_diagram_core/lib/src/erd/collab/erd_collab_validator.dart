import '../../collab.dart';

/// Server-side structural validator for ERD collaboration rooms.
final class ErdCollabValidator implements CollabDomainValidator {
  const ErdCollabValidator();

  @override
  String get domain => 'erd';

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
        } else if (m is CreateElementMutation) {
          // Undoing a deletion recreates the table under the same ID.
          deleted.remove(m.elementId);
        }
      }
    }
    for (final m in operation.mutations) {
      if (m is CreateElementMutation) deleted.remove(m.elementId);
      if (m is CreateConnectionMutation &&
          (deleted.contains(m.sourceId) || deleted.contains(m.targetId))) {
        errors.add('Relationship "${m.connectionId}" targets a deleted table.');
      }
    }
    return CollabValidationResult(structuralErrors: errors);
  }
}
