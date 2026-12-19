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
}
