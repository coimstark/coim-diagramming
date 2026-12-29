import '../protocol/collab_types.dart';

/// Authoritative check a collaboration server runs before committing an
/// operation to a room of the matching [domain].
abstract interface class CollabDomainValidator {
  String get domain;
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  });
}
