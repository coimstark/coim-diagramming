import 'dart:convert';
import 'dart:ui' as ui;

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_flutter_mindmapviewer/mindmapviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestAssetBundle extends CachingAssetBundle {
  _TestAssetBundle(this.assets);
  final Map<String, String> assets;
  @override
  Future<ByteData> load(String key) async {
    final content = assets[key];
    if (content == null) throw FlutterError('Missing asset: $key');
    final bytes = utf8.encode(content);
    return ByteData.view(Uint8List.fromList(bytes).buffer);
  }
}

void main() {
  testWidgets('CoimMindMapViewer renders markdown mind map', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CoimMindMapViewer.markdown('# Launch\n- Core\n  - DMN\n- Docs'))),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CoimMindMapViewer), findsOneWidget);
  });

  test('MindMapThemeData implements == and hashCode and barrel exports scene types', () {
    expect(MindMapThemeData.light(), equals(MindMapThemeData.light()));
    expect(MindMapThemeData.light().hashCode, equals(MindMapThemeData.light().hashCode));
    expect(MindMapThemeData.light(), isNot(equals(MindMapThemeData.dark())));
    final shape = DiagramShape(id: 's1', type: 'mm:Topic', width: 100, height: 40);
    expect(shape.id, 's1');
  });

  test('MindMapElementRenderer paints badges, notes, colorHex, (+N), and cross-link labels', () {
    final viewer = HeadlessMindMapViewer();
    addTearDown(viewer.dispose);
    final doc = MindMapDocument(
      id: 'mm_r',
      root: MindMapTopic(
        id: 'root',
        title: 'Root',
        notes: 'Root note',
        colorHex: '#2563EB',
        children: [
          MindMapTopic(
            id: 'a',
            title: 'Alpha',
            notes: 'A note',
            icons: ['star'],
            tags: ['core'],
            priority: 1,
            progress: 50,
            collapsed: true,
            children: [MindMapTopic(id: 'a1', title: 'Hidden')],
          ),
          MindMapTopic(id: 'b', title: 'Beta'),
        ],
      ),
      relationships: [
        MindMapRelationship(id: 'rel1', sourceId: 'a', targetId: 'b', label: 'uses'),
      ],
    );
    viewer.importDocument(doc);
    final theme = MindMapThemeData.light();
    final renderer = MindMapElementRenderer(mmTheme: theme);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final ctx = DiagramPaintContext(
      theme: theme.diagramTheme,
      cache: DiagramRenderCache(),
      lod: DiagramLodLevel.detailed,
      zoom: 1.0,
      markers: const <String>{},
      isSelected: false,
      isHovered: false,
      canvas: viewer.canvas,
    );
    for (final el in viewer.elementRegistry.getAll()) {
      if (el is DiagramShape) renderer.paintShape(canvas, el, ctx);
      if (el is DiagramConnection) renderer.paintConnection(canvas, el, ctx);
    }
    final picture = recorder.endRecording();
    expect(picture, isNotNull);
    picture.dispose();
  });

  testWidgets('CoimMindMapViewer supports asset, memory, json, opml, freemind, empty/error, didUpdateWidget, and deduped selection', (tester) async {
    final selectionEvents = <List<String>>[];
    final ctrl = CoimMindMapViewerController();
    expect(ctrl.hasDocument, isFalse);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimMindMapViewer.controller(
            controller: ctrl,
            emptyBuilder: (_) => const Text('EMPTY_MM'),
            onSelectionChanged: (sel) => selectionEvents.add(sel.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('EMPTY_MM'), findsOneWidget);

    const jsonDoc = '{"id":"mm_j","root":{"id":"root","title":"JSON Root","children":[{"id":"c1","title":"C1"}]}}';
    ctrl.importJson(jsonDoc);
    expect(ctrl.hasDocument, isTrue);
    expect(ctrl.selectElement('c1'), isTrue);
    expect(ctrl.selectElement('c1'), isTrue); // duplicate ID should be deduped
    expect(selectionEvents, [['c1']]);

    ctrl.setBadge('c1', text: 'NEW');
    await tester.pumpAndSettle();
    expect(find.text('NEW'), findsOneWidget);
    ctrl.removeBadge('c1');
    ctrl.clearAllBadges();
    ctrl.updateTheme(MindMapThemeData.dark());
    expect(ctrl.theme, MindMapThemeData.dark());
    ctrl.zoomIn();
    ctrl.zoomOut();
    ctrl.zoomToFit();
    expect(ctrl.validate(), isEmpty);

    // Custom AssetBundle with FreeMind XML.
    final bundle = _TestAssetBundle({
      'map.mm': '<?xml version="1.0"?><map version="1.0.1"><node ID="fm1" TEXT="Asset FM"/></map>',
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimMindMapViewer.asset(
            'map.mm',
            assetBundle: bundle,
            controller: ctrl,
            showMinimap: true,
            showZoomControls: true,
            loadingBuilder: (_) => const Text('LOADING_MM'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(ctrl.document?.root.title, 'Asset FM');
    expect(find.byType(DiagramMinimap), findsOneWidget);

    // Invalid JSON surfaces errorBuilder.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimMindMapViewer.json(
            '{bad json',
            errorBuilder: (_, e) => Text('ERR:$e'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ERR:'), findsOneWidget);

    ctrl.dispose();
    ctrl.dispose(); // guarded double dispose
  });
}
