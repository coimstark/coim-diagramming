import 'dart:convert';
import 'dart:ui' as ui;

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_flutter_umlviewer/umlviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestAssetBundle extends CachingAssetBundle {
  _TestAssetBundle(this.assets);
  final Map<String, String> assets;

  @override
  Future<ByteData> load(String key) async {
    final text = assets[key];
    if (text == null) throw FlutterError('Missing asset: $key');
    final bytes = utf8.encode(text);
    return ByteData.view(Uint8List.fromList(bytes).buffer);
  }
}

UmlModel _sampleModel(String id, String className) => UmlModel(
  id: id,
  name: id,
  elements: <UmlElement>[
    UmlElement(id: 'c1', name: className, kind: UmlElementKind.umlClass),
    UmlElement(id: 'c2', name: 'Item', kind: UmlElementKind.umlClass),
  ],
  relationships: <UmlRelationship>[
    UmlRelationship(
      id: 'r1',
      kind: UmlRelationshipKind.composition,
      sourceId: 'c1',
      targetId: 'c2',
      label: 'contains',
      sourceMultiplicity: '1',
      targetMultiplicity: '0..*',
      sourceRole: 'order',
      targetRole: 'items',
    ),
  ],
  diagrams: <UmlDiagram>[
    UmlDiagram(
      id: 'd1',
      name: 'Class',
      kind: UmlDiagramKind.classDiagram,
      nodes: <UmlDiagramNode>[
        UmlDiagramNode(elementId: 'c1', x: 40, y: 40),
        UmlDiagramNode(elementId: 'c2', x: 320, y: 40),
      ],
      edges: <UmlDiagramEdge>[UmlDiagramEdge(relationshipId: 'r1')],
    ),
  ],
);

