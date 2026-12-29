import 'package:coim_diagram_flutter/bpmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const String _bpmnXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Defs_Pub" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Proc_Pub" isExecutable="true">
    <bpmn:startEvent id="Start_1" name="Start"><bpmn:outgoing>Flow_1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:serviceTask id="Task_1" name="Approve"><bpmn:incoming>Flow_1</bpmn:incoming><bpmn:outgoing>Flow_2</bpmn:outgoing></bpmn:serviceTask>
    <bpmn:endEvent id="End_1" name="End"><bpmn:incoming>Flow_2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="Flow_1" sourceRef="Start_1" targetRef="Task_1" />
    <bpmn:sequenceFlow id="Flow_2" sourceRef="Task_1" targetRef="End_1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Proc_Pub">
      <bpmndi:BPMNShape id="Start_1_di" bpmnElement="Start_1"><dc:Bounds x="100" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_1_di" bpmnElement="Task_1"><dc:Bounds x="200" y="78" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_1_di" bpmnElement="End_1"><dc:Bounds x="360" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="Flow_1_di" bpmnElement="Flow_1"><di:waypoint x="136" y="118" /><di:waypoint x="200" y="118" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Flow_2_di" bpmnElement="Flow_2"><di:waypoint x="300" y="118" /><di:waypoint x="360" y="118" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

class _TestRenderer extends DiagramElementRenderer {
  int paintedShapes = 0;

  @override
  int get priority => 1500;

  @override
  bool canRender(DiagramElement element) => isBpmn(element, 'bpmn:ServiceTask');

  @override
  void paintShape(Canvas canvas, DiagramShape shape, DiagramPaintContext ctx) {
    paintedShapes++;
    BpmnElementRenderer(bpmnTheme: BpmnThemeData.light())
        .paintShape(canvas, shape, ctx);
  }
}

class _TestCommandHandler extends CommandHandler {
  @override
  List<DiagramElement> execute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    context['prevName'] = getBusinessObject(shape)?.get('name');
    getBusinessObject(shape)?.set('name', context['nextName']);
    return <DiagramElement>[shape];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    getBusinessObject(shape)?.set('name', context['prevName']);
    return <DiagramElement>[shape];
  }
}

class _TestLintRule extends BpmnLintRule {
  const _TestLintRule();

  @override
  String get id => 'custom/sla-hint';

  @override
  BpmnLintCategory get category => BpmnLintCategory.organizational;

  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext context,
  ) {
    if (node.instanceOf('bpmn:ServiceTask') &&
        node.get('custom:slaHours') == null) {
      reporter.report(node.get('id') as String?, 'Missing custom:slaHours');
    }
  }
}

class _TestRuleProvider extends RuleProvider {
  _TestRuleProvider(super.eventBus);

  @override
  void init() {
    addRule('custom.guard', (ctx) => ctx['allow'] != false, priority: 1500);
  }
}

class _TestContextPadProvider extends BpmnContextPadProvider {
  const _TestContextPadProvider();

  @override
  List<BpmnContextPadEntry> getEntries(
    CoimBpmnController controller,
    List<DiagramElement> elements,
  ) {
    if (elements.length != 1 || !isBpmn(elements.first, 'bpmn:Task')) {
      return const <BpmnContextPadEntry>[];
    }
    return <BpmnContextPadEntry>[
      BpmnContextPadEntry(
        id: 'custom.tag',
        group: 'custom',
        label: 'Tag Task',
        iconData: Icons.label_outline,
        onTap: (ctrl, els) => ctrl.updateProperties(
          els.first,
          const <String, Object?>{'custom:tagged': 'true'},
        ),
      ),
    ];
  }
}

