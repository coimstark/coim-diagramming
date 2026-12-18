import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'HeadlessBpmnViewer imports BPMN and exports SVG without editing stack',
    () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" id="D1" targetNamespace="http://coim.dev">
  <bpmn:process id="P1" isExecutable="true">
    <bpmn:startEvent id="S1" name="Begin"/>
    <bpmn:task id="T1" name="Review"/>
  </bpmn:process>
  <bpmndi:BPMNDiagram id="BD1"><bpmndi:BPMNPlane id="BP1" bpmnElement="P1">
    <bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="100" y="100" width="36" height="36"/></bpmndi:BPMNShape>
    <bpmndi:BPMNShape id="T1_di" bpmnElement="T1"><dc:Bounds x="200" y="78" width="100" height="80"/></bpmndi:BPMNShape>
  </bpmndi:BPMNPlane></bpmndi:BPMNDiagram>
</bpmn:definitions>''';

      final viewer = HeadlessBpmnViewer();
      final res = viewer.importXmlSync(xml);
      expect(res.warnings, isEmpty);
      expect(viewer.elementRegistry.get('T1'), isNotNull);
      expect(
        viewer.search
            .find('Review', labelExtractor: getLabel)
            .map((r) => r.element.id),
        contains('T1'),
      );
      expect(viewer.saveSvg(), contains('<svg'));
      // Zero editing CommandStack registered in viewer services
      expect(viewer.services.has<HeadlessBpmnViewer>(), isTrue);
      expect(viewer.services.tryGetByName<Object>('commandStack'), isNull);
      viewer.dispose();
    },
  );
}
