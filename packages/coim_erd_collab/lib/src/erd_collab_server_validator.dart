import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

/// Server-side structural validator for ERD collaboration rooms.
final class ErdCollabServerValidator implements CollabServerDomainValidator {
  const ErdCollabServerValidator();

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
        if (m is DeleteElementMutation) deleted.add(m.elementId);
      }
    }
    for (final m in operation.mutations) {
      if (m is CreateConnectionMutation &&
          (deleted.contains(m.sourceId) || deleted.contains(m.targetId))) {
        errors.add('Relationship "${m.connectionId}" targets a deleted table.');
      }
    }
    return CollabValidationResult(structuralErrors: errors);
  }
}
