# Extensibility Guide

`coim_flutter_bpmn` exposes strongly typed public customization contracts through `CoimBpmnController` and `HeadlessBpmnModeler` without requiring any external state management library or importing internal `src/` files. Every snippet below uses verified public APIs tested in [`public_api_integration_examples_test.dart`](../packages/coim_flutter_bpmn/test/public_api_integration_examples_test.dart).

## 1. Custom Element Renderer (`DiagramElementRenderer`)

```dart
class HighlightServiceTaskRenderer extends DiagramElementRenderer {
  @override
  int get priority => 1500; // Higher than BpmnElementRenderer (1000)

  @override
  bool canRender(DiagramElement element) => isBpmn(element, 'bpmn:ServiceTask');

  @override
  void paintShape(Canvas canvas, DiagramShape shape, DiagramPaintContext ctx) {
    BpmnElementRenderer(bpmnTheme: BpmnThemeData.light())
        .paintShape(canvas, shape, ctx);
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    canvas.drawCircle(
      Offset(rect.right - 8, rect.top + 8),
      4,
      Paint()..color = const Color(0xFF16A34A),
    );
  }
}

final controller = CoimBpmnController(
  customRenderers: [HighlightServiceTaskRenderer()],
);
```

## 2. Dynamic Custom Metamodel Package (`registerModdlePackage`)

```dart
controller.registerModdlePackage(
  const ModdlePackageDescriptor(
    name: 'AcmeExtension',
    prefix: 'acme',
    uri: 'https://acme.example/schema/1.0',
    types: [
      ModdleTypeDescriptor(
        name: 'TaskMeta',
        extendsTypes: ['bpmn:Task'],
        properties: [
          ModdlePropertyDescriptor(name: 'costCenter', type: 'String', isAttr: true),
        ],
      ),
    ],
  ),
);
```

`CustomExtensionPropertiesProvider` automatically inspects registered custom package traits and renders editable fields inside `BpmnPropertiesPanel`.

## 3. Custom Modeling Rule (`RuleProvider`) & Command Handler (`CommandHandler`)

```dart
class CustomRuleProvider extends RuleProvider {
  CustomRuleProvider(super.eventBus);

  @override
  void init() {
    addRule('custom.guard', (ctx) => ctx['allow'] != false, priority: 1500);
  }
}

class RenameCommandHandler extends CommandHandler {
  @override
  List<DiagramElement> execute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    context['prevName'] = getBusinessObject(shape)?.get('name');
    getBusinessObject(shape)?.set('name', context['nextName']);
    return [shape];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    getBusinessObject(shape)?.set('name', context['prevName']);
    return [shape];
  }
}

CustomRuleProvider(controller.modeler.eventBus);
controller.modeler.commandStack.register('custom.rename', RenameCommandHandler());
```

## 4. Custom Palette & Context Pad Providers

```dart
class MyPaletteProvider extends BpmnPaletteProvider {
  const MyPaletteProvider();

  @override
  List<BpmnPaletteEntry> getEntries(BpmnModelerController controller) => [
    BpmnPaletteEntry(
      id: 'custom.webhook-task',
      group: 'Integrations',
      label: 'Webhook Task',
      iconType: 'bpmn:SendTask',
      keywords: const ['http', 'webhook'],
      onSelect: (ctrl) => ctrl.createTask(
        name: 'Call Webhook',
        type: 'bpmn:SendTask',
        position: const Offset(320, 160),
      ),
    ),
  ];
}

class MyContextPadProvider extends BpmnContextPadProvider {
  const MyContextPadProvider();

  @override
  List<BpmnContextPadEntry> getEntries(
    BpmnModelerController controller,
    List<DiagramElement> elements,
  ) {
    if (elements.length != 1 || !isBpmn(elements.first, 'bpmn:Task')) {
      return const [];
    }
    return [
      BpmnContextPadEntry(
        id: 'custom.tag',
        group: 'custom',
        label: 'Tag Task',
        iconData: Icons.label_outline,
        onTap: (ctrl, els) => ctrl.updateProperties(
          els.first,
          const {'custom:tagged': 'true'},
        ),
      ),
    ];
  }
}
```

## 5. Custom Properties Provider & Lint Rule

```dart
class SlaPropertiesProvider extends BpmnPropertiesProvider {
  const SlaPropertiesProvider();

  @override
  List<BpmnPropertyGroup> getGroups(
    BpmnModelerController controller,
    DiagramElement element,
  ) {
    if (!isBpmn(element, 'bpmn:Task')) return const [];
    final bo = getBusinessObject(element)!;
    return [
      BpmnPropertyGroup(
        id: 'sla',
        label: 'SLA Policy',
        fields: [
          BpmnPropertyField(
            id: 'custom:slaMinutes',
            label: 'SLA Target (min)',
            kind: BpmnPropertyFieldKind.number,
            value: bo.get('custom:slaMinutes') ?? '15',
            onChanged: (next) =>
                controller.updateProperties(element, {'custom:slaMinutes': '$next'}),
          ),
        ],
      ),
    ];
  }
}

class ServiceTaskTopicRule extends BpmnLintRule {
  const ServiceTaskTopicRule();

  @override
  String get id => 'org/service-topic-required';
  @override
  BpmnLintCategory get category => BpmnLintCategory.engine;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(ModdleElement node, BpmnLintReporter reporter, BpmnLintContext ctx) {
    if (node.instanceOf('bpmn:ServiceTask') && node.get('camunda:topic') == null) {
      reporter.report(
        node.get('id') as String?,
        'ServiceTask must declare a camunda:topic.',
        property: 'camunda:topic',
      );
    }
  }
}
```

## 6. Overlays, Themes, Status Monitoring & Event Listeners

```dart
controller.overlays.add(
  DiagramOverlayEntry(
    id: 'sla_badge_Task_1',
    elementId: 'Task_1',
    alignment: Alignment.topLeft,
    offset: const Offset(0, -14),
    builder: (context, id) => const Chip(label: Text('SLA 15m')),
  ),
);

controller.markElement('Task_1', status: BpmnElementStatus.active);
controller.updateTheme(BpmnThemeData.dark());
controller.modeler.eventBus.on('commandStack.changed', (evt) {
  debugPrint('Command executed: ${evt['command']}');
  return null;
});
```
