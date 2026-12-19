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

  testWidgets('DmnThemeData equality, .json ctor, didUpdateWidget, removeBadge, and selection dedup', (
    tester,
  ) async {
    expect(DmnThemeData.light(), equals(DmnThemeData.light()));
    expect(DmnThemeData.light().hashCode, equals(DmnThemeData.light().hashCode));
    expect(DmnThemeData.light(), isNot(equals(DmnThemeData.dark())));

    final defs1 = DmnDefinitions(
      id: 'd1',
      name: 'First',
      decisions: [DmnDecision(id: 'dec_1', name: 'One', bounds: DmnBounds(x: 100, y: 100, width: 160, height: 80))],
    );
    final defs2 = DmnDefinitions(
      id: 'd2',
      name: 'Second',
      decisions: [DmnDecision(id: 'dec_2', name: 'Two', bounds: DmnBounds(x: 100, y: 100, width: 160, height: 80))],
    );
    final json1 = const DmnJsonCodec().encode(defs1);
    final json2 = const DmnJsonCodec().encode(defs2);
    final ctrl = CoimDmnViewerController();
    addTearDown(ctrl.dispose);

    final selEvents = <List<String>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimDmnViewer.json(
            json1,
            controller: ctrl,
            theme: DmnThemeData.light(),
            overlayBuilder: (_, _, _) => const Positioned(
              top: 4,
              left: 4,
              child: Text('overlay-slot'),
            ),
            onSelectionChanged: (els) => selEvents.add(els.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('overlay-slot'), findsOneWidget);
    expect(ctrl.definitions!.id, 'd1');

    ctrl.setBadge('dec_1', 'OK');
    await tester.pumpAndSettle();
    expect(find.text('OK'), findsOneWidget);
    ctrl.removeBadge('dec_1');
    await tester.pumpAndSettle();
    expect(find.text('OK'), findsNothing);

    // Selection dedup: selecting dec_1 twice fires only once.
    ctrl.selectElement('dec_1');
    ctrl.selectElement('dec_1');
    ctrl.viewer.eventBus.fire('selection.changed', const <String, Object?>{});
    expect(selEvents, <List<String>>[['dec_1']]);

    // didUpdateWidget syncs theme, interactive, enableSelection, and json source.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimDmnViewer.json(
            json2,
            controller: ctrl,
            theme: DmnThemeData.dark(),
            interactive: false,
            enableSelection: false,
            onSelectionChanged: (els) => selEvents.add(els.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(ctrl.definitions!.id, 'd2');
    expect(ctrl.theme, equals(DmnThemeData.dark()));
    expect(ctrl.interactive, isFalse);
    expect(ctrl.enableSelection, isFalse);
  });
}
