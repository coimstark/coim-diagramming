import '../model/flowchart_model.dart';

enum FlowchartIssueSeverity { error, warning }

final class FlowchartValidationIssue {
  const FlowchartValidationIssue({
    required this.ruleId,
    required this.message,
    required this.severity,
    this.elementId,
  });
  final String ruleId;
  final String message;
  final FlowchartIssueSeverity severity;
  final String? elementId;
}

final class FlowchartValidator {
  const FlowchartValidator();

  List<FlowchartValidationIssue> validate(FlowchartDocument doc) {
    final issues = <FlowchartValidationIssue>[];
    final ids = doc.nodes.map((n) => n.id).toSet();
    final outDeg = <String, int>{for (final n in doc.nodes) n.id: 0};
    final inDeg = <String, int>{for (final n in doc.nodes) n.id: 0};

    for (final e in doc.edges) {
      if (!ids.contains(e.sourceId) || !ids.contains(e.targetId)) {
        issues.add(
          FlowchartValidationIssue(
            ruleId: 'fc-dangling-edge',
            message: 'Edge "${e.id}" references a missing node.',
            severity: FlowchartIssueSeverity.error,
            elementId: e.id,
          ),
        );
      } else {
        outDeg[e.sourceId] = (outDeg[e.sourceId] ?? 0) + 1;
        inDeg[e.targetId] = (inDeg[e.targetId] ?? 0) + 1;
      }
    }

    for (final n in doc.nodes) {
      if (n.kind == FlowchartNodeKind.decision && (outDeg[n.id] ?? 0) < 2) {
        issues.add(
          FlowchartValidationIssue(
            ruleId: 'fc-decision-branches',
            message: 'Decision "${n.label}" should have at least 2 outgoing branches.',
            severity: FlowchartIssueSeverity.warning,
            elementId: n.id,
          ),
        );
      }
      if (n.kind != FlowchartNodeKind.terminator &&
          (inDeg[n.id] ?? 0) == 0 &&
          (outDeg[n.id] ?? 0) == 0 &&
          doc.nodes.length > 1) {
        issues.add(
          FlowchartValidationIssue(
            ruleId: 'fc-isolated-node',
            message: 'Node "${n.label}" is disconnected.',
            severity: FlowchartIssueSeverity.warning,
            elementId: n.id,
          ),
        );
      }
    }
    return issues;
  }
}
