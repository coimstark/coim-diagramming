import 'dart:convert';
import 'dart:io';

import 'package:coim_flutter_flowchartviewer/flowchartviewer.dart';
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
  test('FlowchartThemeData implements value equality and hashCode', () {
    expect(FlowchartThemeData.light(), equals(FlowchartThemeData.light()));
    expect(FlowchartThemeData.light().hashCode, FlowchartThemeData.light().hashCode);
    expect(FlowchartThemeData.light(), isNot(equals(FlowchartThemeData.dark())));
    expect(
      FlowchartThemeData.light().copyWith(nodeFill: const Color(0xFFEEEEEE)),
      FlowchartThemeData.light().copyWith(nodeFill: const Color(0xFFEEEEEE)),
    );
  });

  testWidgets('CoimFlowchartViewer renders Mermaid diagram', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CoimFlowchartViewer.mermaid(
            'flowchart TD\n  A(["Start"]) --> B{"OK?"}\n  B -->|Yes| C["Done"]',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CoimFlowchartViewer), findsOneWidget);
  });

  testWidgets('CoimFlowchartViewer supports asset, memory, file, errorBuilder, didUpdateWidget, zoom, minimap, and ID-deduped selection', (tester) async {
    final selectionEvents = <List<String>>[];
    Object? capturedError;
    final bundle = _FakeAssetBundle({
      'assets/a.mmd': 'flowchart LR\n  A(["Start"]) --> B["End"]',
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimFlowchartViewer.asset(
            'assets/a.mmd',
            assetBundle: bundle,
            showZoomControls: true,
            showMinimap: true,
            loadingBuilder: (_) => const Text('Loading fc'),
            onError: (e, _) => capturedError = e,
            onSelectionChanged: (sel) => selectionEvents.add(sel.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(capturedError, isNull);
    expect(find.byTooltip('Zoom in'), findsOneWidget);
    expect(find.byTooltip('Zoom out'), findsOneWidget);

    // Swap to memory source via didUpdateWidget with invalid JSON -> errorBuilder.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimFlowchartViewer.memory(
            Uint8List.fromList(utf8.encode('{bad json')),
            errorBuilder: (_, err, _) => Text('Err: $err'),
            onError: (e, _) => capturedError = e,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(capturedError, isNotNull);
    expect(find.textContaining('Err:'), findsOneWidget);

    // Swap to controller source with emptyBuilder, badges, selection dedupe, and theme update.
    final ctrl = CoimFlowchartViewerController(
      catalog: FlowchartNodeCatalog(const [
        FlowchartCustomNodeDefinition(
          typeKey: 'svc',
          displayName: 'Service',
          defaultFillHex: '#E0F2FE',
          defaultStrokeHex: '#0284C7',
        ),
      ]),
    );
    addTearDown(ctrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimFlowchartViewer.controller(
            controller: ctrl,
            emptyBuilder: (_) => const Text('Empty fc'),
            onSelectionChanged: (sel) => selectionEvents.add(sel.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Empty fc'), findsOneWidget);

    ctrl.importDocument(
      FlowchartDocument(
        id: 'fc_1',
        nodes: <FlowchartNode>[
          FlowchartNode(id: 'n1', label: 'Svc', kind: FlowchartNodeKind.custom, customTypeKey: 'svc'),
          FlowchartNode(id: 'n2', label: 'Out', kind: FlowchartNodeKind.process, fillHex: '#FEE2E2'),
        ],
        edges: <FlowchartEdge>[
          FlowchartEdge(id: 'e1', sourceId: 'n1', targetId: 'n2', label: 'Call', routing: FlowchartRoutingStyle.curved),
        ],
      ),
    );
    ctrl.setBadge('n1', const Text('!'));
    ctrl.selectElement('n1');
    ctrl.selectElement('n1'); // duplicate ID should not re-fire
    await tester.pumpAndSettle();
    expect(find.text('!'), findsOneWidget);
    expect(selectionEvents.length, 1);
    expect(selectionEvents.first, <String>['n1']);

    ctrl.updateTheme(FlowchartThemeData.dark());
    await tester.pumpAndSettle();
    expect(ctrl.theme, FlowchartThemeData.dark());

    ctrl.clearAllBadges();
    await tester.pumpAndSettle();
    expect(find.text('!'), findsNothing);

    // Import from real temp file.
    final dir = Directory.systemTemp.createTempSync('fc_viewer_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File('${dir.path}/sample.mmd');
    f.writeAsStringSync('flowchart TD\n  X["One"] --> Y["Two"]');
    await tester.runAsync(() => ctrl.importFile(f));
    expect(ctrl.document!.nodes.length, 2);
  });
}
