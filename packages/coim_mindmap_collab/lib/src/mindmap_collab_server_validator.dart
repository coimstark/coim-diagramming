import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

final class MindMapCollabServerValidator implements CollabServerDomainValidator {
  const MindMapCollabServerValidator();
  @override
  String get domain => 'mindmap';
  @override
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  }) => const CollabValidationResult();
}
