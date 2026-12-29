import '../graph/workflow_graph_processor.dart';
import '../model/workflow_model.dart';

enum WorkflowIssueSeverity { error, warning }

final class WorkflowValidationIssue {
  const WorkflowValidationIssue({required this.ruleId, required this.message, required this.severity, this.elementId});
  final String ruleId;
  final String message;
  final WorkflowIssueSeverity severity;
  final String? elementId;
}

final class WorkflowValidator {
  const WorkflowValidator({this.policy = const PortCompatibilityPolicy()});
  final PortCompatibilityPolicy policy;

  List<WorkflowValidationIssue> validate(WorkflowDocument doc, WorkflowNodeCatalog catalog) {
    final issues = <WorkflowValidationIssue>[];
    final varNames = doc.variables.map((v) => v.name).toSet();
    final varRe = RegExp(r'\{\{\s*([A-Za-z0-9_]+)\s*\}\}');

    for (final n in doc.nodes) {
      final def = catalog.get(n.definitionId);
      if (def == null) {
        issues.add(WorkflowValidationIssue(ruleId: 'wf-unknown-def', message: 'Unknown node type "${n.definitionId}".', severity: WorkflowIssueSeverity.warning, elementId: n.id));
        continue;
      }
      for (final f in def.properties) {
        final v = n.properties[f.key];
        if (f.required && (v == null || '$v'.trim().isEmpty)) {
          issues.add(WorkflowValidationIssue(ruleId: 'wf-missing-prop', message: 'Node "${n.title}" missing required property "${f.label}".', severity: WorkflowIssueSeverity.warning, elementId: n.id));
        }
        if (v is String) {
          for (final m in varRe.allMatches(v)) {
            final name = m.group(1)!;
            if (!varNames.contains(name)) {
              issues.add(WorkflowValidationIssue(ruleId: 'wf-unknown-var', message: 'Node "${n.title}" references undefined variable "{{$name}}".', severity: WorkflowIssueSeverity.warning, elementId: n.id));
            }
          }
        }
      }
    }

    final srcPortCounts = <String, int>{};
    final tgtPortCounts = <String, int>{};
    for (final e in doc.edges) {
      final src = doc.nodeById(e.sourceNodeId);
      final tgt = doc.nodeById(e.targetNodeId);
      if (src == null || tgt == null) {
        issues.add(WorkflowValidationIssue(ruleId: 'wf-dangling-edge', message: 'Edge "${e.id}" references missing node.', severity: WorkflowIssueSeverity.error, elementId: e.id));
        continue;
      }
      final sp = catalog.get(src.definitionId)?.portById(e.sourcePortId);
      final tp = catalog.get(tgt.definitionId)?.portById(e.targetPortId);
      if (sp != null && tp != null && !policy.isCompatible(sp.dataType, tp.dataType)) {
        issues.add(WorkflowValidationIssue(ruleId: 'wf-port-type', message: 'Incompatible port types (${sp.dataType} -> ${tp.dataType}).', severity: WorkflowIssueSeverity.error, elementId: e.id));
      }
      final sk = '${e.sourceNodeId}::${e.sourcePortId}';
      srcPortCounts[sk] = (srcPortCounts[sk] ?? 0) + 1;
      if (sp != null && !sp.multiple && srcPortCounts[sk]! > 1) {
        issues.add(WorkflowValidationIssue(ruleId: 'wf-port-multiplicity', message: 'Output port "${sp.name}" on "${src.title}" allows only one connection.', severity: WorkflowIssueSeverity.error, elementId: e.id));
      }
      final tk = '${e.targetNodeId}::${e.targetPortId}';
      tgtPortCounts[tk] = (tgtPortCounts[tk] ?? 0) + 1;
      if (tp != null && !tp.multiple && tgtPortCounts[tk]! > 1) {
        issues.add(WorkflowValidationIssue(ruleId: 'wf-port-multiplicity', message: 'Input port "${tp.name}" on "${tgt.title}" allows only one connection.', severity: WorkflowIssueSeverity.error, elementId: e.id));
      }
    }

    if (const WorkflowGraphProcessor().hasDisallowedCycle(doc, catalog)) {
      issues.add(const WorkflowValidationIssue(ruleId: 'wf-cycle', message: 'Workflow contains a cycle without a loop node.', severity: WorkflowIssueSeverity.error));
    }
    return issues;
  }
}