void main() {
  testWidgets(
    'Public API integration: Use Case 3 (generic diagram_flutter) & Use Cases 4-8 (bpmn_flutter)',
    (tester) async {
      // Use Case 3: Generic BPMN-free diagram_flutter canvas
      final diagram = Diagram();
      final root = DiagramRoot(id: 'root');
      diagram.canvas.setRootElement(root);
      diagram.modeling.createShape(
        DiagramShape(id: 'G1', type: 'box', width: 90, height: 50),
        const DiagramPoint(160, 140),
        root,
      );
      final vp = DiagramViewportController(canvas: diagram.canvas);
      final sc = DiagramSceneController(diagram);
      final ic = DiagramInteractionController(
        diagram: diagram,
        scene: sc,
        viewport: vp,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DiagramCanvasWidget(
              diagram: diagram,
              viewportController: vp,
              sceneController: sc,
              interactionController: ic,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DiagramCanvasWidget), findsOneWidget);
      ic.dispose();
      sc.dispose();
      vp.dispose();
      diagram.dispose();

      // Use Cases 4-8: Extensions, programmatic modeling, monitoring, viewer & modeler
      final customRenderer = _TestRenderer();
      final ctrl = CoimBpmnController(
        customRenderers: <DiagramElementRenderer>[customRenderer],
        customLintRules: const <BpmnLintRule>[_TestLintRule()],
        contextPadProviders: const <BpmnContextPadProvider>[
          DefaultBpmnContextPadProvider(),
          _TestContextPadProvider(),
        ],
      );
      ctrl.registerModdlePackage(
        const ModdlePackageDescriptor(
          name: 'SlaExt',
          prefix: 'custom',
          uri: 'https://example.com/sla',
          types: <ModdleTypeDescriptor>[
            ModdleTypeDescriptor(
              name: 'SlaTask',
              extendsTypes: <String>['bpmn:Task'],
              properties: <ModdlePropertyDescriptor>[
                ModdlePropertyDescriptor(
                  name: 'slaHours',
                  type: 'String',
                  isAttr: true,
                ),
              ],
            ),
          ],
        ),
      );
      ctrl.modeler.commandStack.register(
        'custom.rename',
        _TestCommandHandler(),
      );
      _TestRuleProvider(ctrl.modeler.eventBus);

      await ctrl.importXml(_bpmnXml);
      expect(
        ctrl.modeler.rules.allowed('custom.guard', const <String, Object?>{
          'allow': false,
        }),
        isFalse,
      );

      final task = ctrl.modeler.elementRegistry.get('Task_1')! as DiagramShape;
      ctrl.modeler.commandStack.execute('custom.rename', <String, Object?>{
        'shape': task,
        'nextName': 'Fast Approve',
      });
      expect(getLabel(task), 'Fast Approve');
      ctrl.undo();
      expect(getLabel(task), 'Approve');

      // Monitoring visualization & lint rule
      ctrl.markElement('Task_1', status: BpmnElementStatus.active);
      final diff = ctrl.showDiff(_bpmnXml);
      expect(diff.added, isEmpty);
      expect(
        ctrl.lint().issues.any((i) => i.ruleId == 'custom/sla-hint'),
        isTrue,
      );

      ctrl.overlays.add(
        DiagramOverlayEntry(
          id: 'mon_badge',
          elementId: 'Task_1',
          builder: (_, _) => const Text('ACTIVE'),
        ),
      );

      // Mount CoimBpmnViewer (Use Cases 4 & 8) with lightweight viewer controller
      final viewerCtrl = CoimBpmnViewerController(
        customRenderers: <DiagramElementRenderer>[customRenderer],
      );
      viewerCtrl.overlays.add(
        DiagramOverlayEntry(
          id: 'badge_1',
          elementId: 'Task_1',
          alignment: Alignment.topRight,
          builder: (_, _) => const Text('ACTIVE'),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CoimBpmnViewer.xml(_bpmnXml, controller: viewerCtrl),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(customRenderer.paintedShapes, greaterThan(0));
      expect(find.text('ACTIVE'), findsOneWidget);
      viewerCtrl.dispose();

      // Mount BpmnModeler + verify custom ContextPad entry
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: CoimBpmnEditor(controller: ctrl)),
        ),
      );
      ctrl.modeler.selection.select(task);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Tag Task'), findsOneWidget);
      await tester.tap(find.byTooltip('Tag Task'));
      await tester.pumpAndSettle();
      expect(getBusinessObject(task)?.get('custom:tagged'), 'true');

      ctrl.dispose();
    },
  );
}
