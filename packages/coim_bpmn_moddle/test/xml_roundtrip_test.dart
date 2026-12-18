import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:test/test.dart';

void main() {
  group('BPMN XML round-trip preservation', () {
    test(
      'round-trips complete BPMN collaboration, lanes, expressions, and DI',
      () {
        const sampleXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn2:definitions xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
                   xmlns:bpmn2="http://www.omg.org/spec/BPMN/20100524/MODEL"
                   xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
                   xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
                   xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
                   xmlns:bioc="http://bpmn.io/schema/bpmn/biocolor/1.0"
                   xmlns:color="http://www.omg.org/spec/BPMN/non-normative/color/1.0"
                   id="Defs_1"
                   targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn2:collaboration id="Collab_1">
    <bpmn2:participant id="Part_1" name="Customer" processRef="Proc_1" />
  </bpmn2:collaboration>
  <bpmn2:process id="Proc_1" isExecutable="true">
    <bpmn2:laneSet id="LaneSet_1">
      <bpmn2:lane id="Lane_1" name="Reviewers">
        <bpmn2:flowNodeRef>Start_1</bpmn2:flowNodeRef>
        <bpmn2:flowNodeRef>Task_1</bpmn2:flowNodeRef>
      </bpmn2:lane>
    </bpmn2:laneSet>
    <bpmn2:startEvent id="Start_1" name="Start">
      <bpmn2:outgoing>Flow_1</bpmn2:outgoing>
    </bpmn2:startEvent>
    <bpmn2:userTask id="Task_1" name="Approve&#10;Order">
      <bpmn2:documentation>Check line items &amp; totals.</bpmn2:documentation>
      <bpmn2:incoming>Flow_1</bpmn2:incoming>
      <bpmn2:outgoing>Flow_2</bpmn2:outgoing>
    </bpmn2:userTask>
    <bpmn2:endEvent id="End_1" name="Done">
      <bpmn2:incoming>Flow_2</bpmn2:incoming>
    </bpmn2:endEvent>
    <bpmn2:sequenceFlow id="Flow_1" sourceRef="Start_1" targetRef="Task_1" />
    <bpmn2:sequenceFlow id="Flow_2" sourceRef="Task_1" targetRef="End_1">
      <bpmn2:conditionExpression xsi:type="bpmn2:tFormalExpression">\${approved == true}</bpmn2:conditionExpression>
    </bpmn2:sequenceFlow>
  </bpmn2:process>
  <bpmndi:BPMNDiagram id="BPMNDiagram_1">
    <bpmndi:BPMNPlane id="BPMNPlane_1" bpmnElement="Collab_1">
      <bpmndi:BPMNShape id="Part_1_di" bpmnElement="Part_1" isHorizontal="true">
        <dc:Bounds x="120" y="60" width="600" height="250" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_1_di" bpmnElement="Task_1" bioc:stroke="#0d4372" bioc:fill="#bbdefb" color:background-color="#bbdefb" color:border-color="#0d4372">
        <dc:Bounds x="260" y="140" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="Flow_1_di" bpmnElement="Flow_1">
        <di:waypoint x="210" y="180" />
        <di:waypoint x="260" y="180" />
      </bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn2:definitions>''';

        final moddle = BpmnModdle();
        final parsed = moddle.fromXmlSync(sampleXml);
        expect(parsed.warnings, isEmpty);

        final defs = parsed.rootElement as BpmnDefinitions;
        expect(defs.id, 'Defs_1');
        final collab = defs.rootElements[0] as BpmnCollaboration;
        final proc = defs.rootElements[1] as BpmnProcess;
        expect(collab.participants.single.processRef, same(proc));

        final task = parsed.elementsById['Task_1'] as BpmnUserTask;
        expect(task.name, 'Approve\nOrder');
        expect(task.documentation.single.text, 'Check line items & totals.');
        expect(task.incoming.single.id, 'Flow_1');
        expect(task.outgoing.single.id, 'Flow_2');

        final flow2 = parsed.elementsById['Flow_2'] as BpmnSequenceFlow;
        expect(flow2.conditionExpression, isA<BpmnFormalExpression>());
        expect(
          (flow2.conditionExpression! as BpmnFormalExpression).body,
          r'${approved == true}',
        );

        final serialized = moddle.toXmlSync(defs, format: true);
        expect(serialized.warnings, isEmpty);
        expect(serialized.xml, contains('<bpmn2:definitions'));
        expect(serialized.xml, contains('xsi:type="bpmn2:tFormalExpression"'));
        expect(serialized.xml, contains('Approve&#10;Order'));

        final reparsed = moddle.fromXmlSync(serialized.xml);
        expect(reparsed.warnings, isEmpty);
        final reparsedTask = reparsed.elementsById['Task_1'] as BpmnUserTask;
        expect(reparsedTask.name, 'Approve\nOrder');
        expect(
          reparsedTask.documentation.single.text,
          'Check line items & totals.',
        );
        final reparsedShape =
            reparsed.elementsById['Task_1_di'] as BpmndiBpmnShape;
        expect(reparsedShape.biocStroke, '#0d4372');
        expect(reparsedShape.colorBackgroundColor, '#bbdefb');
      },
    );

    test(
      'preserves unknown vendor namespaces, attributes, and ExtensionElements',
      () {
        const xmlWithVendorExt = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
                  xmlns:vendor="http://vendor.example.com/ext"
                  id="Defs_Vendor">
  <bpmn:process id="Proc_Vendor" vendor:customAttr="xyz">
    <bpmn:extensionElements>
      <vendor:policy enabled="true">
        <vendor:rule code="R1">Allow review</vendor:rule>
      </vendor:policy>
    </bpmn:extensionElements>
  </bpmn:process>
</bpmn:definitions>''';

        final moddle = BpmnModdle();
        final p1 = moddle.fromXmlSync(xmlWithVendorExt);
        expect(p1.warnings, isEmpty);

        final proc = p1.elementsById['Proc_Vendor'] as BpmnProcess;
        expect(proc.extensionAttrs['vendor:customAttr'], 'xyz');
        final extValues = proc.extensionElements!.values;
        expect(extValues, hasLength(1));
        final policy = extValues.single as ModdleAnyElement;
        expect(policy.moddleType, 'vendor:policy');
        expect(policy.extensionAttrs['enabled'], 'true');
        expect(policy.genericChildren.single.bodyText, 'Allow review');

        final out = moddle.toXmlSync(p1.rootElement, format: true);
        expect(out.warnings, isEmpty);
        expect(
          out.xml,
          contains('xmlns:vendor="http://vendor.example.com/ext"'),
        );
        expect(out.xml, contains('vendor:customAttr="xyz"'));
        expect(out.xml, contains('<vendor:policy enabled="true">'));
        expect(
          out.xml,
          contains('<vendor:rule code="R1">Allow review</vendor:rule>'),
        );

        final p2 = moddle.fromXmlSync(out.xml);
        expect(p2.warnings, isEmpty);
        final proc2 = p2.elementsById['Proc_Vendor'] as BpmnProcess;
        expect(proc2.extensionAttrs['vendor:customAttr'], 'xyz');
        final policy2 =
            proc2.extensionElements!.values.single as ModdleAnyElement;
        expect(policy2.genericChildren.single.bodyText, 'Allow review');
      },
    );

    test('round-trips Camunda 7 and Zeebe extensions cleanly', () {
      const camundaXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
                  xmlns:camunda="http://camunda.org/schema/1.0/bpmn"
                  id="Defs_Camunda">
  <bpmn:process id="Proc_Camunda" camunda:historyTimeToLive="P30D">
    <bpmn:serviceTask id="Svc_1" camunda:asyncBefore="true" camunda:class="com.example.Worker" />
  </bpmn:process>
</bpmn:definitions>''';

      final camundaModdle = BpmnModdle.withCamunda();
      final cRes = camundaModdle.fromXmlSync(camundaXml);
      expect(cRes.warnings, isEmpty);

      final proc = cRes.elementsById['Proc_Camunda'] as BpmnProcess;
      expect(proc.camundaHistoryTimeToLive, 'P30D');
      final svc = cRes.elementsById['Svc_1'] as BpmnServiceTask;
      expect(svc.camundaAsyncBefore, isTrue);
      expect(svc.camundaClass, 'com.example.Worker');

      final cOut = camundaModdle.toXmlSync(cRes.rootElement, format: true);
      final cReparsed = camundaModdle.fromXmlSync(cOut.xml);
      expect(cReparsed.warnings, isEmpty);
      expect(
        (cReparsed.elementsById['Svc_1'] as BpmnServiceTask).camundaAsyncBefore,
        isTrue,
      );

      const zeebeXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
                  xmlns:zeebe="http://camunda.org/schema/zeebe/1.0"
                  id="Defs_Zeebe">
  <bpmn:process id="Proc_Zeebe">
    <bpmn:serviceTask id="Svc_2">
      <bpmn:extensionElements>
        <zeebe:taskDefinition type="payment-worker" retries="3" />
      </bpmn:extensionElements>
    </bpmn:serviceTask>
  </bpmn:process>
</bpmn:definitions>''';

      final zeebeModdle = BpmnModdle.withZeebe();
      final zRes = zeebeModdle.fromXmlSync(zeebeXml);
      expect(zRes.warnings, isEmpty);

      final zSvc = zRes.elementsById['Svc_2'] as BpmnServiceTask;
      final taskDef =
          zSvc.extensionElements!.values.single as ZeebeTaskDefinition;
      expect(taskDef.elementType, 'payment-worker');
      expect(taskDef.retries, '3');

      final zOut = zeebeModdle.toXmlSync(zRes.rootElement, format: true);
      final zReparsed = zeebeModdle.fromXmlSync(zOut.xml);
      expect(zReparsed.warnings, isEmpty);
      final zSvc2 = zReparsed.elementsById['Svc_2'] as BpmnServiceTask;
      expect(
        (zSvc2.extensionElements!.values.single as ZeebeTaskDefinition)
            .elementType,
        'payment-worker',
      );
    });
  });
}
