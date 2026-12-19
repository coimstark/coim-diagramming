import 'package:coim_cmmn_core/coim_cmmn_core.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

/// Enforces CMMN 1.1 modeling constraints (nesting, sentries, associations).
final class CmmnRules {
  const CmmnRules(this._getDefs);

  final CmmnDefinitions? Function() _getDefs;

  bool canMove(DiagramElement element) =>
      element.businessObject is CmmnPlanItem ||
      element.businessObject is CmmnCaseFileItem ||
      element.businessObject is CmmnTextAnnotation ||
      element.businessObject is CmmnCasePlanModel;

  bool canResize(DiagramElement element) =>
      element.businessObject is CmmnCasePlanModel ||
      (element.businessObject is CmmnPlanItem &&
          (element.businessObject! as CmmnPlanItem).kind == CmmnPlanItemKind.stage) ||
      element.businessObject is CmmnTextAnnotation;

  bool canNestInto(String childId, String? targetStageId) {
    if (targetStageId == null) return true;
    final defs = _getDefs();
    if (defs == null) return false;
    final cp = defs.primaryCase.casePlanModel;
    final target = cp.planItemById(targetStageId);
    if (target == null || target.kind != CmmnPlanItemKind.stage) return false;
    // Prevent cycle.
    String? cur = targetStageId;
    while (cur != null) {
      if (cur == childId) return false;
      cur = cp.planItemById(cur)?.parentStageId;
    }
    return true;
  }

  bool canAttachCriterion(String planItemId, CmmnCriterionKind kind) {
    final defs = _getDefs();
    if (defs == null) return false;
    final cp = defs.primaryCase.casePlanModel;
    if (planItemId == cp.id) return kind == CmmnCriterionKind.exit;
    final pi = cp.planItemById(planItemId);
    if (pi == null) return false;
    if (pi.kind == CmmnPlanItemKind.eventListener) return false;
    if (pi.kind == CmmnPlanItemKind.milestone && kind == CmmnCriterionKind.exit) {
      return false;
    }
    return true;
  }

  bool canConnectSentry(String sourcePlanItemId, String targetPlanItemId) {
    if (sourcePlanItemId == targetPlanItemId) return false;
    final defs = _getDefs();
    if (defs == null) return false;
    final cp = defs.primaryCase.casePlanModel;
    return cp.planItemById(sourcePlanItemId) != null &&
        (cp.planItemById(targetPlanItemId) != null || targetPlanItemId == cp.id);
  }
}
