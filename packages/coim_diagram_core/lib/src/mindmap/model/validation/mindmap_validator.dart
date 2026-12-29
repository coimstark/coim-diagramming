import '../model/mindmap_model.dart';

final class MindMapValidationIssue {
  const MindMapValidationIssue({required this.ruleId, required this.message, this.elementId});
  final String ruleId;
  final String message;
  final String? elementId;
}

final class MindMapValidator {
  const MindMapValidator();

  List<MindMapValidationIssue> validate(MindMapDocument doc) {
    final issues = <MindMapValidationIssue>[];
    final topicIds = <String>{};
    doc.root.collectIds(topicIds);
    for (final r in doc.relationships) {
      if (!topicIds.contains(r.sourceId) || !topicIds.contains(r.targetId)) {
        issues.add(MindMapValidationIssue(ruleId: 'mm-dangling-rel', message: 'Relationship "${r.id}" targets missing topic.', elementId: r.id));
      }
    }
    return issues;
  }
}
