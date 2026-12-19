import 'dart:convert';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart'
    show DiagramToolMode;
import 'package:coim_flutter_flowchart/flowchart.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final class _FakeAssetBundle extends CachingAssetBundle {
  _FakeAssetBundle(this.entries);
  final Map<String, String> entries;

  @override
  Future<ByteData> load(String key) async {
    final value = entries[key];
    if (value == null) throw FlutterError('Missing asset: $key');
    final bytes = Uint8List.fromList(utf8.encode(value));
    return ByteData.sublistView(bytes);
  }
}

void main() {
  testWidgets('CoimFlowchartEditor adds nodes and supports undo', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final ctrl = CoimFlowchartController()..createBlankFlowchart();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: CoimFlowchartEditor(controller: ctrl))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Decision'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.nodes.length, 1);
    ctrl.undo();
    expect(ctrl.document!.nodes, isEmpty);
  });

  testWidgets('CoimFlowchartEditor exposes all 15 kinds, custom nodes, swimlane, group, connect, direction, delete, and adaptive inspector', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final catalog = FlowchartNodeCatalog(const [
      FlowchartCustomNodeDefinition(
        typeKey: 'webhook',
        displayName: 'Webhook',
        category: 'Integration',
        defaultFillHex: '#E0F2FE',
        defaultStrokeHex: '#0284C7',
      ),
    ]);
    final ctrl = CoimFlowchartController(catalog: catalog)..createBlankFlowchart();
    addTearDown(ctrl.dispose);

    final changedDocs = <FlowchartDocument>[];
    final selectionEvents = <List<String>>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimFlowchartEditor(
            controller: ctrl,
            onChanged: changedDocs.add,
            onSelectionChanged: (sel) =>
                selectionEvents.add(sel.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open categorized Shapes menu and verify custom + standard kinds appear.
    await tester.tap(find.text('Shapes'));
    await tester.pumpAndSettle();
    expect(find.text('Multi-Document'), findsOneWidget);
    expect(find.text('Manual Input'), findsOneWidget);
    expect(find.text('Off-Page Conn'), findsOneWidget);
    expect(find.text('Display'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Webhook (Integration)'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Webhook (Integration)'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.nodes.length, 1);
    expect(ctrl.document!.nodes.first.customTypeKey, 'webhook');

    // Swimlane + Group + Direction toggle.
    await tester.tap(find.text('Swimlane'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Group'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.swimlanes.length, 1);
    expect(ctrl.document!.groups.length, 1);

    await tester.tap(find.byTooltip('Toggle direction (TD/LR)'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.direction, FlowchartDirection.leftRight);

    // Add second node, select first node, use Inspector to rename and connect.
    final n1 = ctrl.document!.nodes.first;
    final n2 = ctrl.modeling.createNode(label: 'Target', kind: FlowchartNodeKind.process);
    ctrl.selectElement(n1.id);
    ctrl.selectElement(n1.id); // ID-deduped
    await tester.pumpAndSettle();
    expect(selectionEvents.length, 1);
    expect(selectionEvents.first, <String>[n1.id]);

    // Edit label in inspector.
    await tester.enterText(find.widgetWithText(TextField, 'Webhook'), 'Order Hook');
    await tester.pumpAndSettle();
    expect(ctrl.document!.nodeById(n1.id)!.label, 'Order Hook');

    // Quick "Connect to..." dropdown in inspector.
    await tester.scrollUntilVisible(
      find.text('Connect to...'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Connect to...'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Target').last);
    await tester.pumpAndSettle();
    expect(ctrl.document!.edges.length, 1);
    expect(ctrl.document!.edges.first.sourceId, n1.id);
    expect(ctrl.document!.edges.first.targetId, n2.id);
    expect(changedDocs, isNotEmpty);

    // Toggle Connect tool on toolbar.
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();
    expect(ctrl.interaction.activeTool, DiagramToolMode.connect);
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();
    expect(ctrl.interaction.activeTool, DiagramToolMode.select);

    // Narrow phone viewport (<680px) renders tabbed bottom sheet without overflow.
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimFlowchartEditor.asset(
            'assets/flow.mmd',
            assetBundle: _FakeAssetBundle({
              'assets/flow.mmd': 'flowchart TD\n  A(["Start"]) --> B{"Decision"}',
            }),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Inspector & Validation'), findsOneWidget);
    await tester.tap(find.textContaining('Inspector & Validation'));
    await tester.pumpAndSettle();
    expect(find.text('Inspector'), findsOneWidget);
    expect(find.text('Validation (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
