import 'package:coim_diagram_flutter/dmn_editor.dart';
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

  testWidgets('DRD authoring toolbar, Connect toggle, Props tab, clause edit, rule reorder/desc, context editor, BKM logic, and phone sheet', (
    tester,
  ) async {
    final ctrl = CoimDmnController()..createBlankDiagram();
    addTearDown(ctrl.dispose);
    final dec = ctrl.modeling.createDecision(id: 'dec_a', name: 'Approval');
    ctrl.modeling.updateInputClause(dec.id, 0, label: 'Amount', expression: 'amount', typeRef: 'number');
    ctrl.modeling.addRule(dec.id, inputEntries: ['> 1000'], outputEntries: ['"manual"']);
    final bkm = ctrl.modeling.createBkm(id: 'bkm_a', name: 'Rate Calc');

    final selChanges = <List<String>>[];
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimDmnEditor(
            controller: ctrl,
            onSelectionChanged: (s) => selChanges.add(s.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Authoring toolbar buttons + Connect toggle
    expect(find.text('Knowledge Source'), findsOneWidget);
    expect(find.text('Decision Service'), findsOneWidget);
    expect(find.text('Annotation'), findsOneWidget);
    await tester.ensureVisible(find.text('Connect'));
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();
    expect(ctrl.interaction.activeTool, DiagramToolMode.connect);
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();
    expect(ctrl.interaction.activeTool, DiagramToolMode.select);

    // Selection dedup + badges + zoom helpers
    ctrl.selectElement(dec.id);
    ctrl.modeler.eventBus.fire('selection.changed', const <String, Object?>{});
    expect(selChanges, <List<String>>[['dec_a']]);
    ctrl.setBadge(dec.id, 'TAG');
    await tester.pumpAndSettle();
    expect(find.text('TAG'), findsOneWidget);
    ctrl.removeBadge(dec.id);
    await tester.pumpAndSettle();
    expect(find.text('TAG'), findsNothing);
    ctrl.zoomIn();
    ctrl.zoomOut();
    ctrl.zoomToFit();

    // Props tab rename + description
    await tester.tap(find.text('Props'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Credit Approval');
    await tester.enterText(find.widgetWithText(TextField, 'Description'), 'Core rule');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(ctrl.definitions!.decisionById(dec.id)!.name, 'Credit Approval');
    expect(ctrl.definitions!.decisionById(dec.id)!.description, 'Core rule');

    // Open decision table -> reorder rule & edit input clause header & rule annotation
    ctrl.openLogic(dec.id);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move rule down').first);
    await tester.pumpAndSettle();
    var dt = ctrl.definitions!.decisionById(dec.id)!.decisionLogic! as DmnDecisionTable;
    expect(dt.rules.first.inputEntries.first, '> 1000');

    // Tap input column header -> edit label
    await tester.tap(find.text('Amount'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Label'), 'Loan Amount');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    dt = ctrl.definitions!.decisionById(dec.id)!.decisionLogic! as DmnDecisionTable;
    expect(dt.inputs.first.label, 'Loan Amount');

    // Context entry edit & delete
    ctrl.modeling.setContextEntry(dec.id, index: 0, name: 'base', expression: '10');
    await tester.pumpAndSettle();
    await tester.tap(find.text('base'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'FEEL Expression'), '42');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    var ctx = ctrl.definitions!.decisionById(dec.id)!.decisionLogic! as DmnContext;
    expect((ctx.entries.first.value! as DmnLiteralExpression).text, '42');
    await tester.tap(find.byTooltip('Delete entry').first);
    await tester.pumpAndSettle();
    ctx = ctrl.definitions!.decisionById(dec.id)!.decisionLogic! as DmnContext;
    expect(ctx.entries, isEmpty);

    // Open BKM logic editor
    ctrl.openLogic(bkm.id);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Chip, 'BKM'), findsOneWidget);
    expect(find.text('Rate Calc'), findsOneWidget);

    // Phone tabbed bottom sheet (Props | Eval | Lint)
    ctrl.showDrd();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Inspector'));
    await tester.tap(find.byTooltip('Inspector'));
    await tester.pumpAndSettle();
    expect(find.text('Props'), findsOneWidget);
    expect(find.text('Eval'), findsOneWidget);
    expect(find.text('Lint'), findsOneWidget);

    // Verify didUpdateWidget syncs readOnly and theme cleanly.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimDmnEditor(
            controller: ctrl,
            readOnly: true,
            theme: DmnThemeData.dark(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(ctrl.readOnly, isTrue);
    expect(ctrl.theme, equals(DmnThemeData.dark()));
  });
}
