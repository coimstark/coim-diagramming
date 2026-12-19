import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

final class FlowchartCollabServerValidator implements CollabServerDomainValidator {
  const FlowchartCollabServerValidator();

  @override
  String get domain => 'flowchart';

  @override
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  }) {
    final deleted = <String>{};
    for (final op in committedOps) {
      for (final m in op.mutations) {
        if (m is DeleteElementMutation) deleted.add(m.elementId);
      }
    }
    final errors = <String>[
      for (final m in operation.mutations)
        if (m is CreateConnectionMutation && (deleted.contains(m.sourceId) || deleted.contains(m.targetId)))
          'Flowchart edge "${m.connectionId}" references a deleted node.',
    ];
    return CollabValidationResult(structuralErrors: errors);
  }
}
