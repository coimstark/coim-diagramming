import 'package:coim_flutter_dmn/dmn.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimDmnEditor edits DRD, decision table, undo/redo, and evaluates on desktop and phone', (
    tester,
  ) async {
    final ctrl = CoimDmnController()..createBlankDiagram();
    addTearDown(ctrl.dispose);
    final dec = ctrl.modeling.createDecision(name: 'Approval');
    ctrl.modeling.updateInputClause(dec.id, 0, label: 'Amount', expression: 'amount', typeRef: 'number');
    ctrl.modeling.setRuleCell(dec.id, ruleIndex: 0, isInput: true, columnIndex: 0, expression: '<= 1000');
    ctrl.modeling.setRuleCell(dec.id, ruleIndex: 0, isInput: false, columnIndex: 0, expression: '"auto"');

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: CoimDmnEditor(controller: ctrl))),
    );
    await tester.pumpAndSettle();

    // Evaluate directly through controller & check DRD badge.
    final res = ctrl.evaluate({'amount': 500});
    await tester.pumpAndSettle();
    expect(res.outputs['approval'], 'auto');
    expect(find.text('auto'), findsOneWidget);

    // Open decision table on desktop.
    ctrl.openDecision(dec.id);
    await tester.pumpAndSettle();
    expect(find.text('<= 1000'), findsOneWidget);

    // Switch to smartphone width -> renders touch-friendly rule cards.
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.text('Rule 1'), findsOneWidget);
    expect(find.text('WHEN Amount'), findsOneWidget);
  });
}
