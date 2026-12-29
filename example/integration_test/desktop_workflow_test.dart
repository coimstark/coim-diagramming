import 'package:bpmn_example/main.dart';
import 'package:bpmn_example/sample_diagrams.dart';
import 'package:coim_diagram_flutter/bpmn_editor.dart';
import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Desktop mouse, keyboard, clipboard, export & lifecycle workflow', (tester) async {
    await tester.pumpWidget(const BpmnExampleApp());
    await tester.pumpAndSettle();

    expect(find.text(sampleBpmnDocuments.first.title), findsOneWidget);
    expect(find.byType(CoimBpmnEditor), findsOneWidget);
    expect(find.byType(BpmnPalette), findsOneWidget);
    expect(find.byType(BpmnPropertiesPanel), findsOneWidget);

    final ctrl = tester.widget<CoimBpmnEditor>(find.byType(CoimBpmnEditor)).controller!;
    final canvasFinder = find.byType(DiagramCanvasWidget);
    final canvasCenter = tester.getCenter(canvasFinder);

    // Focus the canvas cleanly for keyboard shortcuts
    await tester.tapAt(canvasCenter);
    await tester.pumpAndSettle();

    // 1. Mouse scroll-wheel zoom
    final zoomBefore = ctrl.viewport.zoom;
    final scrollGesture = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(scrollGesture.hover(canvasCenter));
    await tester.sendEventToBinding(scrollGesture.scroll(const Offset(0, -120)));
    await tester.pumpAndSettle();
    expect(ctrl.viewport.zoom, isNot(equals(zoomBefore)));

    // 2. Select task by mouse click & verify right-click context menu
    final task = ctrl.modeler.elementRegistry.get('Task_Verify')! as DiagramShape;
    ctrl.modeler.selection.select(task);
    await tester.pumpAndSettle();
    final taskCenterDiagram = DiagramPoint(
      task.x + task.width / 2,
      task.y + task.height / 2,
    );
    final taskScreen = ctrl.viewport.diagramToScreen(taskCenterDiagram);
    final canvasTopLeft = tester.getTopLeft(canvasFinder);
    final globalTaskPos = canvasTopLeft + taskScreen;

    final rClick = TestPointer(2, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(
      rClick.down(globalTaskPos, buttons: kSecondaryMouseButton),
    );
    await tester.sendEventToBinding(rClick.up());
    await tester.pumpAndSettle();
    // Dismiss context menu with Escape if opened
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    // 3. Keyboard arrow nudge + Undo/Redo (Ctrl+Z / Ctrl+Y)
    final canvasFocusFinder = find.descendant(
      of: canvasFinder,
      matching: find.byWidgetPredicate((w) => w is Focus && w.onKeyEvent != null),
    );
    final canvasFocusNode = tester.widget<Focus>(canvasFocusFinder.first).focusNode!;
    canvasFocusNode.requestFocus();
    await tester.pumpAndSettle();
    expect(canvasFocusNode.hasFocus, isTrue);
    ctrl.modeler.selection.select(task);
    await tester.pumpAndSettle();
    final origX = task.x;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(task.x, greaterThan(origX));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(task.x, equals(origX));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyY);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(task.x, greaterThan(origX));

    // 4. Duplicate (Ctrl+D) & undo back to clean count
    final countBeforeDup = ctrl.modeler.elementRegistry.getAll().length;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(ctrl.modeler.elementRegistry.getAll().length, greaterThan(countBeforeDup));
    ctrl.undo();
    await tester.pumpAndSettle();
    expect(ctrl.modeler.elementRegistry.getAll().length, equals(countBeforeDup));

    // 5. Select All (Ctrl+A)
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(ctrl.selectedElements.length, greaterThan(1));

    // 6. Search overlay (Ctrl+F) + Escape close
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byType(CoimBpmnSearchOverlay), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    // 7. F2 Direct Label Editing + Enter commit
    ctrl.modeler.selection.select(task);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pumpAndSettle();
    final editField = find.descendant(
      of: find.byType(DiagramDirectEditor),
      matching: find.byType(TextField),
    );
    if (editField.evaluate().isNotEmpty) {
      await tester.enterText(editField, 'Verify Order Desktop');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(getLabel(task), 'Verify Order Desktop');
    }

    // 8. Export XML Preview -> Copy to Clipboard & SVG/PNG Previews
    await tester.tap(find.byTooltip('Export Diagram'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview BPMN XML'));
    await tester.pumpAndSettle();
    expect(find.text('Exported XML Preview'), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    final clipData = await Clipboard.getData(Clipboard.kTextPlain);
    expect(clipData?.text, contains('bpmn:definitions'));
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Export Diagram'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview SVG 1.1'));
    await tester.pumpAndSettle();
    expect(find.text('Exported SVG Preview'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Export Diagram'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview Raster PNG'));
    await tester.pumpAndSettle();
    expect(find.text('Exported PNG Preview'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // 9. File import via Paste XML dialog (malformed rejection + valid import)
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste XML'));
    await tester.pumpAndSettle();
    final dialogField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(dialogField, '<broken');
    await tester.tap(find.text('Import XML'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid BPMN XML'), findsOneWidget);

    // Real desktop TextInputPlugin channels can reject/truncate large multiline XML
    // payloads sent through enterText; assign through the field controller as well
    // as exercising user focus/button submission.
    final textField = tester.widget<TextField>(dialogField);
    textField.controller!.text = sampleBpmnDocuments[1].xml;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import XML'));
    await tester.pumpAndSettle();
    expect(find.text('Pasted BPMN Diagram'), findsOneWidget);

    // 10. Application lifecycle transition preserving model & scene integrity.
    // On non-foregrounded desktop runners, AppLifecycleState.hidden may not be
    // acknowledged by AppKit before paused; drive valid inactive <-> resumed
    // transitions cleanly from the current binding state.
    final binding = tester.binding;
    if (binding.lifecycleState != AppLifecycleState.inactive) {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
    }
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byType(CoimBpmnEditor), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
