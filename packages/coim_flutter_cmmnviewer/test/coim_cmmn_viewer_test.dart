import 'package:coim_flutter_cmmnviewer/cmmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimCmmnViewer renders document and applies lifecycle states', (tester) async {
    final defs = CmmnDefinitions(
      id: 'Defs_1',
      name: 'Claim',
      cases: <CmmnCase>[
        CmmnCase(
          id: 'Case_1',
          name: 'Claim',
          casePlanModel: CmmnCasePlanModel(
            id: 'CPM_1',
            name: 'Claim Plan',
            bounds: CmmnBounds(x: 20, y: 20, width: 520, height: 280),
            planItems: <CmmnPlanItem>[
              CmmnPlanItem(
                id: 'T1',
                name: 'Verify Docs',
                kind: CmmnPlanItemKind.task,
                taskKind: CmmnTaskKind.human,
                bounds: CmmnBounds(x: 60, y: 80, width: 150, height: 80),
              ),
            ],
          ),
        ),
      ],
    );
    final ctrl = CoimCmmnViewerController()..importDefinitions(defs);
    addTearDown(ctrl.dispose);

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimCmmnViewer(controller: ctrl))));
    await tester.pumpAndSettle();

    ctrl.applyCaseLifecycleState(<String, CmmnLifecycleState>{'T1': CmmnLifecycleState.active});
    await tester.pumpAndSettle();
    expect(find.text('active'), findsOneWidget);
  });
}
