import 'dart:io';

import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _sampleBpmnXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Defs_1" targetNamespace="http://coim.uk/bpmn">
  <bpmn:process id="Proc_1" isExecutable="true">
    <bpmn:startEvent id="Start_1" name="Start" />
    <bpmn:task id="Task_1" name="Review Order" />
    <bpmn:sequenceFlow id="Flow_1" sourceRef="Start_1" targetRef="Task_1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="BD_1">
    <bpmndi:BPMNPlane id="BP_1" bpmnElement="Proc_1">
      <bpmndi:BPMNShape id="Start_1_di" bpmnElement="Start_1">
        <dc:Bounds x="100" y="100" width="36" height="36" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_1_di" bpmnElement="Task_1">
        <dc:Bounds x="200" y="78" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="Flow_1_di" bpmnElement="Flow_1">
        <di:waypoint x="136" y="118" />
        <di:waypoint x="200" y="118" />
      </bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>''';

void main() {
  testWidgets('emptyBuilder renders when controller has no document yet', (
    tester,
  ) async {
    final ctrl = CoimBpmnViewerController();
    addTearDown(ctrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimBpmnViewer.controller(
            controller: ctrl,
            emptyBuilder: (_) => const Text('NO_DOC'),
          ),
        ),
      ),
    );
    expect(find.text('NO_DOC'), findsOneWidget);

    ctrl.importXmlSync(_sampleBpmnXml);
    await tester.pumpAndSettle();
    expect(ctrl.hasDocument, isTrue);
    expect(find.text('NO_DOC'), findsNothing);
  });

  testWidgets('applyExecutionState, badges, focusElement, and selection callback', (
    tester,
  ) async {
    final ctrl = CoimBpmnViewerController()..importXmlSync(_sampleBpmnXml);
    addTearDown(ctrl.dispose);
    List<DiagramElement> lastSelection = const [];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 600,
            child: CoimBpmnViewer.controller(
              controller: ctrl,
              onSelectionChanged: (sel) => lastSelection = sel,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    ctrl.applyExecutionState(
      const {
        'Start_1': BpmnElementStatus.completed,
        'Task_1': BpmnElementStatus.active,
      },
      badges: const {'Task_1': '2x'},
      activeFlowIds: const {'Flow_1'},
    );
    await tester.pumpAndSettle();

    expect(ctrl.statusOf('Start_1'), BpmnElementStatus.completed);
    expect(ctrl.statusOf('Task_1'), BpmnElementStatus.active);
    expect(ctrl.statusOf('Flow_1'), BpmnElementStatus.active);
    expect(find.text('2x'), findsOneWidget);

    ctrl.focusElement('Task_1', zoom: 1.5);
    await tester.pumpAndSettle();
    expect(lastSelection.map((e) => e.id), ['Task_1']);

    ctrl.removeBadge('Task_1');
    await tester.pumpAndSettle();
    expect(find.text('2x'), findsNothing);

    ctrl.clearSelection();
    expect(ctrl.selectedElements, isEmpty);
  });

  testWidgets('CoimBpmnViewer.file loads from local File', (tester) async {
    final dir = await tester.runAsync(() => Directory.systemTemp.createTemp('coim_bpmn_f_'));
    final file = File('${dir!.path}/order.bpmn');
    await tester.runAsync(() => file.writeAsString(_sampleBpmnXml));
    addTearDown(() => tester.runAsync(() => dir.delete(recursive: true)));

    final ctrl = CoimBpmnViewerController();
    addTearDown(ctrl.dispose);
    await tester.runAsync(() => ctrl.importFile(file));
    expect(ctrl.hasDocument, isTrue);
    expect(ctrl.viewer.elementRegistry.get('Task_1'), isNotNull);
  });
}
