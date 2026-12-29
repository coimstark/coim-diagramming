import '../model/dmn_model.dart';

enum DmnValidationSeverity { error, warning, info }

/// Structured validation finding produced by [DmnValidator].
final class DmnValidationIssue {
  const DmnValidationIssue({
    required this.ruleId,
    required this.severity,
    required this.message,
    this.elementId,
  });

  final String ruleId;
  final DmnValidationSeverity severity;
  final String message;
  final String? elementId;

  @override
  String toString() =>
      '[${severity.name}:$ruleId${elementId != null ? " @$elementId" : ""}] $message';
}

/// Pure-Dart structural and semantic validator for OMG DMN 1.3 models.
final class DmnValidator {
  const DmnValidator();

  List<DmnValidationIssue> validate(DmnDefinitions defs) {
    final issues = <DmnValidationIssue>[];
    final seenIds = <String>{};

    void checkId(String id, String kind) {
      if (id.trim().isEmpty) {
        issues.add(
          DmnValidationIssue(
            ruleId: 'dmn-empty-id',
            severity: DmnValidationSeverity.error,
            message: '$kind has an empty ID.',
          ),
        );
      } else if (!seenIds.add(id)) {
        issues.add(
          DmnValidationIssue(
            ruleId: 'dmn-duplicate-id',
            severity: DmnValidationSeverity.error,
            message: 'Duplicate element ID "$id".',
            elementId: id,
          ),
        );
      }
    }

    for (final d in defs.decisions) {
      checkId(d.id, 'Decision');
      if (d.name.trim().isEmpty) {
        issues.add(
          DmnValidationIssue(
            ruleId: 'dmn-decision-name',
            severity: DmnValidationSeverity.warning,
            message: 'Decision "${d.id}" has no name.',
            elementId: d.id,
          ),
        );
      }
      if (d.decisionLogic == null) {
        issues.add(
          DmnValidationIssue(
            ruleId: 'dmn-missing-logic',
            severity: DmnValidationSeverity.warning,
            message: 'Decision "${d.name.isEmpty ? d.id : d.name}" has no decision logic.',
            elementId: d.id,
          ),
        );
      } else if (d.decisionLogic is DmnDecisionTable) {
        _validateTable(d.id, d.decisionLogic! as DmnDecisionTable, issues);
      }
    }
    for (final i in defs.inputData) {
      checkId(i.id, 'InputData');
    }
    for (final b in defs.businessKnowledgeModels) {
      checkId(b.id, 'BusinessKnowledgeModel');
    }
    for (final k in defs.knowledgeSources) {
      checkId(k.id, 'KnowledgeSource');
    }
    for (final s in defs.decisionServices) {
      checkId(s.id, 'DecisionService');
    }
    for (final a in defs.textAnnotations) {
      checkId(a.id, 'TextAnnotation');
    }

    final validIds = defs.allIds;
    for (final req in defs.requirements) {
      checkId(req.id, 'Requirement');
      if (!validIds.contains(req.sourceId)) {
        issues.add(
          DmnValidationIssue(
            ruleId: 'dmn-broken-ref',
            severity: DmnValidationSeverity.error,
            message: 'Requirement "${req.id}" references missing source "${req.sourceId}".',
            elementId: req.id,
          ),
        );
      }
      if (!validIds.contains(req.targetId)) {
        issues.add(
          DmnValidationIssue(
            ruleId: 'dmn-broken-ref',
            severity: DmnValidationSeverity.error,
            message: 'Requirement "${req.id}" references missing target "${req.targetId}".',
            elementId: req.id,
          ),
        );
      }
    }

    // Detect circular decision/BKM dependencies.
    final adj = <String, List<String>>{};
    for (final r in defs.requirements) {
      if (r.kind == DmnRequirementKind.association) continue;
      adj.putIfAbsent(r.targetId, () => <String>[]).add(r.sourceId);
    }
    final visiting = <String>{};
    final visited = <String>{};
    void dfs(String id) {
      if (visited.contains(id)) return;
      if (!visiting.add(id)) {
        issues.add(
          DmnValidationIssue(
            ruleId: 'dmn-cycle',
            severity: DmnValidationSeverity.error,
            message: 'Circular dependency detected involving "$id".',
            elementId: id,
          ),
        );
        return;
      }
      for (final next in adj[id] ?? const <String>[]) {
        dfs(next);
      }
      visiting.remove(id);
      visited.add(id);
    }

    for (final id in adj.keys) {
      dfs(id);
    }

    return issues;
  }

  void _validateTable(
    String decisionId,
    DmnDecisionTable dt,
    List<DmnValidationIssue> issues,
  ) {
    if (dt.outputs.isEmpty) {
      issues.add(
        DmnValidationIssue(
          ruleId: 'dmn-table-no-outputs',
          severity: DmnValidationSeverity.error,
          message: 'Decision table "${dt.id}" must declare at least one output column.',
          elementId: decisionId,
        ),
      );
    }
    if (dt.hitPolicy != DmnHitPolicy.collect &&
        dt.aggregation != DmnBuiltinAggregator.none) {
      issues.add(
        DmnValidationIssue(
          ruleId: 'dmn-invalid-aggregation',
          severity: DmnValidationSeverity.error,
          message:
              'Aggregation "${dt.aggregation.xmlValue}" is only valid with COLLECT hit policy.',
          elementId: decisionId,
        ),
      );
    }
    for (final rule in dt.rules) {
      if (rule.inputEntries.length != dt.inputs.length) {
        issues.add(
          DmnValidationIssue(
            ruleId: 'dmn-rule-input-mismatch',
            severity: DmnValidationSeverity.error,
            message:
                'Rule "${rule.id}" has ${rule.inputEntries.length} input entries, expected ${dt.inputs.length}.',
            elementId: decisionId,
          ),
        );
      }
      if (rule.outputEntries.length != dt.outputs.length) {
        issues.add(
          DmnValidationIssue(
            ruleId: 'dmn-rule-output-mismatch',
            severity: DmnValidationSeverity.error,
            message:
                'Rule "${rule.id}" has ${rule.outputEntries.length} output entries, expected ${dt.outputs.length}.',
            elementId: decisionId,
          ),
        );
      }
    }
  }
}
