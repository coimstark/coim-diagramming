import 'package:coim_cmmn_modeler/coim_cmmn_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('CmmnModeling creates nested stages, sentries, undo/redo, and auto-layout', () {
    final m = HeadlessCmmnModeler()..createBlankCase(name: 'Onboarding');
    final stage = m.cmmnModeling.createStage(name: 'Verification');
    final t1 = m.cmmnModeling.createTask(name: 'Check ID', parentStageId: stage.id);
    final ms = m.cmmnModeling.createMilestone(name: 'Verified', parentStageId: stage.id);
    final cr = m.cmmnModeling.connectWithSentry(
      sourcePlanItemId: t1.id,
      targetPlanItemId: ms.id,
      ifPart: 'verified == true',
    );
    expect(cr, isNotNull);
    expect(m.cmmnRules.canNestInto(stage.id, stage.id), isFalse);
    expect(m.cmmnRules.canAttachCriterion(ms.id, CmmnCriterionKind.exit), isFalse);

    m.cmmnModeling.runAutoLayout();
    expect(m.definitions!.primaryCase.casePlanModel.planItems.length, 3);
    expect(m.validate().where((i) => i.severity == CmmnIssueSeverity.error), isEmpty);

    m.undo(); // undo layout
    m.undo(); // undo sentry
    expect(m.definitions!.primaryCase.casePlanModel.criteria, isEmpty);
    m.redo();
    expect(m.definitions!.primaryCase.casePlanModel.criteria.length, 1);
    m.dispose();
  });
}
