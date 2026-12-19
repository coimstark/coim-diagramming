import 'package:coim_cmmn_modeler/coim_cmmn_modeler.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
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

  test('moving a stage moves nested children and attached criteria once each', () {
    final m = HeadlessCmmnModeler()..createBlankCase(name: 'MoveTest');
    final stage = m.cmmnModeling.createStage(id: 'S1', name: 'S1', x: 80, y: 100);
    final task = m.cmmnModeling.createTask(id: 'T1', name: 'T1', parentStageId: stage.id, x: 110, y: 150);
    final cr = m.cmmnModeling.addCriterion(task.id, isExit: false, id: 'Cr1')!;

    final stageShape = m.elementRegistry.get('S1')! as DiagramShape;
    final taskShape = m.elementRegistry.get('T1')! as DiagramShape;
    final crShape = m.elementRegistry.get(cr.id)! as DiagramShape;
    final initialCrX = crShape.x;

    m.diagram.modeling.moveElements(<DiagramElement>[stageShape], const DiagramPoint(50, 30));

    final movedStage = m.definitions!.primaryCase.casePlanModel.planItemById('S1')!.bounds!;
    final movedTask = m.definitions!.primaryCase.casePlanModel.planItemById('T1')!.bounds!;
    final movedCr = m.definitions!.primaryCase.casePlanModel.criterionById(cr.id)!.bounds!;

    expect(movedStage.x, 130);
    expect(movedStage.y, 130);
    expect(movedTask.x, 160);
    expect(movedTask.y, 180);
    // Must move by +50 (not +100 double move).
    expect(movedCr.x, initialCrX + 50);
    expect(taskShape.bounds.x, 160);
    m.dispose();
  });

  test('supports auto-offset, reparenting, rename, roles CRUD, collapse, and sentry CRUD', () {
    final m = HeadlessCmmnModeler()..createBlankCase(name: 'FullModel');
    final sA = m.cmmnModeling.createStage(id: 'SA', name: 'Stage A');
    final sB = m.cmmnModeling.createStage(id: 'SB', name: 'Stage B');
    // Auto-offset keeps stages from stacking identically.
    expect(sA.bounds!.x != sB.bounds!.x || sA.bounds!.y != sB.bounds!.y, isTrue);

    final t1 = m.cmmnModeling.createTask(id: 'T1', name: 'Draft');
    final t2 = m.cmmnModeling.createTask(id: 'T2', name: 'Approve');
    expect(t1.bounds!.x != t2.bounds!.x || t1.bounds!.y != t2.bounds!.y, isTrue);

    // Reparenting + cycle guard.
    expect(m.cmmnModeling.reparentPlanItem(sB.id, sA.id), isTrue);
    expect(m.cmmnModeling.reparentPlanItem(sA.id, sB.id), isFalse);
    expect(m.cmmnModeling.reparentPlanItem(t1.id, sB.id), isTrue);
    expect(m.definitions!.primaryCase.casePlanModel.planItemById(t1.id)!.parentStageId, sB.id);

    // Collapse stage.
    m.cmmnModeling.toggleStageCollapsed(sB.id, collapsed: true);
    expect(m.elementRegistry.get(t1.id)!.hidden, isTrue);
    m.cmmnModeling.toggleStageCollapsed(sB.id);
    expect(m.elementRegistry.get(t1.id)!.hidden, isFalse);

    // Roles CRUD + assignment.
    final role = m.cmmnModeling.addRole(name: 'Reviewer');
    m.cmmnModeling.updateRole(role.id, 'Senior Reviewer');
    expect(m.definitions!.primaryCase.roles.single.name, 'Senior Reviewer');
    m.cmmnModeling.assignRole(t1.id, role.id);
    expect(m.definitions!.primaryCase.casePlanModel.planItemById(t1.id)!.roleId, role.id);
    m.cmmnModeling.assignRole(t1.id, null);
    expect(m.definitions!.primaryCase.casePlanModel.planItemById(t1.id)!.roleId, isNull);
    m.cmmnModeling.assignRole(t1.id, role.id);
    m.cmmnModeling.removeRole(role.id);
    expect(m.definitions!.primaryCase.roles, isEmpty);
    expect(m.definitions!.primaryCase.casePlanModel.planItemById(t1.id)!.roleId, isNull);

    // Rename across element types.
    final cfi = m.cmmnModeling.createCaseFileItem(name: 'OldDoc');
    m.cmmnModeling.renameElement(t1.id, 'Renamed Task');
    m.cmmnModeling.renameElement(cfi.id, 'NewDoc');
    m.cmmnModeling.renameElement(m.definitions!.primaryCase.casePlanModel.id, 'Renamed Case');
    expect(m.definitions!.primaryCase.casePlanModel.planItemById(t1.id)!.name, 'Renamed Task');
    expect(m.definitions!.primaryCase.casePlanModel.caseFileItemById(cfi.id)!.name, 'NewDoc');
    expect(m.definitions!.primaryCase.casePlanModel.name, 'Renamed Case');

    // Criteria & sentry edit/rename/delete.
    final cr = m.cmmnModeling.connectWithSentry(
      sourcePlanItemId: t1.id,
      targetPlanItemId: t2.id,
      ifPart: 'ready == true',
    )!;
    m.cmmnModeling.renameElement(cr.id, 'Gate Ready');
    m.cmmnModeling.updateCriterion(cr.id, kind: CmmnCriterionKind.exit);
    m.cmmnModeling.updateSentry(
      cr.sentryRef,
      ifPart: 'score > 90',
      standardEvent: CmmnStandardEvent.start,
    );
    final updatedCr = m.definitions!.primaryCase.casePlanModel.criterionById(cr.id)!;
    final updatedSentry = m.definitions!.primaryCase.casePlanModel.sentryById(cr.sentryRef)!;
    expect(updatedCr.kind, CmmnCriterionKind.exit);
    expect(updatedSentry.name, 'Gate Ready');
    expect(updatedSentry.ifPart, 'score > 90');
    expect(updatedSentry.onParts.single.standardEvent, CmmnStandardEvent.start);

    m.cmmnModeling.deleteSentry(cr.sentryRef);
    expect(m.definitions!.primaryCase.casePlanModel.sentries, isEmpty);
    expect(m.definitions!.primaryCase.casePlanModel.criteria, isEmpty);
    m.dispose();
  });
}
