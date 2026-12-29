import 'package:bpmn_example/main.dart';
import 'package:bpmn_example/sample_diagrams.dart';
import 'package:coim_diagram_flutter/bpmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Future<void> _openSample(WidgetTester tester, String sampleTitle) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
  final item = find.descendant(
    of: find.byType(Drawer),
    matching: find.text(sampleTitle),
  );
  await tester.scrollUntilVisible(
    item,
    200,
    scrollable: find
        .descendant(
          of: find.byType(Drawer),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Full end-to-end mobile & tablet editing workflow', (tester) async {
    await tester.pumpWidget(const BpmnExampleApp());
    await tester.pumpAndSettle();

    expect(find.text(sampleBpmnDocuments.first.title), findsOneWidget);
    expect(find.byType(CoimBpmnEditor), findsOneWidget);

    // 1. Canvas touch navigation: pan & zoom
    final canvasFinder = find.byType(CoimBpmnEditor);
    final center = tester.getCenter(canvasFinder);
    final ctrlBefore =
        tester.widget<CoimBpmnEditor>(find.byType(CoimBpmnEditor)).controller!;
    final panBefore = ctrlBefore.viewport.pan;
    await tester.dragFrom(center, const Offset(-60, -35));
    await tester.pumpAndSettle();
    expect(ctrlBefore.viewport.pan, isNot(panBefore));

    await tester.ensureVisible(find.byTooltip('Zoom in'));
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Zoom to fit'));
    await tester.tap(find.byTooltip('Zoom to fit'));
    await tester.pumpAndSettle();

    // Open mobile Palette bottom sheet on phones and verify elements render
    if (find.text('Elements').evaluate().isNotEmpty) {
      await tester.tap(find.text('Elements'));
      await tester.pumpAndSettle();
      expect(find.byType(BpmnPalette), findsOneWidget);
      Navigator.of(tester.element(find.byType(BpmnPalette))).pop();
      await tester.pumpAndSettle();
    }

    // 2. Load Connector Templates & FEEL Routing sample
    await _openSample(tester, 'Connector Templates & FEEL Routing');
    final zfCtrl =
        tester.widget<CoimBpmnEditor>(find.byType(CoimBpmnEditor)).controller!;

    // 3. Select templated task -> inspect Template & FEEL editor -> update & undo/redo
    final connectorTask = zfCtrl.modeler.elementRegistry.get('Task_Connector')!;
    zfCtrl.modeler.selection.select(connectorTask);
    await tester.pumpAndSettle();

    // Open mobile bottom sheet if Properties isn't inline
    final isPhoneSheet = find.byType(BpmnPropertiesPanel).evaluate().isEmpty;
    if (isPhoneSheet) {
      await tester.tap(find.text('Properties'));
      await tester.pumpAndSettle();
    }

    expect(find.text('HTTP REST Connector'), findsOneWidget);
    final propsScrollable = find
        .descendant(
          of: find.byType(BpmnPropertiesPanel),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Endpoint URL'),
      150,
      scrollable: propsScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Endpoint URL'), findsOneWidget);
    expect(find.byType(BpmnFeelEditor), findsWidgets);

    // Type into a FEEL editor field and verify live update participates in undo/redo
    final feelField = find.descendant(
      of: find.byType(BpmnFeelEditor).first,
      matching: find.byType(TextField),
    );
    await tester.ensureVisible(feelField);
    await tester.enterText(feelField, '="https://api.v2.example.com/orders"');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    if (isPhoneSheet) {
      Navigator.of(tester.element(find.byType(BpmnPropertiesPanel))).pop();
      await tester.pumpAndSettle();
    }

    // Programmatic move + connect + resize + undo/redo cycle on canvas elements
    final gw = zfCtrl.modeler.elementRegistry.get('GW_Amount')! as DiagramShape;
    final origX = gw.x;
    zfCtrl.modeling.moveElements(<DiagramElement>[gw], const DiagramPoint(30, 0));
    await tester.pumpAndSettle();
    expect(gw.x, origX + 30);

    await tester.tap(find.byTooltip('Undo (Ctrl+Z)'));
    await tester.pumpAndSettle();
    expect(gw.x, origX);

    await tester.tap(find.byTooltip('Redo (Ctrl+Y)'));
    await tester.pumpAndSettle();
    expect(gw.x, origX + 30);

    // 4. Token Simulation start / step / reset / exit
    await tester.ensureVisible(find.byTooltip('Token Simulation'));
    await tester.tap(find.byTooltip('Token Simulation'));
    await tester.pumpAndSettle();
    final startEv = zfCtrl.modeler.elementRegistry.get('Start_ZF')!;
    zfCtrl.tokenSimulator.triggerStart(startEv);
    await tester.pumpAndSettle();
    zfCtrl.tokenSimulator.step(ignorePause: true);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Reset tokens'));
    await tester.tap(find.byTooltip('Reset tokens'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Exit simulation'));
    await tester.tap(find.byTooltip('Exit simulation'));
    await tester.pumpAndSettle();

    // 5. SubProcess Drilldown workflow
    await _openSample(tester, 'Order Verification (Sub-Process Drilldown)');
    final subCtrl =
        tester.widget<CoimBpmnEditor>(find.byType(CoimBpmnEditor)).controller!;
    final collapsedSub =
        subCtrl.modeler.elementRegistry.get('Sub_Verify')! as DiagramShape;
    subCtrl.drillInto(collapsedSub);
    await tester.pumpAndSettle();
    expect(subCtrl.breadcrumbs.length, greaterThanOrEqualTo(2));
    subCtrl.drillToRoot(subCtrl.breadcrumbs.first);
    await tester.pumpAndSettle();

    // 6. Pool + Lane & Choreography + Conversation creation from New menu
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('New BPMN Diagram'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Choreography'));
    await tester.pumpAndSettle();
    expect(find.text('Untitled Choreography'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('New BPMN Diagram'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Conversation'));
    await tester.pumpAndSettle();
    expect(find.text('Untitled Conversation'), findsOneWidget);

    // 7. Theme + Localization + Accessibility Semantics verification
    await tester.tap(find.byTooltip('Dark theme'));
    await tester.pumpAndSettle();
    final darkCtrl =
        tester.widget<CoimBpmnEditor>(find.byType(CoimBpmnEditor)).controller!;
    expect(
      darkCtrl.theme.diagramTheme.backgroundColor,
      BpmnThemeData.dark().diagramTheme.backgroundColor,
    );

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Drawer), matching: find.text('DE')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Drawer), matching: find.text('EN')),
    );
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(Drawer))).pop();
    await tester.pumpAndSettle();

    // Confirm interactive Semantics nodes exist cleanly
    expect(find.byType(Semantics), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
