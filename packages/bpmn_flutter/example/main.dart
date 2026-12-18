import 'package:bpmn_flutter/bpmn_flutter.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

const String _sampleBpmnXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Defs_Example" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_1" isExecutable="true">
    <bpmn:startEvent id="Start_1" name="Start"><bpmn:outgoing>Flow_1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:serviceTask id="Task_Review" name="Review Order"><bpmn:incoming>Flow_1</bpmn:incoming><bpmn:outgoing>Flow_2</bpmn:outgoing></bpmn:serviceTask>
    <bpmn:endEvent id="End_1" name="Done"><bpmn:incoming>Flow_2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="Flow_1" sourceRef="Start_1" targetRef="Task_Review" />
    <bpmn:sequenceFlow id="Flow_2" sourceRef="Task_Review" targetRef="End_1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Process_1">
      <bpmndi:BPMNShape id="Start_1_di" bpmnElement="Start_1"><dc:Bounds x="100" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_Review_di" bpmnElement="Task_Review"><dc:Bounds x="200" y="78" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_1_di" bpmnElement="End_1"><dc:Bounds x="360" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="Flow_1_di" bpmnElement="Flow_1"><di:waypoint x="136" y="118" /><di:waypoint x="200" y="118" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Flow_2_di" bpmnElement="Flow_2"><di:waypoint x="300" y="118" /><di:waypoint x="360" y="118" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

/// Custom Renderer + Custom Palette + Custom Properties + Custom Lint Rule + Moddle Descriptor (Use Case 7).
class PriorityTaskRenderer extends DiagramElementRenderer {
  @override
  int get priority => 1500;

  @override
  bool canRender(DiagramElement element) => isBpmn(element, 'bpmn:ServiceTask');

  @override
  void paintShape(Canvas canvas, DiagramShape shape, DiagramPaintContext ctx) {
    final base = BpmnElementRenderer(bpmnTheme: BpmnThemeData.light());
    base.paintShape(canvas, shape, ctx);
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    canvas.drawCircle(
      Offset(rect.right - 8, rect.top + 8),
      4,
      Paint()..color = const Color(0xFF16A34A),
    );
  }
}

class CustomReviewPropertiesProvider extends BpmnPropertiesProvider {
  const CustomReviewPropertiesProvider();

  @override
  List<BpmnPropertyGroup> getGroups(
    BpmnModelerController controller,
    DiagramElement element,
  ) {
    if (!isBpmn(element, 'bpmn:Task')) return const <BpmnPropertyGroup>[];
    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'review.sla',
        label: 'SLA Policy',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'custom.slaHours',
            label: 'SLA Hours',
            kind: BpmnPropertyFieldKind.number,
            value: getBusinessObject(element)?.get('custom:slaHours') ?? '24',
            onChanged: (next) => controller.updateProperties(
              element,
              <String, Object?>{'custom:slaHours': '$next'},
            ),
          ),
        ],
      ),
    ];
  }
}

/// Use Cases 4, 5, 6, 7 & 8: Viewing, Modeling, Programmatic Modification, Extensions & Monitoring.
void main() {
  runApp(const MaterialApp(home: BpmnSdkQuickStartDemo()));
}

class BpmnSdkQuickStartDemo extends StatefulWidget {
  const BpmnSdkQuickStartDemo({super.key});

  @override
  State<BpmnSdkQuickStartDemo> createState() => _BpmnSdkQuickStartDemoState();
}

class _BpmnSdkQuickStartDemoState extends State<BpmnSdkQuickStartDemo> {
  late final BpmnModelerController _controller;
  bool _readOnly = false;

  @override
  void initState() {
    super.initState();
    _controller = BpmnModelerController(
      customRenderers: <DiagramElementRenderer>[PriorityTaskRenderer()],
      propertiesProviders: <BpmnPropertiesProvider>[
        const DefaultBpmnPropertiesProvider(),
        const CustomReviewPropertiesProvider(),
        const CustomExtensionPropertiesProvider(),
      ],
    );
    _controller.importXmlSync(_sampleBpmnXml);
    // Programmatic modeling + monitoring status visualization (Use Cases 6 & 8)
    _controller.markElement('Task_Review', status: BpmnElementStatus.active);
    _controller.overlays.add(
      DiagramOverlayEntry(
        id: 'sla_pill',
        elementId: 'Task_Review',
        alignment: Alignment.topLeft,
        offset: const Offset(0, -14),
        builder: (_, _) => const Chip(label: Text('SLA 24h')),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('bpmn_flutter SDK Quick Start'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Toggle Viewer/Modeler',
            icon: Icon(_readOnly ? Icons.edit : Icons.visibility),
            onPressed: () => setState(() => _readOnly = !_readOnly),
          ),
        ],
      ),
      body: _readOnly
          ? BpmnViewer(xml: _sampleBpmnXml, controller: _controller)
          : BpmnModeler(controller: _controller),
    );
  }
}
