import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

/// Server-side structural validator for DMN collaboration rooms.
final class DmnCollabServerValidator implements CollabServerDomainValidator {
  const DmnCollabServerValidator();

  @override
  String get domain => 'dmn';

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
        errors.add(
          'DMN requirement "${m.connectionId}" targets a deleted DRD element.',
        );
      }
    }
    return CollabValidationResult(structuralErrors: errors);
  }
}
