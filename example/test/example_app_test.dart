import 'package:bpmn_example/main.dart';
import 'package:bpmn_example/sample_diagrams.dart';
import 'package:coim_diagram_flutter/bpmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Example app loads sample diagrams, toggles viewer/modeler, status, theme & exports cleanly across mobile & desktop',
      (tester) async {
    for (final size in const <Size>[
      Size(390, 844),
      Size(820, 1180),
      Size(1440, 900),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const BpmnExampleApp());
      await tester.pumpAndSettle();

      expect(find.text(sampleBpmnDocuments.first.title), findsOneWidget);
      expect(find.byType(CoimBpmnEditor), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    // Switch to Viewer mode and back
    await tester.tap(find.byTooltip('Switch to Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimBpmnViewer), findsOneWidget);

    await tester.tap(find.byTooltip('Switch to Modeler'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimBpmnEditor), findsOneWidget);

    // Toggle status visualization, diff overlay, & dark mode
    await tester.tap(find.byTooltip('Process Status Visualization'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Highlight Changes vs Opened Baseline'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Diff vs baseline:'), findsOneWidget);

    await tester.tap(find.byTooltip('Dark theme'));
    await tester.pumpAndSettle();
    final modelerWidget = tester.widget<CoimBpmnEditor>(find.byType(CoimBpmnEditor));
    expect(
      modelerWidget.controller!.theme.diagramTheme.backgroundColor,
      BpmnThemeData.dark().diagramTheme.backgroundColor,
    );

    // Open XML & SVG export previews
    await tester.tap(find.byTooltip('Export Diagram'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview SVG 1.1'));
    await tester.pumpAndSettle();
    expect(find.text('Exported SVG Preview'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Open document browser drawer -> switch locale to DE, then ID, then EN
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Drawer), matching: find.text('DE')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Eigenschaften'), findsOneWidget);

    await tester.tap(
      find.descendant(of: find.byType(Drawer), matching: find.text('ID')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Properti'), findsOneWidget);

    await tester.tap(
      find.descendant(of: find.byType(Drawer), matching: find.text('EN')),
    );
    await tester.pumpAndSettle();

    // Load Auto-Layout, Collapsed SubProcess Drilldown, Transaction,
    // Zeebe+FEEL Templates, Choreography & Conversation samples
    for (final sampleTitle in const <String>[
      'Order Verification (Sub-Process Drilldown)',
      'Booking Transaction & Compensation',
      'Connector Templates & FEEL Routing',
      'Order Negotiation (Choreography)',
      'Partner Sync (Conversation)',
      'Auto-Layout Semantic Graph',
    ]) {
      if (find.byType(Drawer).evaluate().isEmpty) {
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();
      }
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
      expect(find.text(sampleTitle), findsOneWidget);
      expect(find.byType(Drawer), findsNothing);
    }

    // Create a brand new Choreography and Conversation diagram from New menu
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

    // Reload Connector Templates sample, verify Element Template registration
    // & FEEL context variables work via public SDK APIs
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    final tplSample = find.descendant(
      of: find.byType(Drawer),
      matching: find.text('Connector Templates & FEEL Routing'),
    );
    await tester.scrollUntilVisible(
      tplSample,
      200,
      scrollable: find
          .descendant(
            of: find.byType(Drawer),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(tplSample);
    await tester.pumpAndSettle();
    final ctrl = tester.widget<CoimBpmnEditor>(find.byType(CoimBpmnEditor)).controller!;
    final connectorTask = ctrl.modeler.elementRegistry.get('Task_Connector')!;
    ctrl.modeler.selection.select(connectorTask);
    await tester.pumpAndSettle();
    expect(find.text('HTTP REST Connector'), findsOneWidget);
    expect(find.text('Endpoint URL'), findsOneWidget);
    expect(ctrl.feelContextVariables.any((FeelVariableInfo v) => v.name == 'orderTotal'), isTrue);

    // Verify Paste XML dialog handles malformed XML cleanly & imports valid XML
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste XML'));
    await tester.pumpAndSettle();
    final dialogField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(dialogField, '<not-valid-xml');
    await tester.tap(find.text('Import XML'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid BPMN XML'), findsOneWidget);

    await tester.enterText(dialogField, sampleBpmnDocuments[1].xml);
    await tester.tap(find.text('Import XML'));
    await tester.pumpAndSettle();
    expect(find.text('Pasted BPMN Diagram'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
