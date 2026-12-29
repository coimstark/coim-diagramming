import '../model/cmmn_model.dart';

enum CmmnIssueSeverity { error, warning }

final class CmmnValidationIssue {
  const CmmnValidationIssue({
    required this.ruleId,
    required this.message,
    required this.severity,
    this.elementId,
  });

  final String ruleId;
  final String message;
  final CmmnIssueSeverity severity;
  final String? elementId;
}

/// Validates CMMN 1.1 semantic and structural rules.
final class CmmnValidator {
  const CmmnValidator();

  List<CmmnValidationIssue> validate(CmmnDefinitions defs) {
    final issues = <CmmnValidationIssue>[];
    if (defs.cases.isEmpty) {
      issues.add(
        const CmmnValidationIssue(
          ruleId: 'cmmn-no-case',
          message: 'Definitions contains no <case>.',
          severity: CmmnIssueSeverity.error,
        ),
      );
      return issues;
    }

    for (final c in defs.cases) {
      final cp = c.casePlanModel;
      final seen = <String>{};
      final planIds = cp.planItems.map((p) => p.id).toSet();
      final roleIds = c.roles.map((r) => r.id).toSet();
      final sentryIds = cp.sentries.map((s) => s.id).toSet();

      for (final p in cp.planItems) {
        if (!seen.add(p.id)) {
          issues.add(
            CmmnValidationIssue(
              ruleId: 'cmmn-duplicate-id',
              message: 'Duplicate plan item ID "${p.id}".',
              severity: CmmnIssueSeverity.error,
              elementId: p.id,
            ),
          );
        }
        if (p.parentStageId != null && !planIds.contains(p.parentStageId)) {
          issues.add(
            CmmnValidationIssue(
              ruleId: 'cmmn-missing-stage',
              message: 'Plan item "${p.id}" references missing stage "${p.parentStageId}".',
              severity: CmmnIssueSeverity.error,
              elementId: p.id,
            ),
          );
        }
        if (p.roleId != null && !roleIds.contains(p.roleId)) {
          issues.add(
            CmmnValidationIssue(
              ruleId: 'cmmn-missing-role',
              message: 'Plan item "${p.id}" references missing role "${p.roleId}".',
              severity: CmmnIssueSeverity.warning,
              elementId: p.id,
            ),
          );
        }
        if (p.name.trim().isEmpty && p.kind != CmmnPlanItemKind.eventListener) {
          issues.add(
            CmmnValidationIssue(
              ruleId: 'cmmn-unnamed-item',
              message: 'Plan item "${p.id}" has no label.',
              severity: CmmnIssueSeverity.warning,
              elementId: p.id,
            ),
          );
        }
      }

      // Check stage parent cycles.
      final parentById = {for (final p in cp.planItems) p.id: p.parentStageId};
      for (final p in cp.planItems) {
        final visited = <String>{p.id};
        var cur = p.parentStageId;
        while (cur != null) {
          if (!visited.add(cur)) {
            issues.add(
              CmmnValidationIssue(
                ruleId: 'cmmn-stage-cycle',
                message: 'Stage containment cycle detected involving "${p.id}".',
                severity: CmmnIssueSeverity.error,
                elementId: p.id,
              ),
            );
            break;
          }
          cur = parentById[cur];
        }
      }

      for (final s in cp.sentries) {
        if (s.onParts.isEmpty && (s.ifPart == null || s.ifPart!.trim().isEmpty)) {
          issues.add(
            CmmnValidationIssue(
              ruleId: 'cmmn-empty-sentry',
              message: 'Sentry "${s.id}" has neither an onPart nor an ifPart condition.',
              severity: CmmnIssueSeverity.warning,
              elementId: s.id,
            ),
          );
        }
        for (final op in s.onParts) {
          if (!planIds.contains(op.sourceRef) && op.sourceRef != cp.id) {
            issues.add(
              CmmnValidationIssue(
                ruleId: 'cmmn-sentry-missing-source',
                message: 'Sentry "${s.id}" references missing source "${op.sourceRef}".',
                severity: CmmnIssueSeverity.error,
                elementId: s.id,
              ),
            );
          }
        }
      }

      for (final cr in cp.criteria) {
        if (!sentryIds.contains(cr.sentryRef)) {
          issues.add(
            CmmnValidationIssue(
              ruleId: 'cmmn-criterion-missing-sentry',
              message: 'Criterion "${cr.id}" references missing sentry "${cr.sentryRef}".',
              severity: CmmnIssueSeverity.error,
              elementId: cr.id,
            ),
          );
        }
        if (cr.planItemId != cp.id && !planIds.contains(cr.planItemId)) {
          issues.add(
            CmmnValidationIssue(
              ruleId: 'cmmn-criterion-missing-owner',
              message: 'Criterion "${cr.id}" targets missing element "${cr.planItemId}".',
              severity: CmmnIssueSeverity.error,
              elementId: cr.id,
            ),
          );
        }
      }

      final allIds = defs.allIds;
      for (final assoc in cp.associations) {
        if (!allIds.contains(assoc.sourceRef) || !allIds.contains(assoc.targetRef)) {
          issues.add(
            CmmnValidationIssue(
              ruleId: 'cmmn-association-missing-endpoint',
              message: 'Association "${assoc.id}" has a dangling endpoint.',
              severity: CmmnIssueSeverity.error,
              elementId: assoc.id,
            ),
          );
        }
      }
    }
    return issues;
  }
}
