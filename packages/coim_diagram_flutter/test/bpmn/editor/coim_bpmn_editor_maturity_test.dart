import 'dart:io';

import 'package:coim_diagram_flutter/bpmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimBpmnEditor supports custom chrome builders and execution state', (
    tester,
  ) async {
    final ctrl = CoimBpmnController()..createDiagram();
    addTearDown(ctrl.dispose);
    final task = ctrl.createTask(name: 'Approve', position: const Offset(300, 180));
    List<DiagramElement> lastSel = const [];

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimBpmnEditor(
            controller: ctrl,
            onSelectionChanged: (sel) => lastSel = sel,
            toolbarBuilder: (_, _) => const SizedBox(height: 36, child: Text('CUSTOM_TOOLBAR')),
            paletteBuilder: (_, _) => const Text('CUSTOM_PALETTE'),
            inspectorBuilder: (_, _) => const Text('CUSTOM_INSPECTOR'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CUSTOM_TOOLBAR'), findsOneWidget);
    expect(find.text('CUSTOM_PALETTE'), findsOneWidget);
    expect(find.text('CUSTOM_INSPECTOR'), findsOneWidget);

    ctrl.clearSelection();
    ctrl.focusElement(task.id, zoom: 1.2);
    ctrl.applyExecutionState({task.id: BpmnElementStatus.warning}, badges: {task.id: 'SLA 4h'});
    await tester.pumpAndSettle();

    expect(lastSel.map((e) => e.id), [task.id]);
    expect(ctrl.statusOf(task.id), BpmnElementStatus.warning);
    expect(find.text('SLA 4h'), findsOneWidget);

    ctrl.clearAllBadges();
    await tester.pumpAndSettle();
    expect(find.text('SLA 4h'), findsNothing);
  });

  test('CoimBpmnController.importFile loads BPMN from disk', () async {
    final dir = await Directory.systemTemp.createTemp('coim_bpmn_ed_');
    try {
      final ctrl = CoimBpmnController()..createDiagram();
      final xml = ctrl.saveXmlSync().xml;
      final file = File('${dir.path}/sample.bpmn');
      await file.writeAsString(xml);

      final ctrl2 = CoimBpmnController();
      await ctrl2.importFile(file);
      expect(ctrl2.hasDocument, isTrue);
      ctrl.dispose();
      ctrl2.dispose();
    } finally {
      await dir.delete(recursive: true);
    }
  });
}
