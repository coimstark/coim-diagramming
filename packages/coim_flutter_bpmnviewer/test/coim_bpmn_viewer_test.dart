import 'dart:convert';

import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const String _sampleBpmnXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="D1" targetNamespace="http://coim.dev">
  <bpmn:process id="P1" isExecutable="true">
    <bpmn:startEvent id="S1" name="Start"/>
    <bpmn:userTask id="T1" name="Review Order"/>
    <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="T1"/>
  </bpmn:process>
  <bpmndi:BPMNDiagram id="BD1">
    <bpmndi:BPMNPlane id="BP1" bpmnElement="P1">
      <bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="100" y="120" width="36" height="36"/></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="T1_di" bpmnElement="T1"><dc:Bounds x="200" y="98" width="100" height="80"/></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="F1_di" bpmnElement="F1">
        <di:waypoint x="136" y="138"/>
        <di:waypoint x="200" y="138"/>
      </bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>''';

final class _FakeAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = utf8.encode(_sampleBpmnXml);
    return ByteData.view(Uint8List.fromList(bytes).buffer);
  }
}

void main() {
  testWidgets(
    'CoimBpmnViewer.xml and .asset and .memory and .document render cleanly',
    (tester) async {
      final moddle = BpmnModdle();
      final defs =
          moddle.fromXmlSync(_sampleBpmnXml).rootElement as BpmnDefinitions;
      final memBytes = Uint8List.fromList(utf8.encode(_sampleBpmnXml));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                Expanded(child: CoimBpmnViewer.xml(_sampleBpmnXml)),
                Expanded(
                  child: CoimBpmnViewer.asset(
                    'assets/process.bpmn',
                    assetBundle: _FakeAssetBundle(),
                  ),
                ),
                Expanded(child: CoimBpmnViewer.memory(memBytes)),
                Expanded(
                  child: CoimBpmnViewer.document(
                    defs,
                    interactive: false,
                    showMinimap: false,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CoimBpmnViewer), findsNWidgets(4));
      expect(find.byType(DiagramMinimap), findsNWidgets(3));
    },
  );

  testWidgets(
    'CoimBpmnViewerController exports SVG and PNG without editing stack',
    (tester) async {
      final ctrl = CoimBpmnViewerController();
      ctrl.importXmlSync(_sampleBpmnXml);
      ctrl.markElement('T1', status: BpmnElementStatus.active);
      expect(ctrl.statusOf('T1'), BpmnElementStatus.active);
      expect(ctrl.exportSvg(), contains('Review Order'));
      final png = await tester.runAsync(() => ctrl.exportPng());
      expect(png, isNotNull);
      expect(png!.length, greaterThan(100));
      ctrl.dispose();
    },
  );
}
