import 'package:coim_flutter_dmnviewer/dmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimDmnViewer renders DRD, opens decision table, and exports PNG', (
    tester,
  ) async {
    final defs = DmnDefinitions(
      id: 'd1',
      name: 'Credit',
      decisions: [
        DmnDecision(
          id: 'dec_tier',
          name: 'Risk Tier',
          bounds: DmnBounds(x: 160, y: 80, width: 180, height: 80),
          decisionLogic: DmnDecisionTable(
            id: 'dt_1',
            hitPolicy: DmnHitPolicy.first,
            inputs: [DmnInputClause(id: 'i1', label: 'Score', expression: 'score')],
            outputs: [DmnOutputClause(id: 'o1', label: 'Tier', name: 'tier')],
            rules: [DmnDecisionRule(id: 'r1', inputEntries: ['>= 700'], outputEntries: ['"low"'])],
          ),
        ),
      ],
    );
    final ctrl = CoimDmnViewerController()..importDefinitions(defs);
    addTearDown(ctrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 600,
            child: CoimDmnViewer.controller(controller: ctrl),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    ctrl.openDecision('dec_tier');
    await tester.pumpAndSettle();
    expect(find.text('Risk Tier'), findsOneWidget);
    expect(find.text('>= 700'), findsOneWidget);

    ctrl.showDrd();
    await tester.pumpAndSettle();
    expect(ctrl.activeView, DmnActiveView.drd);

    final png = await tester.runAsync(() => ctrl.exportPng());
    expect(png, isNotEmpty);
  });
}
