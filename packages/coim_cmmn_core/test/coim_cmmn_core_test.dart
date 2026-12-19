import 'package:coim_cmmn_core/coim_cmmn_core.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:test/test.dart';

void main() {
  test('CMMN 1.1 model round-trips through XML and JSON with sentries, criteria, and discretionary items', () {
    final defs = CmmnDefinitions(
      id: 'Defs_Claim',
      name: 'Claim Case',
      cases: <CmmnCase>[
        CmmnCase(
          id: 'Case_1',
          name: 'Insurance Claim',
          roles: <CmmnRole>[CmmnRole(id: 'Role_Adj', name: 'Adjuster')],
          casePlanModel: CmmnCasePlanModel(
            id: 'CPM_1',
            name: 'Claim Plan',
            bounds: CmmnBounds(x: 40, y: 40, width: 760, height: 420),
            caseFileItems: <CmmnCaseFileItem>[
              CmmnCaseFileItem(
                id: 'CFI_Policy',
                name: 'Policy Doc',
                bounds: CmmnBounds(x: 80, y: 310, width: 90, height: 64),
              ),
            ],
            planItems: <CmmnPlanItem>[
              CmmnPlanItem(
                id: 'Stage_Review',
                name: 'Review Stage',
                kind: CmmnPlanItemKind.stage,
                bounds: CmmnBounds(x: 80, y: 90, width: 420, height: 190),
              ),
              CmmnPlanItem(
                id: 'PI_Assess',
                name: 'Assess Claim',
                kind: CmmnPlanItemKind.task,
                taskKind: CmmnTaskKind.human,
                parentStageId: 'Stage_Review',
                roleId: 'Role_Adj',
                itemControl: CmmnItemControl(requiredRule: true),
                bounds: CmmnBounds(x: 110, y: 140, width: 140, height: 80),
              ),
              CmmnPlanItem(
                id: 'DI_Fraud',
                name: 'Fraud Audit',
                kind: CmmnPlanItemKind.task,
                taskKind: CmmnTaskKind.decision,
                parentStageId: 'Stage_Review',
                isDiscretionary: true,
                bounds: CmmnBounds(x: 310, y: 140, width: 140, height: 80),
              ),
              CmmnPlanItem(
                id: 'PI_Done',
                name: 'Claim Settled',
                kind: CmmnPlanItemKind.milestone,
                bounds: CmmnBounds(x: 560, y: 156, width: 150, height: 48),
              ),
            ],
            sentries: <CmmnSentry>[
              CmmnSentry(
                id: 'Sentry_1',
                name: 'Approved Sentry',
                ifPart: 'approved == true',
                onParts: <CmmnPlanItemOnPart>[
                  CmmnPlanItemOnPart(
                    id: 'OnPart_1',
                    sourceRef: 'PI_Assess',
                    standardEvent: CmmnStandardEvent.complete,
                  ),
                ],
              ),
            ],
            criteria: <CmmnCriterion>[
              CmmnCriterion(
                id: 'Crit_1',
                kind: CmmnCriterionKind.entry,
                planItemId: 'PI_Done',
                sentryRef: 'Sentry_1',
              ),
            ],
            associations: <CmmnAssociation>[
              CmmnAssociation(
                id: 'Assoc_1',
                sourceRef: 'CFI_Policy',
                targetRef: 'PI_Assess',
              ),
            ],
          ),
        ),
      ],
    );

    final xml = const CmmnXmlCodec().encode(defs);
    expect(xml, contains('cmmn:humanTask'));
    expect(xml, contains('cmmn:entryCriterion'));
    expect(xml, contains('cmmn:discretionaryItem'));
    final decoded = const CmmnXmlCodec().decode(xml);
    expect(decoded.primaryCase.casePlanModel.planItems.length, 4);
    expect(decoded.primaryCase.casePlanModel.sentries.single.ifPart, 'approved == true');
    expect(decoded.primaryCase.casePlanModel.criteria.single.kind, CmmnCriterionKind.entry);

    final json = const CmmnJsonCodec().encode(decoded);
    final fromJson = const CmmnJsonCodec().decode(json);
    expect(fromJson.primaryCase.roles.single.name, 'Adjuster');

    final issues = const CmmnValidator().validate(fromJson);
    expect(issues.where((i) => i.severity == CmmnIssueSeverity.error), isEmpty);

    final viewer = HeadlessCmmnViewer()..importDefinitions(fromJson);
    expect(viewer.elementRegistry.get('PI_Assess'), isNotNull);
    expect(viewer.elementRegistry.get('Crit_1'), isNotNull);
    expect(viewer.exportSvg(), contains('<svg'));
    viewer.dispose();
  });

  test('CmmnSceneBuilder preserves selection, builds nested stage hierarchy, attaches criterion hosts, and honors collapsed stages', () {
    final defs = CmmnDefinitions(
      id: 'Defs_Nested',
      name: 'Nested Case',
      cases: <CmmnCase>[
        CmmnCase(
          id: 'Case_1',
          name: 'Nested',
          casePlanModel: CmmnCasePlanModel(
            id: 'CPM_1',
            name: 'Plan',
            bounds: CmmnBounds(x: 20, y: 20, width: 820, height: 500),
            planItems: <CmmnPlanItem>[
              // Intentionally place child stage before parent stage to test parent-first ordering.
              CmmnPlanItem(
                id: 'Stage_Inner',
                name: 'Inner',
                kind: CmmnPlanItemKind.stage,
                parentStageId: 'Stage_Outer',
                bounds: CmmnBounds(x: 90, y: 120, width: 320, height: 180),
              ),
              CmmnPlanItem(
                id: 'Task_Child',
                name: 'Deep Task',
                kind: CmmnPlanItemKind.task,
                taskKind: CmmnTaskKind.human,
                parentStageId: 'Stage_Inner',
                itemControl: CmmnItemControl(requiredRule: true, manualActivationRule: true),
                bounds: CmmnBounds(x: 120, y: 165, width: 140, height: 80),
              ),
              CmmnPlanItem(
                id: 'Stage_Outer',
                name: 'Outer',
                kind: CmmnPlanItemKind.stage,
                bounds: CmmnBounds(x: 60, y: 80, width: 420, height: 260),
              ),
              CmmnPlanItem(
                id: 'Listener_1',
                name: 'Tick',
                kind: CmmnPlanItemKind.eventListener,
                eventListenerKind: CmmnEventListenerKind.timer,
                bounds: CmmnBounds(x: 540, y: 140, width: 44, height: 44),
              ),
            ],
            sentries: <CmmnSentry>[
              CmmnSentry(
                id: 'S_Outer',
                onParts: <CmmnPlanItemOnPart>[
                  CmmnPlanItemOnPart(id: 'OP_1', sourceRef: 'Listener_1', standardEvent: CmmnStandardEvent.occur),
                ],
              ),
              CmmnSentry(id: 'S_Inner'),
            ],
            criteria: <CmmnCriterion>[
              CmmnCriterion(id: 'Cr_Outer', kind: CmmnCriterionKind.entry, planItemId: 'Stage_Outer', sentryRef: 'S_Outer'),
              CmmnCriterion(id: 'Cr_Inner', kind: CmmnCriterionKind.exit, planItemId: 'Task_Child', sentryRef: 'S_Inner'),
            ],
          ),
        ),
      ],
    );

    final scene = DiagramScene();
    const CmmnSceneBuilder().build(defs, scene);

    final outer = scene.elementRegistry.get('Stage_Outer')! as DiagramShape;
    final inner = scene.elementRegistry.get('Stage_Inner')! as DiagramShape;
    final child = scene.elementRegistry.get('Task_Child')! as DiagramShape;
    final crOuter = scene.elementRegistry.get('Cr_Outer')! as DiagramShape;
    final crInner = scene.elementRegistry.get('Cr_Inner')! as DiagramShape;

    expect((inner.parent as DiagramElement).id, 'Stage_Outer');
    expect((child.parent as DiagramElement).id, 'Stage_Inner');
    expect(crOuter.host?.id, 'Stage_Outer');
    expect(outer.attachers.map((a) => a.id), contains('Cr_Outer'));
    expect(crInner.host?.id, 'Task_Child');
    expect(child.attachers.map((a) => a.id), contains('Cr_Inner'));
    expect((crInner.parent as DiagramElement).isRoot, isTrue);

    // Selection survives rebuild.
    scene.selection.select(outer);
    const CmmnSceneBuilder().build(defs, scene);
    expect(scene.selection.selectedElements.map((e) => e.id), <String>['Stage_Outer']);

    // Expanded SVG contains chamfered polygons, icons, markers, diamonds, and dashed connectors.
    final expandedSvg = const CmmnSvgExporter().export(defs);
    expect(expandedSvg, contains('<polygon'));
    expect(expandedSvg, contains('cmmn-sentry-arrow'));
    expect(expandedSvg, contains('stroke-dasharray="5,4"'));
    expect(expandedSvg, contains('Deep Task'));
    expect(expandedSvg, contains('occur'));
    expect(expandedSvg, contains('! ▷'));

    // Collapsing outer stage hides descendants and their criteria, keeps stage criterion visible.
    defs.primaryCase.casePlanModel.planItemById('Stage_Outer')!.collapsed = true;
    const CmmnSceneBuilder().build(defs, scene);
    expect(scene.elementRegistry.get('Stage_Outer')!.hidden, isFalse);
    expect(scene.elementRegistry.get('Cr_Outer')!.hidden, isFalse);
    expect(scene.elementRegistry.get('Stage_Inner')!.hidden, isTrue);
    expect(scene.elementRegistry.get('Task_Child')!.hidden, isTrue);
    expect(scene.elementRegistry.get('Cr_Inner')!.hidden, isTrue);
    expect(scene.selection.selectedElements.map((e) => e.id), <String>['Stage_Outer']);

    final collapsedSvg = const CmmnSvgExporter().export(defs);
    expect(collapsedSvg, isNot(contains('Deep Task')));
    expect(collapsedSvg, contains('Outer'));
    scene.dispose();
  });
}
