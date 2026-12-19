import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

final class WorkflowCollabServerValidator implements CollabServerDomainValidator {
  const WorkflowCollabServerValidator();
  @override
  String get domain => 'workflow';
  @override
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  }) => const CollabValidationResult();
}
