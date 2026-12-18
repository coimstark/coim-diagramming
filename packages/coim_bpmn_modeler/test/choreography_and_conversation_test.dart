import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

const String _omgChoreographyXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
    xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
    xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
    xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
    xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
    id="Definitions_Chor1"
    targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:choreography id="Choreography_1">
    <bpmn:participant id="Participant_Buyer" name="Buyer" />
    <bpmn:participant id="Participant_Seller" name="Seller" />
    <bpmn:messageFlow id="MF_Order" name="Order Request" sourceRef="Participant_Buyer" targetRef="Participant_Seller" />
    <bpmn:messageFlow id="MF_Confirm" name="Order Confirmation" sourceRef="Participant_Seller" targetRef="Participant_Buyer" />
    <bpmn:startEvent id="Start_1" name="Need Order">
      <bpmn:outgoing>Flow_1</bpmn:outgoing>
    </bpmn:startEvent>
    <bpmn:choreographyTask id="ChorTask_1" name="Place Order" initiatingParticipantRef="Participant_Buyer">
      <bpmn:incoming>Flow_1</bpmn:incoming>
      <bpmn:outgoing>Flow_2</bpmn:outgoing>
      <bpmn:participantRef>Participant_Buyer</bpmn:participantRef>
      <bpmn:participantRef>Participant_Seller</bpmn:participantRef>
      <bpmn:messageFlowRef>MF_Order</bpmn:messageFlowRef>
      <bpmn:messageFlowRef>MF_Confirm</bpmn:messageFlowRef>
    </bpmn:choreographyTask>
    <bpmn:subChoreography id="SubChor_1" name="Fulfill Shipment" initiatingParticipantRef="Participant_Seller">
      <bpmn:incoming>Flow_2</bpmn:incoming>
      <bpmn:outgoing>Flow_3</bpmn:outgoing>
      <bpmn:participantRef>Participant_Seller</bpmn:participantRef>
      <bpmn:participantRef>Participant_Buyer</bpmn:participantRef>
      <bpmn:task id="InnerTask_Placeholder" />
    </bpmn:subChoreography>
    <bpmn:endEvent id="End_1" name="Done">
      <bpmn:incoming>Flow_3</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:sequenceFlow id="Flow_1" sourceRef="Start_1" targetRef="ChorTask_1" />
    <bpmn:sequenceFlow id="Flow_2" sourceRef="ChorTask_1" targetRef="SubChor_1" />
    <bpmn:sequenceFlow id="Flow_3" sourceRef="SubChor_1" targetRef="End_1" />
  </bpmn:choreography>
  <bpmndi:BPMNDiagram id="BPMNDiagram_1">
    <bpmndi:BPMNPlane id="BPMNPlane_1" bpmnElement="Choreography_1">
      <bpmndi:BPMNShape id="Start_1_di" bpmnElement="Start_1">
        <dc:Bounds x="100" y="182" width="36" height="36" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="ChorTask_1_di" bpmnElement="ChorTask_1">
        <dc:Bounds x="200" y="130" width="150" height="140" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="ChorTask_1_BandTop_di" bpmnElement="Participant_Buyer"
          isMessageVisible="true" participantBandKind="top_initiating"
          choreographyActivityShape="ChorTask_1_di">
        <dc:Bounds x="200" y="130" width="150" height="20" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="ChorTask_1_BandBot_di" bpmnElement="Participant_Seller"
          isMessageVisible="false" participantBandKind="bottom_non_initiating"
          choreographyActivityShape="ChorTask_1_di">
        <dc:Bounds x="200" y="250" width="150" height="20" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="SubChor_1_di" bpmnElement="SubChor_1" isExpanded="false">
        <dc:Bounds x="420" y="130" width="150" height="140" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="SubChor_1_BandTop_di" bpmnElement="Participant_Seller"
          isMessageVisible="false" participantBandKind="top_initiating"
          choreographyActivityShape="SubChor_1_di">
        <dc:Bounds x="420" y="130" width="150" height="20" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="SubChor_1_BandBot_di" bpmnElement="Participant_Buyer"
          isMessageVisible="false" participantBandKind="bottom_non_initiating"
          choreographyActivityShape="SubChor_1_di">
        <dc:Bounds x="420" y="250" width="150" height="20" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_1_di" bpmnElement="End_1">
        <dc:Bounds x="640" y="182" width="36" height="36" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="Flow_1_di" bpmnElement="Flow_1">
        <di:waypoint x="136" y="200" />
        <di:waypoint x="200" y="200" />
      </bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Flow_2_di" bpmnElement="Flow_2">
        <di:waypoint x="350" y="200" />
        <di:waypoint x="420" y="200" />
      </bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Flow_3_di" bpmnElement="Flow_3">
        <di:waypoint x="570" y="200" />
        <di:waypoint x="640" y="200" />
      </bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>''';

void main() {
  group('OMG BPMN 2.0.2 Choreography & Conversation Modeling', () {
    test(
      'imports OMG Choreography XML with shared Participants and zero warnings',
      () async {
        final modeler = HeadlessBpmnModeler();
        final res = await modeler.importXml(_omgChoreographyXml);
        expect(res.warnings, isEmpty);
        expect(res.roots, hasLength(1));

        final task = modeler.elementRegistry.get('ChorTask_1') as DiagramShape?;
        expect(task, isNotNull);
        final bands = resolveChoreographyBands(task!);
        expect(bands.topBands, hasLength(1));
        expect(bands.bottomBands, hasLength(1));
        expect(bands.topBands.first.name, 'Buyer');
        expect(bands.topBands.first.isInitiating, isTrue);
        expect(bands.topBands.first.isMessageVisible, isTrue);
        expect(bands.bottomBands.first.name, 'Seller');
        expect(bands.bottomBands.first.isInitiating, isFalse);

        final exported = await modeler.saveXml();
        expect(
          exported.xml,
          contains('choreographyActivityShape="ChorTask_1_di"'),
        );
        expect(exported.xml, contains('participantBandKind="top_initiating"'));
        expect(exported.xml, contains('isMessageVisible="true"'));
      },
    );

    test('transactional Choreography creation, participant bands, move/resize/delete & undo/redo', () {
      final modeler = HeadlessBpmnModeler();
      final init = modeler.createChoreographyDiagram();
      expect(init.warnings, isEmpty);

      final act = modeler.modeling.createChoreographyActivity(
        type: 'bpmn:ChoreographyTask',
        name: 'Negotiate Contract',
        position: const DiagramPoint(240, 200),
        participantNames: const <String>['Customer', 'Vendor'],
      );
      expect(act.businessObject, isA<ModdleElement>());
      final bo = act.businessObject! as ModdleElement;
      expect(bo.get('participantRef'), hasLength(2));
      expect(getChoreographyBandDis(act), hasLength(2));

      // Add a 3rd participant and toggle message visibility + multi-instance + loopType
      final p3 = modeler.modeling.addChoreographyParticipant(
        act,
        name: 'Auditor',
      );
      expect(bo.get('participantRef'), hasLength(3));
      expect(getChoreographyBandDis(act), hasLength(3));

      modeler.modeling.setChoreographyInitiatingParticipant(act, p3);
      expect(identical(bo.get('initiatingParticipantRef'), p3), isTrue);

      modeler.modeling.setChoreographyParticipantMessageVisible(act, p3, true);
      modeler.modeling.setChoreographyParticipantMultiInstance(act, p3, true);
      modeler.modeling.setChoreographyLoopType(act, 'MultiInstanceParallel');
      expect(bo.get('loopType'), 'MultiInstanceParallel');
      expect(p3.get('participantMultiplicity'), isNotNull);

      final resolved = resolveChoreographyBands(act);
      final auditorBand = [
        ...resolved.topBands,
        ...resolved.bottomBands,
      ].firstWhere((b) => identical(b.participant, p3));
      expect(auditorBand.isInitiating, isTrue);
      expect(auditorBand.isMessageVisible, isTrue);
      expect(auditorBand.isMultiInstance, isTrue);

      // Move keeps all band DI bounds synchronized
      modeler.modeling.moveElements(<DiagramElement>[
        act,
      ], const DiagramPoint(40, 25));
      final movedBands = getChoreographyBandDis(act);
      for (final b in movedBands) {
        final bounds = b.get('bounds')! as ModdleElement;
        expect((bounds.get('x') as num).toDouble(), act.x);
      }

      // Resize keeps band DI widths and bottom band bottom-aligned
      modeler.modeling.resizeShape(act, DiagramRect(act.x, act.y, 200, 180));
      final resizedBands = getChoreographyBandDis(act);
      for (final b in resizedBands) {
        final bounds = b.get('bounds')! as ModdleElement;
        expect((bounds.get('width') as num).toDouble(), 200);
      }
      final bottomBounds = resizedBands.last.get('bounds')! as ModdleElement;
      expect(
        (bottomBounds.get('y') as num).toDouble() +
            (bottomBounds.get('height') as num).toDouble(),
        act.y + act.height,
      );

      // Delete removes all 3 of act's band DIs cleanly while preserving existing diagram elements
      final actBandIds = getChoreographyBandDis(act)
          .map((d) => d.get('id'))
          .whereType<String>()
          .toSet();
      expect(actBandIds, hasLength(3));
      final plane = modeler.canvas.rootElement?.businessObject is ModdleElement
          ? getDi(modeler.canvas.rootElement)
          : null;
      modeler.modeling.removeShape(act);
      expect(modeler.elementRegistry.get(act.id), isNull);
      final remainingPlaneIds =
          (plane?.get('planeElement') as List<Object?>? ?? const [])
              .whereType<ModdleElement>()
              .map((d) => d.get('id'))
              .whereType<String>()
              .toSet();
      expect(remainingPlaneIds.intersection(actBandIds), isEmpty);

      modeler.commandStack.undo();
      expect(modeler.elementRegistry.get(act.id), isNotNull);
      expect(
        getChoreographyBandDis(modeler.elementRegistry.get(act.id)),
        hasLength(3),
      );
    });

    test('SubChoreography collapse/expand and CallChoreography', () {
      final modeler = HeadlessBpmnModeler();
      modeler.createChoreographyDiagram();

      final sub = modeler.modeling.createChoreographyActivity(
        type: 'bpmn:SubChoreography',
        name: 'Sub Chor',
        position: const DiagramPoint(180, 120),
        isExpanded: true,
      );
      expect(sub.collapsed, isFalse);

      modeler.modeling.toggleCollapse(sub);
      expect(sub.collapsed, isTrue);

      modeler.commandStack.undo();
      expect(sub.collapsed, isFalse);

      final callChor = modeler.modeling.createChoreographyActivity(
        type: 'bpmn:CallChoreography',
        name: 'Reusable Chor',
        position: const DiagramPoint(460, 140),
      );
      expect(
        (callChor.businessObject! as ModdleElement).instanceOf(
          'bpmn:CallChoreography',
        ),
        isTrue,
      );
    });

    test('Conversation, SubConversation, CallConversation, ConversationLink rules, and SVG export', () async {
      final modeler = HeadlessBpmnModeler();
      modeler.createConversationDiagram();

      final conv = modeler.modeling.createConversationNode(
        type: 'bpmn:Conversation',
        name: 'Order Sync',
        position: const DiagramPoint(320, 220),
      );
      final subConv = modeler.modeling.createConversationNode(
        type: 'bpmn:SubConversation',
        name: 'Payment SubConv',
        position: const DiagramPoint(320, 320),
      );
      final callConv = modeler.modeling.createConversationNode(
        type: 'bpmn:CallConversation',
        name: 'External CallConv',
        position: const DiagramPoint(460, 220),
      );
      expect(subConv.id, isNotEmpty);
      expect(callConv.id, isNotEmpty);

      // Locate one of the default Participants from createConversationDiagram
      final participants = modeler.elementRegistry
          .getAll()
          .whereType<DiagramShape>()
          .where((el) => isBpmn(el, 'bpmn:Participant'))
          .toList();
      expect(participants, hasLength(greaterThanOrEqualTo(2)));

      // Rules: Participant <-> Conversation connects via ConversationLink
      expect(
        modeler.bpmnRules.canConnect(participants.first, conv)?.type,
        'bpmn:ConversationLink',
      );
      expect(
        modeler.bpmnRules.canConnect(conv, participants.last)?.type,
        'bpmn:ConversationLink',
      );
      // Disallow ConversationNode <-> ConversationNode directly
      expect(modeler.bpmnRules.canConnect(conv, subConv), isNull);

      final link1 = modeler.modeling.connect(participants.first, conv);
      final link2 = modeler.modeling.connect(conv, participants.last);
      expect(isBpmn(link1, 'bpmn:ConversationLink'), isTrue);
      expect(isBpmn(link2, 'bpmn:ConversationLink'), isTrue);

      final exported = await modeler.saveXml();
      expect(exported.xml, contains('conversationLink'));

      final svg = BpmnSvgExporter().export(modeler);
      expect(svg, contains('<polygon points="'));
      expect(svg, contains('stroke-width="5"'));
      expect(svg, contains('stroke-width="3.5"'));
    });

    test('BpmnSvgExporter exports Choreography bands, message envelopes, and SubChoreography + markers', () async {
      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(_omgChoreographyXml);
      final svg = BpmnSvgExporter().export(modeler);

      expect(svg, contains('Buyer'));
      expect(svg, contains('Seller'));
      expect(svg, contains('#e5e7eb'));
      expect(svg, contains('stroke-dasharray="3, 3"'));
      expect(svg, contains('rx="10" ry="10"'));
    });
  });
}
