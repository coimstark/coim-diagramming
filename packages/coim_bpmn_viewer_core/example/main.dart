import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';

void main() {
  const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" id="D1" targetNamespace="http://coim.dev">
  <bpmn:process id="P1"><bpmn:startEvent id="S1" name="Start"/></bpmn:process>
  <bpmndi:BPMNDiagram id="BD1"><bpmndi:BPMNPlane id="BP1" bpmnElement="P1">
    <bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="100" y="100" width="36" height="36"/></bpmndi:BPMNShape>
  </bpmndi:BPMNPlane></bpmndi:BPMNDiagram>
</bpmn:definitions>''';
  final viewer = HeadlessBpmnViewer();
  viewer.importXmlSync(xml);
  print('SVG length: ${viewer.saveSvg().length}');
  viewer.dispose();
}
