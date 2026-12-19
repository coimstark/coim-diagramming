import 'package:coim_cmmn_core/coim_cmmn_core.dart';

void main() {
  final defs = CmmnDefinitions(
    id: 'Defs_1',
    name: 'Insurance Claim',
    cases: <CmmnCase>[
      CmmnCase(
        id: 'Case_Claim',
        name: 'Insurance Claim Case',
        casePlanModel: CmmnCasePlanModel(
          id: 'CasePlan_1',
          name: 'Claim Handling',
          bounds: CmmnBounds(x: 40, y: 40, width: 640, height: 360),
          planItems: <CmmnPlanItem>[
            CmmnPlanItem(
              id: 'PI_Assess',
              name: 'Assess Claim',
              kind: CmmnPlanItemKind.task,
              taskKind: CmmnTaskKind.human,
              bounds: CmmnBounds(x: 100, y: 120, width: 140, height: 80),
            ),
            CmmnPlanItem(
              id: 'PI_Approved',
              name: 'Claim Approved',
              kind: CmmnPlanItemKind.milestone,
              bounds: CmmnBounds(x: 340, y: 136, width: 140, height: 48),
            ),
          ],
        ),
      ),
    ],
  );
  final xml = const CmmnXmlCodec().encode(defs);
  print('CMMN XML length: ${xml.length}');
}
