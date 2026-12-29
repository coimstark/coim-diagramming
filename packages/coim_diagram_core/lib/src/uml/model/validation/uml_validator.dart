import '../model/uml_model.dart';

enum UmlIssueSeverity { error, warning }

final class UmlValidationIssue {
  const UmlValidationIssue({
    required this.ruleId,
    required this.message,
    required this.severity,
    this.diagramId,
    this.elementId,
  });

  final String ruleId;
  final String message;
  final UmlIssueSeverity severity;
  final String? diagramId;
  final String? elementId;
}

/// Validates semantic integrity across shared [UmlModel] elements and all
/// 14 diagram views.
final class UmlValidator {
  const UmlValidator();

  List<UmlValidationIssue> validate(UmlModel model) {
    final issues = <UmlValidationIssue>[];
    final elIds = model.elements.map((e) => e.id).toSet();
    final relIds = model.relationships.map((r) => r.id).toSet();

    for (final r in model.relationships) {
      if (!elIds.contains(r.sourceId) || !elIds.contains(r.targetId)) {
        issues.add(
          UmlValidationIssue(
            ruleId: 'uml-dangling-relationship',
            message: 'Relationship "${r.id}" references a missing element.',
            severity: UmlIssueSeverity.error,
            elementId: r.id,
          ),
        );
      }
      if (r.kind == UmlRelationshipKind.generalization && r.sourceId == r.targetId) {
        issues.add(
          UmlValidationIssue(
            ruleId: 'uml-self-inheritance',
            message: 'Element "${r.sourceId}" cannot generalize itself.',
            severity: UmlIssueSeverity.error,
            elementId: r.id,
          ),
        );
      }
    }

    for (final d in model.diagrams) {
      for (final n in d.nodes) {
        if (!elIds.contains(n.elementId)) {
          issues.add(
            UmlValidationIssue(
              ruleId: 'uml-missing-node-ref',
              message: 'Diagram "${d.name}" references missing element "${n.elementId}".',
              severity: UmlIssueSeverity.error,
              diagramId: d.id,
              elementId: n.elementId,
            ),
          );
        }
      }
      for (final e in d.edges) {
        if (!relIds.contains(e.relationshipId)) {
          issues.add(
            UmlValidationIssue(
              ruleId: 'uml-missing-edge-ref',
              message: 'Diagram "${d.name}" references missing relationship "${e.relationshipId}".',
              severity: UmlIssueSeverity.error,
              diagramId: d.id,
              elementId: e.relationshipId,
            ),
          );
        }
      }
      if (d.kind == UmlDiagramKind.sequenceDiagram &&
          d.nodes.every((n) => model.elementById(n.elementId)?.kind != UmlElementKind.lifeline)) {
        issues.add(
          UmlValidationIssue(
            ruleId: 'uml-seq-no-lifeline',
            message: 'Sequence diagram "${d.name}" has no lifelines.',
            severity: UmlIssueSeverity.warning,
            diagramId: d.id,
          ),
        );
      }
      if (d.kind == UmlDiagramKind.stateMachineDiagram &&
          d.nodes.every((n) => model.elementById(n.elementId)?.kind != UmlElementKind.stateInitial)) {
        issues.add(
          UmlValidationIssue(
            ruleId: 'uml-sm-no-initial',
            message: 'State machine "${d.name}" has no initial pseudostate.',
            severity: UmlIssueSeverity.warning,
            diagramId: d.id,
          ),
        );
      }
    }
    return issues;
  }
}
