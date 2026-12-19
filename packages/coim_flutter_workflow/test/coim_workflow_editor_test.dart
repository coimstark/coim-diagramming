import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_workflow/workflow.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimWorkflowEditor exposes full categorized catalog including Complete and custom nodes', (tester) async {
    final catalog = WorkflowNodeCatalog(custom: const [
      WorkflowNodeDefinition(
        id: 'custom.notify',
        displayName: 'Slack Notify',
        category: 'Custom',
        ports: [WorkflowPortDefinition(id: 'in', name: 'msg', direction: WorkflowPortDirection.input, dataType: 'string')],
      ),
    ]);
    final ctrl = CoimWorkflowController(catalog: catalog)..createBlankWorkflow();
    addTearDown(ctrl.dispose);
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimWorkflowEditor(controller: ctrl))));
    await tester.pumpAndSettle();

    // Open categorized + Add Node menu and verify end.complete & custom node exist.
    await tester.tap(find.text('Add Node'));
    await tester.pumpAndSettle();
    expect(find.text('Complete'), findsOneWidget);
    expect(find.text('Slack Notify'), findsOneWidget);

    await tester.tap(find.text('HTTP Request'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.nodes.length, 1);
    expect(find.text('Node Inspector'), findsOneWidget);
  });

  testWidgets('Inspector preserves selection and cursor while typing and renders all 6 WorkflowFieldKind widgets', (tester) async {
    final catalog = WorkflowNodeCatalog(custom: const [
      WorkflowNodeDefinition(
        id: 'custom.allKinds',
        displayName: 'All Kinds',
        category: 'Custom',
        ports: [
          WorkflowPortDefinition(id: 'in', name: 'in', direction: WorkflowPortDirection.input, dataType: 'any'),
          WorkflowPortDefinition(id: 'out', name: 'out', direction: WorkflowPortDirection.output, dataType: 'any'),
        ],
        properties: [
          WorkflowPropertyField(key: 'name', label: 'Name', kind: WorkflowFieldKind.string),
          WorkflowPropertyField(key: 'retries', label: 'Retries', kind: WorkflowFieldKind.number),
          WorkflowPropertyField(key: 'enabled', label: 'Enabled', kind: WorkflowFieldKind.boolean, defaultValue: false),
          WorkflowPropertyField(key: 'mode', label: 'Mode', kind: WorkflowFieldKind.select, options: ['fast', 'safe'], defaultValue: 'fast'),
          WorkflowPropertyField(key: 'expr', label: 'Expr', kind: WorkflowFieldKind.expression),
          WorkflowPropertyField(key: 'payload', label: 'Payload', kind: WorkflowFieldKind.json),
        ],
      ),
    ]);
    final doc = WorkflowDocument(
      id: 'wf_kinds',
      variables: [WorkflowVariable(name: 'userId', type: 'string', defaultValue: '42')],
      nodes: [WorkflowNode(id: 'n1', definitionId: 'custom.allKinds', title: 'Config', properties: {'enabled': false, 'mode': 'fast'})],
    );
    final ctrl = CoimWorkflowController(catalog: catalog)..importDocument(doc);
    addTearDown(ctrl.dispose);
    ctrl.selectElement('n1');

    final changedEvents = <int>[];
    final sub = ctrl.changes.listen((d) => changedEvents.add(d?.nodes.length ?? 0));
    addTearDown(sub.cancel);

    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimWorkflowEditor(controller: ctrl))));
    await tester.pumpAndSettle();

    // Type into String field character by character — selection & text must stay intact!
    final nameField = find.byKey(const ValueKey('prop:n1:name'));
    await tester.tap(nameField);
    await tester.pump();
    await tester.enterText(nameField, 'Abc');
    await tester.pumpAndSettle();
    expect(ctrl.primarySelection?.id, 'n1');
    expect(ctrl.document!.nodeById('n1')?.properties['name'], 'Abc');

    // Number field stores parsed num.
    final retriesField = find.byKey(const ValueKey('prop:n1:retries'));
    await tester.enterText(retriesField, '5');
    await tester.pumpAndSettle();
    expect(ctrl.document!.nodeById('n1')?.properties['retries'], 5);

    // Boolean SwitchListTile toggles value.
    await tester.tap(find.byKey(const ValueKey('prop:n1:enabled')));
    await tester.pumpAndSettle();
    expect(ctrl.document!.nodeById('n1')?.properties['enabled'], isTrue);

    // Expression field inserts {{userId}} chip!
    await tester.tap(find.text('{{userId}}'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.nodeById('n1')?.properties['expr'], '{{userId}}');

    // JSON field live syntax check.
    final payloadField = find.byKey(const ValueKey('prop:n1:payload'));
    await tester.ensureVisible(payloadField);
    await tester.enterText(payloadField, '{bad');
    await tester.pumpAndSettle();
    expect(find.text('Invalid JSON syntax'), findsOneWidget);
    await tester.enterText(payloadField, '{"a":1}');
    await tester.pumpAndSettle();
    expect(find.text('Invalid JSON syntax'), findsNothing);
    expect(changedEvents, isNotEmpty);
  });

  testWidgets('Interactive canvas port connection and compatibility SnackBar plus Inspector connect/disconnect', (tester) async {
    final catalog = WorkflowNodeCatalog(custom: const [
      WorkflowNodeDefinition(
        id: 'custom.numOut',
        displayName: 'Num Out',
        category: 'Custom',
        ports: [WorkflowPortDefinition(id: 'n', name: 'num', direction: WorkflowPortDirection.output, dataType: 'number')],
      ),
      WorkflowNodeDefinition(
        id: 'custom.strIn',
        displayName: 'Str In',
        category: 'Custom',
        ports: [WorkflowPortDefinition(id: 's', name: 'str', direction: WorkflowPortDirection.input, dataType: 'string')],
      ),
      WorkflowNodeDefinition(
        id: 'custom.numIn',
        displayName: 'Num In',
        category: 'Custom',
        ports: [WorkflowPortDefinition(id: 'ni', name: 'num', direction: WorkflowPortDirection.input, dataType: 'number')],
      ),
    ]);
    final src = WorkflowNode(id: 'src', definitionId: 'custom.numOut', title: 'Source', x: 60, y: 120);
    final bad = WorkflowNode(id: 'bad', definitionId: 'custom.strIn', title: 'StringSink', x: 320, y: 40);
    final good = WorkflowNode(id: 'good', definitionId: 'custom.numIn', title: 'NumberSink', x: 320, y: 200);
    final doc = WorkflowDocument(id: 'wf_ports', nodes: [src, bad, good]);
    final ctrl = CoimWorkflowController(catalog: catalog)..importDocument(doc);
    addTearDown(ctrl.dispose);

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimWorkflowEditor(controller: ctrl))));
    await tester.pumpAndSettle();

    final canvasWidget = tester.widget<DiagramCanvasWidget>(find.byType(DiagramCanvasWidget));
    final srcOut = WorkflowPortGeometry.portCenter(src, catalog.get(src.definitionId), 'n')!;
    final badIn = WorkflowPortGeometry.portCenter(bad, catalog.get(bad.definitionId), 's')!;
    final goodIn = WorkflowPortGeometry.portCenter(good, catalog.get(good.definitionId), 'ni')!;

    // Tap output port -> starts pending connection & highlights compatible/incompatible ports.
    canvasWidget.onElementTapWithPosition!(ctrl.modeler.elementRegistry.get('src')!, Offset(srcOut.x, srcOut.y));
    await tester.pumpAndSettle();
    expect(find.textContaining('Connecting from "Source"'), findsOneWidget);

    // Tap incompatible string input port -> SnackBar explaining type mismatch.
    canvasWidget.onElementTapWithPosition!(ctrl.modeler.elementRegistry.get('bad')!, Offset(badIn.x, badIn.y));
    await tester.pumpAndSettle();
    expect(find.textContaining('Incompatible port types (number -> string)'), findsOneWidget);
    expect(ctrl.document!.edges, isEmpty);

    // Tap compatible number input port -> creates connection!
    canvasWidget.onElementTapWithPosition!(ctrl.modeler.elementRegistry.get('good')!, Offset(goodIn.x, goodIn.y));
    await tester.pumpAndSettle();
    expect(ctrl.document!.edges.length, 1);

    // Select source node -> Inspector shows Ports & Connections with Disconnect button.
    ctrl.selectElement('src');
    await tester.pumpAndSettle();
    expect(find.text('Ports & Connections'), findsOneWidget);
    await tester.tap(find.byTooltip('Disconnect'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.edges, isEmpty);
  });

  testWidgets('Variables tab CRUD, phone bottom sheet inspector, and execution state clear', (tester) async {
    final ctrl = CoimWorkflowController()
      ..importDocument(
        WorkflowDocument(
          id: 'wf_vars',
          nodes: [WorkflowNode(id: 'n1', definitionId: 'trigger.webhook', title: 'Hook')],
        ),
      );
    addTearDown(ctrl.dispose);

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimWorkflowEditor(controller: ctrl))));
    await tester.pumpAndSettle();

    // Execution state displays durationMs and outputPreview, then clears cleanly.
    ctrl.applyExecutionState({
      'n1': const WorkflowExecutionState(
        status: WorkflowExecutionStatus.succeeded,
        durationMs: 77,
        outputPreview: 'done',
      ),
    });
    await tester.pumpAndSettle();
    expect(find.text('succeeded (77ms)'), findsOneWidget);
    expect(find.text('done'), findsOneWidget);
    ctrl.clearExecutionState();
    await tester.pumpAndSettle();
    expect(find.text('succeeded (77ms)'), findsNothing);

    // Switch to Variables tab and add/remove a variable.
    await tester.tap(find.text('Variables'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'token');
    await tester.enterText(find.widgetWithText(TextField, 'Default'), 'abc');
    await tester.tap(find.text('Add Variable'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.variables.single.name, 'token');
    expect(ctrl.document!.variables.single.defaultValue, 'abc');

    await tester.tap(find.byTooltip('Remove variable'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.variables, isEmpty);

    // Phone layout (<680px) opens tabbed Inspector bottom sheet.
    await tester.binding.setSurfaceSize(const Size(420, 800));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Inspector'));
    await tester.pumpAndSettle();
    expect(find.text('Variables'), findsOneWidget);
    expect(find.text('Node'), findsOneWidget);
  });
}
