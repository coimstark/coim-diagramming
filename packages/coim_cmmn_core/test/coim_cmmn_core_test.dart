import 'package:coim_cmmn_core/coim_cmmn_core.dart';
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
}