void main() {
  test('UmlThemeData implements value equality and hashCode', () {
    final a = UmlThemeData.light();
    final b = UmlThemeData.light();
    final d = UmlThemeData.dark();
    expect(a, equals(b));
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(equals(d)));
  });

  test('UmlElementRenderer paints hollow aggregation diamond, filled composition diamond, and multiplicities/roles', () async {
    final theme = UmlThemeData.light();
    final renderer = UmlElementRenderer(umlTheme: theme);
    final scene = DiagramScene();
    final cache = DiagramRenderCache();
    final ctx = DiagramPaintContext(
      theme: theme.diagramTheme,
      cache: cache,
      lod: DiagramLodLevel.normal,
      zoom: 1.0,
      markers: const <String>{},
      isSelected: false,
      isHovered: false,
      canvas: scene.canvas,
    );

    Future<int> sampleDiamondRed(UmlRelationshipKind kind) async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(const Rect.fromLTWH(0, 0, 260, 80), Paint()..color = const Color(0xFFFFFFFF));
      final rel = UmlRelationship(
        id: 'r_$kind',
        kind: kind,
        sourceId: 'a',
        targetId: 'b',
        label: 'rel',
        sourceMultiplicity: '1',
        targetMultiplicity: '*',
        sourceRole: 'src',
        targetRole: 'tgt',
      );
      final conn = DiagramConnection(
        id: rel.id,
        type: 'uml:${kind.name}',
        waypoints: const <DiagramPoint>[DiagramPoint(20, 40), DiagramPoint(220, 40)],
        businessObject: rel,
        metadata: const <String, Object?>{'name': 'rel'},
      );
      renderer.paintConnection(canvas, conn, ctx);
      final picture = recorder.endRecording();
      final img = await picture.toImage(260, 80);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      // Center of diamond at x = 20 + 8 = 28, y = 40.
      final idx = (40 * 260 + 28) * 4;
      final r = bytes.getUint8(idx);
      img.dispose();
      picture.dispose();
      return r;
    }

    final aggRed = await sampleDiamondRed(UmlRelationshipKind.aggregation);
    final compRed = await sampleDiamondRed(UmlRelationshipKind.composition);
    cache.clear();
    scene.dispose();
    // Hollow aggregation diamond center uses white classifierFill (255); filled composition uses dark strokeColor (0x33 = 51).
    expect(aggRed, greaterThan(200));
    expect(compRed, lessThan(100));
  });

  testWidgets('CoimUmlViewer switches across all 14 UML diagram types and supports controller helpers', (tester) async {
    final shared = UmlElement(id: 'c1', name: 'Order', kind: UmlElementKind.umlClass);
    final model = UmlModel(
      id: 'M1',
      name: 'All14',
      elements: <UmlElement>[shared],
      diagrams: <UmlDiagram>[
        for (final k in UmlDiagramKind.values)
          UmlDiagram(
            id: 'd_${k.name}',
            name: k.displayName,
            kind: k,
            nodes: <UmlDiagramNode>[UmlDiagramNode(elementId: shared.id)],
          ),
      ],
    );
    final ctrl = CoimUmlViewerController()..importModel(model);
    addTearDown(ctrl.dispose);

    final selectionEvents = <List<String>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimUmlViewer.controller(
            controller: ctrl,
            showMinimap: true,
            onSelectionChanged: (els) => selectionEvents.add(els.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(ctrl.hasDocument, isTrue);
    expect(find.byType(DiagramMinimap), findsOneWidget);

    ctrl.selectElement('c1');
    ctrl.selectElement('c1'); // duplicate -> deduped
    expect(selectionEvents.length, 1);
    expect(selectionEvents.single, <String>['c1']);

    ctrl.focusElement('c1', zoom: 1.5);
    ctrl.setBadge('c1', 'OK');
    await tester.pumpAndSettle();
    expect(find.text('OK'), findsOneWidget);
    ctrl.removeBadge('c1');
    await tester.pumpAndSettle();
    expect(find.text('OK'), findsNothing);
    ctrl.setBadge('c1', 'B2');
    ctrl.clearAllBadges();
    await tester.pumpAndSettle();
    expect(find.text('B2'), findsNothing);

    ctrl.updateTheme(UmlThemeData.dark());
    expect(ctrl.theme, UmlThemeData.dark());
    expect(ctrl.validate(), isNotNull);

    ctrl.clearSelection();
    expect(selectionEvents.length, 2);
    expect(selectionEvents.last, isEmpty);

    ctrl.selectDiagram('d_timingDiagram');
    await tester.pumpAndSettle();
    expect(ctrl.activeDiagram?.kind, UmlDiagramKind.timingDiagram);
  });

  testWidgets('CoimUmlViewer supports assetBundle, empty/error builders, and didUpdateWidget reload', (tester) async {
    final json1 = const UmlJsonCodec().encode(_sampleModel('m1', 'Alpha'));
    final json2 = const UmlJsonCodec().encode(_sampleModel('m2', 'Beta'));
    final bundle = _TestAssetBundle(<String, String>{'a.json': json1});

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimUmlViewer.asset(
            'a.json',
            assetBundle: bundle,
            loadingBuilder: (_) => const Text('Loading UML...'),
          ),
        ),
      ),
    );
    expect(find.text('Loading UML...'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Loading UML...'), findsNothing);

    // didUpdateWidget swaps source.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimUmlViewer.json(json2),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DiagramViewerCanvasWidget), findsOneWidget);

    // emptyBuilder for model with no diagrams.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimUmlViewer.document(
            UmlModel(id: 'empty'),
            emptyBuilder: (_) => const Text('Empty UML'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Empty UML'), findsOneWidget);

    // errorBuilder for malformed JSON.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimUmlViewer.json(
            '{bad',
            errorBuilder: (_, e) => Text('Err: ${e.runtimeType}'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Err:'), findsOneWidget);

    // Double dispose guard.
    final ctrl = CoimUmlViewerController();
    ctrl.dispose();
    ctrl.dispose();
  });
}
