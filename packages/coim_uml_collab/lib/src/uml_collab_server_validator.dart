import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

final class UmlCollabServerValidator implements CollabServerDomainValidator {
  const UmlCollabServerValidator();

  @override
  String get domain => 'uml';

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
        errors.add('UML relationship "${m.connectionId}" references a deleted element.');
      }
    }
    return CollabValidationResult(structuralErrors: errors);
  }
}
