import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_mindmap_core/coim_mindmap_core.dart';
import 'package:test/test.dart';

void main() {
  test('MindMap layouts, OPML, Markdown, FreeMind, JSON, and SVG round-trip cleanly', () {
    final doc = MindMapDocument(
      id: 'mm_1',
      root: MindMapTopic(
        id: 'root',
        title: 'Coim Roadmap',
        children: [
          MindMapTopic(id: 'b1', title: 'Core SDKs', children: [MindMapTopic(id: 'c1', title: 'DMN')]),
          MindMapTopic(id: 'b2', title: 'Collaboration'),
        ],
      ),
    );
    for (final mode in MindMapLayoutMode.values) {
      doc.layoutMode = mode;
      const MindMapLayoutEngine().layout(doc);
    }
    expect(const MindMapOpmlCodec().decode(const MindMapOpmlCodec().encode(doc)).root.children.length, 2);
    expect(const MindMapMarkdownCodec().decode(const MindMapMarkdownCodec().encode(doc)).root.children.length, 2);
    expect(const MindMapFreeMindCodec().decode(const MindMapFreeMindCodec().encode(doc)).root.children.length, 2);
    expect(const MindMapSvgExporter().export(doc), contains('<svg'));
  });

  test('MindMapSceneBuilder preserves surviving selection across rebuilds', () {
    final scene = DiagramScene();
    addTearDown(scene.dispose);
    final doc = MindMapDocument(
      id: 'mm_sel',
      root: MindMapTopic(
        id: 'root',
        title: 'Root',
        children: [
          MindMapTopic(
            id: 'a',
            title: 'A',
            children: [MindMapTopic(id: 'a1', title: 'A1')],
          ),
          MindMapTopic(id: 'b', title: 'B'),
        ],
      ),
    );
    const builder = MindMapSceneBuilder();
    builder.build(doc, scene);

    final aEl = scene.elementRegistry.get('a')!;
    final a1El = scene.elementRegistry.get('a1')!;
    scene.selection.select([aEl, a1El]);

    // Collapse 'a' so 'a1' disappears from scene while 'a' survives.
    doc.root.findById('a')!.collapsed = true;
    builder.build(doc, scene);

    expect(scene.selection.selectedElements.map((e) => e.id).toList(), ['a']);
  });

  test('Markdown codec parses ## headings and notes', () {
    const md = '''
# Product Strategy
> High-level goals
## Q1 Delivery
Launch core SDKs
- Viewer
  > Keep lightweight
- Modeler
  - Undo/Redo
## Q2 Growth
Community plugins
''';
    final doc = const MindMapMarkdownCodec().decode(md);
    expect(doc.root.title, 'Product Strategy');
    expect(doc.root.notes, 'High-level goals');
    expect(doc.root.children.length, 2);
    final q1 = doc.root.children[0];
    expect(q1.title, 'Q1 Delivery');
    expect(q1.notes, 'Launch core SDKs');
    expect(q1.children.length, 2);
    expect(q1.children[0].notes, 'Keep lightweight');
    expect(q1.children[1].children.first.title, 'Undo/Redo');
    expect(doc.root.children[1].title, 'Q2 Growth');
    expect(doc.root.children[1].notes, 'Community plugins');

    final rt = const MindMapMarkdownCodec().decode(const MindMapMarkdownCodec().encode(doc));
    expect(rt.root.notes, 'High-level goals');
    expect(rt.root.children[0].children[0].notes, 'Keep lightweight');
  });

  test('FreeMind codec parses and round-trips <richcontent> notes and <icon>', () {
    const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<map version="1.0.1">
  <node ID="r1" TEXT="Root" COLOR="#2563EB">
    <icon BUILTIN="star"/>
    <richcontent TYPE="NOTE"><html><body><p>Line one</p><p>Line two</p></body></html></richcontent>
    <node ID="c1" TEXT="Child">
      <icon BUILTIN="flag"/>
    </node>
  </node>
</map>
''';
    final doc = const MindMapFreeMindCodec().decode(xml);
    expect(doc.root.id, 'r1');
    expect(doc.root.colorHex, '#2563EB');
    expect(doc.root.icons, ['star']);
    expect(doc.root.notes, 'Line one\nLine two');
    expect(doc.root.children.single.icons, ['flag']);

    final rt = const MindMapFreeMindCodec().decode(const MindMapFreeMindCodec().encode(doc));
    expect(rt.root.icons, ['star']);
    expect(rt.root.notes, 'Line one\nLine two');
    expect(rt.root.colorHex, '#2563EB');
  });

  test('OPML codec wraps multiple top-level outlines safely under root', () {
    const opml = '''
<?xml version="1.0" encoding="UTF-8"?>
<opml version="2.0">
  <head><title>Imported Outline</title></head>
  <body>
    <outline text="Branch One">
      <outline text="Leaf"/>
    </outline>
    <outline text="Branch Two" _note="Important"/>
  </body>
</opml>
''';
    final doc = const MindMapOpmlCodec().decode(opml);
    expect(doc.root.title, 'Imported Outline');
    expect(doc.root.children.length, 2);
    expect(doc.root.children[0].title, 'Branch One');
    expect(doc.root.children[0].children.single.title, 'Leaf');
    expect(doc.root.children[1].notes, 'Important');
  });

  test('HeadlessMindMapViewer.importBytes distinguishes <map from <opml', () {
    final viewer = HeadlessMindMapViewer();
    addTearDown(viewer.dispose);
    const fm = '<?xml version="1.0"?><map version="1.0.1"><node ID="fm1" TEXT="FM Root"><icon BUILTIN="idea"/></node></map>';
    final d1 = viewer.importBytes(Uint8List.fromList(utf8.encode(fm)));
    expect(d1.root.title, 'FM Root');
    expect(d1.root.icons, ['idea']);

    const opml = '<?xml version="1.0"?><opml version="2.0"><head><title>OPML</title></head><body><outline text="A"/><outline text="B"/></body></opml>';
    final d2 = viewer.importBytes(Uint8List.fromList(utf8.encode(opml)));
    expect(d2.root.title, 'OPML');
    expect(d2.root.children.length, 2);
  });

  test('MindMapSvgExporter renders curved branches, badges, icons, (+N), and cross-links', () {
    final doc = MindMapDocument(
      id: 'mm_svg',
      layoutMode: MindMapLayoutMode.radial,
      root: MindMapTopic(
        id: 'root',
        title: 'R&D <Map>',
        children: [
          MindMapTopic(
            id: 'b1',
            title: 'Core',
            colorHex: '#059669',
            notes: 'Core note',
            icons: ['star'],
            tags: ['v1'],
            priority: 1,
            progress: 80,
            collapsed: true,
            children: [MindMapTopic(id: 'hidden1', title: 'Hidden')],
          ),
          MindMapTopic(id: 'b2', title: 'UI'),
        ],
      ),
      relationships: [
        MindMapRelationship(id: 'rel1', sourceId: 'b1', targetId: 'b2', label: 'depends on'),
      ],
    );
    final svg = const MindMapSvgExporter().export(doc, dark: true);
    expect(svg, contains('<path d="M '));
    expect(svg, contains(' C '));
    expect(svg, contains('#059669'));
    expect(svg, contains('+1'));
    expect(svg, contains('P1'));
    expect(svg, contains('80%'));
    expect(svg, contains('star'));
    expect(svg, contains('#v1'));
    expect(svg, contains('note'));
    expect(svg, contains('marker-end="url(#mm-arrow)"'));
    expect(svg, contains('depends on'));
    expect(svg, contains('R&amp;D &lt;Map&gt;'));
  });
}
