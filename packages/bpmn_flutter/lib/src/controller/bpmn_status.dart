/// Semantic execution / monitoring status attached to a BPMN element via
/// [BpmnModelerController.markElement].
enum BpmnElementStatus {
  active,
  completed,
  error,
  warning,
  pending,
  skipped,
}

/// Change notification emitted by [BpmnModelerController.changes].
final class BpmnDocumentChangeEvent {
  BpmnDocumentChangeEvent({
    required this.command,
    this.isUndo = false,
    this.isRedo = false,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  final String command;
  final bool isUndo;
  final bool isRedo;
  final DateTime timestamp;
}
