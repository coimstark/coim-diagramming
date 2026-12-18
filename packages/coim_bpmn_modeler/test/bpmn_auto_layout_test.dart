import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

bool _rectOverlaps(DiagramRect a, DiagramRect b) {
  return a.left < b.right &&
      a.right > b.left &&
      a.top < b.bottom &&
      a.bottom > b.top;
}

void main() {
  group('BpmnAutoLayout', () {
    const autoLayout = BpmnAutoLayout();

    test('generates valid DI for DI-less cyclic branching process and preserves vendor extensions', () async {
      const noDiXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:camunda="http://camunda.org/schema/1.0/bpmn"
  id="Definitions_1"
  targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_1" isExecutable="true">
    <bpmn:startEvent id="Start_1" name="Start">
      <bpmn:outgoing>F1</bpmn:outgoing>
    </bpmn:startEvent>
    <bpmn:userTask id="Task_Review" name="Review" camunda:assignee="alice">
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:incoming>F_LoopBack</bpmn:incoming>
      <bpmn:outgoing>F2</bpmn:outgoing>
    </bpmn:userTask>
    <bpmn:exclusiveGateway id="GW_Approved" name="Approved?">
      <bpmn:incoming>F2</bpmn:incoming>
      <bpmn:outgoing>F_Yes</bpmn:outgoing>
      <bpmn:outgoing>F_LoopBack</bpmn:outgoing>
    </bpmn:exclusiveGateway>
    <bpmn:endEvent id="End_1" name="Done">
      <bpmn:incoming>F_Yes</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:textAnnotation id="Note_1"><bpmn:text>Loop comment</bpmn:text></bpmn:textAnnotation>
    <bpmn:association id="Assoc_1" sourceRef="Task_Review" targetRef="Note_1" />
    <bpmn:sequenceFlow id="F1" sourceRef="Start_1" targetRef="Task_Review" />
    <bpmn:sequenceFlow id="F2" sourceRef="Task_Review" targetRef="GW_Approved" />
    <bpmn:sequenceFlow id="F_Yes" name="Yes" sourceRef="GW_Approved" targetRef="End_1" />
    <bpmn:sequenceFlow id="F_LoopBack" name="Revise" sourceRef="GW_Approved" targetRef="Task_Review" />
  </bpmn:process>
</bpmn:definitions>
''';

      final res = autoLayout.layoutXml(noDiXml);
      expect(res.warnings, isEmpty);

      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(res.xml);

      final expectedIds = <String>[
        'Start_1',
        'Task_Review',
        'GW_Approved',
        'End_1',
        'Note_1',
        'F1',
        'F2',
        'F_Yes',
        'F_LoopBack',
        'Assoc_1',
      ];
      for (final id in expectedIds) {
        final el = modeler.elementRegistry.get(id);
        expect(el, isNotNull, reason: 'Missing element $id after layout');
      }

      final flowNodeIds = <String>[
        'Start_1',
        'Task_Review',
        'GW_Approved',
        'End_1',
      ];
      for (var i = 0; i < flowNodeIds.length; i++) {
        final a = modeler.elementRegistry.get(flowNodeIds[i])!;
        expect(a.bounds.width, greaterThan(0));
        expect(a.bounds.height, greaterThan(0));
        for (var j = i + 1; j < flowNodeIds.length; j++) {
          final b = modeler.elementRegistry.get(flowNodeIds[j])!;
          expect(
            _rectOverlaps(a.bounds, b.bounds),
            isFalse,
            reason: '${a.id} overlaps ${b.id}',
          );
        }
      }

      // Vendor extension attribute survived intact
      final reviewTask =
          modeler.elementRegistry.get('Task_Review')!.businessObject
              as ModdleElement;
      expect(reviewTask.get('camunda:assignee'), 'alice');

      final flow1 = modeler.elementRegistry.get('F1')! as DiagramConnection;
      expect(flow1.waypoints.length, greaterThanOrEqualTo(2));
    });

    test('lays out multi-pool collaboration with lanes, nested subprocess, boundary event, and message flows', () async {
      const collabNoDi = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  id="Definitions_Collab"
  targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:collaboration id="Collab_1">
    <bpmn:participant id="Pool_Customer" name="Customer" processRef="Proc_Cust" />
    <bpmn:participant id="Pool_Vendor" name="Vendor" processRef="Proc_Vend" />
    <bpmn:participant id="Pool_Empty" name="External" />
    <bpmn:messageFlow id="Msg_Order" name="Order" sourceRef="Task_Send" targetRef="Start_Vendor" />
  </bpmn:collaboration>
  <bpmn:process id="Proc_Cust" isExecutable="true">
    <bpmn:startEvent id="Start_Cust"><bpmn:outgoing>FC1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:sendTask id="Task_Send" name="Send Order">
      <bpmn:incoming>FC1</bpmn:incoming>
      <bpmn:outgoing>FC2</bpmn:outgoing>
    </bpmn:sendTask>
    <bpmn:endEvent id="End_Cust"><bpmn:incoming>FC2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="FC1" sourceRef="Start_Cust" targetRef="Task_Send" />
    <bpmn:sequenceFlow id="FC2" sourceRef="Task_Send" targetRef="End_Cust" />
  </bpmn:process>
  <bpmn:process id="Proc_Vend" isExecutable="true">
    <bpmn:laneSet id="LS_1">
      <bpmn:lane id="Lane_Sales" name="Sales">
        <bpmn:flowNodeRef>Start_Vendor</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>Sub_Fulfill</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>Boundary_Timeout</bpmn:flowNodeRef>
      </bpmn:lane>
      <bpmn:lane id="Lane_Ops" name="Ops">
        <bpmn:flowNodeRef>End_Vendor</bpmn:flowNodeRef>
      </bpmn:lane>
    </bpmn:laneSet>
    <bpmn:startEvent id="Start_Vendor">
      <bpmn:outgoing>FV1</bpmn:outgoing>
      <bpmn:messageEventDefinition id="MED_1" />
    </bpmn:startEvent>
    <bpmn:subProcess id="Sub_Fulfill" name="Fulfill">
      <bpmn:incoming>FV1</bpmn:incoming>
      <bpmn:outgoing>FV2</bpmn:outgoing>
      <bpmn:startEvent id="Sub_Start"><bpmn:outgoing>FS1</bpmn:outgoing></bpmn:startEvent>
      <bpmn:task id="Sub_Task" name="Pack"><bpmn:incoming>FS1</bpmn:incoming><bpmn:outgoing>FS2</bpmn:outgoing></bpmn:task>
      <bpmn:endEvent id="Sub_End"><bpmn:incoming>FS2</bpmn:incoming></bpmn:endEvent>
      <bpmn:sequenceFlow id="FS1" sourceRef="Sub_Start" targetRef="Sub_Task" />
      <bpmn:sequenceFlow id="FS2" sourceRef="Sub_Task" targetRef="Sub_End" />
    </bpmn:subProcess>
    <bpmn:boundaryEvent id="Boundary_Timeout" attachedToRef="Sub_Fulfill">
      <bpmn:timerEventDefinition id="TED_1" />
    </bpmn:boundaryEvent>
    <bpmn:endEvent id="End_Vendor"><bpmn:incoming>FV2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="FV1" sourceRef="Start_Vendor" targetRef="Sub_Fulfill" />
    <bpmn:sequenceFlow id="FV2" sourceRef="Sub_Fulfill" targetRef="End_Vendor" />
  </bpmn:process>
</bpmn:definitions>
''';

      final res = autoLayout.layoutXml(collabNoDi);
      expect(res.warnings.any((w) => w.elementId == 'Pool_Empty'), isTrue);

      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(res.xml);

      final poolCust = modeler.elementRegistry.get('Pool_Customer')!;
      final poolVend = modeler.elementRegistry.get('Pool_Vendor')!;
      expect(_rectOverlaps(poolCust.bounds, poolVend.bounds), isFalse);
      expect(poolVend.bounds.top, greaterThan(poolCust.bounds.bottom));

      final laneSales = modeler.elementRegistry.get('Lane_Sales')!;
      final laneOps = modeler.elementRegistry.get('Lane_Ops')!;
      expect(laneSales.bounds.left, greaterThan(poolVend.bounds.left));
      expect(
        laneOps.bounds.top,
        greaterThanOrEqualTo(laneSales.bounds.bottom - 1),
      );

      final sub = modeler.elementRegistry.get('Sub_Fulfill')!;
      final subTask = modeler.elementRegistry.get('Sub_Task')!;
      expect(sub.bounds.containsPoint(subTask.bounds.exactMid), isTrue);

      final boundary =
          modeler.elementRegistry.get('Boundary_Timeout')! as DiagramShape;
      expect(boundary.host?.id, 'Sub_Fulfill');

      final msgFlow =
          modeler.elementRegistry.get('Msg_Order')! as DiagramConnection;
      expect(msgFlow.waypoints.length, greaterThanOrEqualTo(2));
      modeler.dispose();
    });

    test('handles standalone Process 3-level nested lanes, boundary outgoing layering, '
        'DataInput/Output, Group enclosing, DI color preservation, & preserveExistingLayout', () async {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:color="http://www.omg.org/spec/BPMN/non-normative/color/1.0"
  id="D_Rich" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:category id="Cat_1">
    <bpmn:categoryValue id="CatVal_1" value="GroupScope" />
  </bpmn:category>
  <bpmn:process id="P_1" isExecutable="true">
    <bpmn:ioSpecification id="IO_1">
      <bpmn:dataInput id="DI_1" name="Input" />
      <bpmn:dataOutput id="DO_1" name="Output" />
      <bpmn:inputSet /><bpmn:outputSet />
    </bpmn:ioSpecification>
    <bpmn:laneSet id="LS_0">
      <bpmn:lane id="Lane_L0" name="Dept">
        <bpmn:childLaneSet id="LS_1">
          <bpmn:lane id="Lane_L1" name="Sub">
            <bpmn:childLaneSet id="LS_2">
              <bpmn:lane id="Lane_L2" name="Leaf">
                <bpmn:flowNodeRef>S1</bpmn:flowNodeRef>
                <bpmn:flowNodeRef>T_Host</bpmn:flowNodeRef>
                <bpmn:flowNodeRef>T_BoundaryNext</bpmn:flowNodeRef>
              </bpmn:lane>
            </bpmn:childLaneSet>
          </bpmn:lane>
        </bpmn:childLaneSet>
      </bpmn:lane>
    </bpmn:laneSet>
    <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:task id="T_Host" name="Host">
      <bpmn:categoryValueRef>CatVal_1</bpmn:categoryValueRef>
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:outgoing>F2</bpmn:outgoing>
      <bpmn:dataInputAssociation id="DIA_1">
        <bpmn:sourceRef>DI_1</bpmn:sourceRef>
      </bpmn:dataInputAssociation>
    </bpmn:task>
    <bpmn:boundaryEvent id="B_Err" attachedToRef="T_Host">
      <bpmn:outgoing>FB_Next</bpmn:outgoing>
      <bpmn:errorEventDefinition id="ED_1" />
    </bpmn:boundaryEvent>
    <bpmn:task id="T_BoundaryNext" name="Recover">
      <bpmn:categoryValueRef>CatVal_1</bpmn:categoryValueRef>
      <bpmn:incoming>FB_Next</bpmn:incoming>
    </bpmn:task>
    <bpmn:endEvent id="E1"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="T_Host" />
    <bpmn:sequenceFlow id="F2" sourceRef="T_Host" targetRef="E1" />
    <bpmn:sequenceFlow id="FB_Next" sourceRef="B_Err" targetRef="T_BoundaryNext" />
    <bpmn:group id="Group_1" categoryValueRef="CatVal_1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="Pl1" bpmnElement="P_1">
      <bpmndi:BPMNShape id="T_Host_di" bpmnElement="T_Host"
        color:background-color="#e8f5e9" color:border-color="#2e7d32">
        <dc:Bounds x="777" y="188" width="100" height="80" />
      </bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
      const layout = BpmnAutoLayout();
      final res1 = layout.layoutXml(xml);
      final res2 = layout.layoutXml(xml);
      String stripRandomDiIds(String s) => s.replaceAll(
        RegExp(r'BPMN(Diagram|Plane|Shape|Edge)_[a-z0-9]{7}'),
        r'BPMN$1_ID',
      );
      expect(stripRandomDiIds(res1.xml), equals(stripRandomDiIds(res2.xml)));

      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(res1.xml);

      final lane0 = modeler.elementRegistry.get('Lane_L0')!;
      final lane1 = modeler.elementRegistry.get('Lane_L1')!;
      final lane2 = modeler.elementRegistry.get('Lane_L2')!;
      final host = modeler.elementRegistry.get('T_Host')!;
      final rec = modeler.elementRegistry.get('T_BoundaryNext')!;
      final group = modeler.elementRegistry.get('Group_1')!;

      expect(lane1.bounds.left, greaterThan(lane0.bounds.left));
      expect(lane2.bounds.left, greaterThan(lane1.bounds.left));
      // Flow nodes sit right of all 3 nested lane headers!
      expect(
        modeler.elementRegistry.get('S1')!.bounds.left,
        greaterThan(lane2.bounds.left + 30),
      );
      // Boundary outgoing target laid out strictly right of host!
      expect(rec.bounds.left, greaterThan(host.bounds.right));
      // DataInput & DataOutput placed with DI
      expect(modeler.elementRegistry.get('DI_1'), isNotNull);
      expect(modeler.elementRegistry.get('DO_1'), isNotNull);
      // Group encloses T_Host and T_BoundaryNext
      expect(group.bounds.containsPoint(host.bounds.exactMid), isTrue);
      expect(group.bounds.containsPoint(rec.bounds.exactMid), isTrue);
      // Existing colors preserved
      expect(
        getDi(modeler.elementRegistry.get('T_Host'))!
            .get('color:background-color'),
        '#e8f5e9',
      );
      modeler.dispose();

      // preserveExistingLayout keeps T_Host at manual x=777, y=188 while laying out missing shapes
      final preserved = layout.layoutXml(
        xml,
        options: const BpmnAutoLayoutOptions(preserveExistingLayout: true),
      );
      final pm = HeadlessBpmnModeler()..importXmlSync(preserved.xml);
      final pHost = pm.elementRegistry.get('T_Host')! as DiagramShape;
      expect(pHost.x, 777);
      expect(pHost.y, 188);
      expect(pm.elementRegistry.get('S1'), isNotNull);
      pm.dispose();
    });
  });
}
