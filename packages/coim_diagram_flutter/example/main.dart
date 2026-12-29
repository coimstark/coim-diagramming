import 'package:coim_diagram_flutter/bpmn_viewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Shows a BPMN process and highlights its running and finished steps.
///
/// The files next to this one show an editor and a viewer for every domain.
void main() => runApp(const MaterialApp(home: ProcessPage(xml: _orderXml)));

class ProcessPage extends StatefulWidget {
  const ProcessPage({super.key, required this.xml});

  final String xml;

  @override
  State<ProcessPage> createState() => _ProcessPageState();
}

class _ProcessPageState extends State<ProcessPage> {
  final _controller = CoimBpmnViewerController();

  @override
  void initState() {
    super.initState();
    _controller
      ..importXmlSync(widget.xml)
      ..applyExecutionState(const {
        'Received': BpmnElementStatus.completed,
        'Review': BpmnElementStatus.active,
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Order process')),
    body: CoimBpmnViewer.controller(
      controller: _controller,
      onElementTap: (element) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(element.id))),
    ),
  );
}

const _orderXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Definitions" targetNamespace="https://diagrams.coim.uk/examples">
  <bpmn:process id="Order" isExecutable="true">
    <bpmn:startEvent id="Received" name="Order received"><bpmn:outgoing>ToReview</bpmn:outgoing></bpmn:startEvent>
    <bpmn:userTask id="Review" name="Review order"><bpmn:incoming>ToReview</bpmn:incoming><bpmn:outgoing>ToDone</bpmn:outgoing></bpmn:userTask>
    <bpmn:endEvent id="Done" name="Done"><bpmn:incoming>ToDone</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="ToReview" sourceRef="Received" targetRef="Review" />
    <bpmn:sequenceFlow id="ToDone" sourceRef="Review" targetRef="Done" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diagram">
    <bpmndi:BPMNPlane id="Plane" bpmnElement="Order">
      <bpmndi:BPMNShape id="Received_di" bpmnElement="Received"><dc:Bounds x="100" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Review_di" bpmnElement="Review"><dc:Bounds x="200" y="78" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Done_di" bpmnElement="Done"><dc:Bounds x="360" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="ToReview_di" bpmnElement="ToReview"><di:waypoint x="136" y="118" /><di:waypoint x="200" y="118" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="ToDone_di" bpmnElement="ToDone"><di:waypoint x="300" y="118" /><di:waypoint x="360" y="118" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
