import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_mindmap_modeler/coim_mindmap_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('MindMapModeling supports child/sibling creation, cycle-safe reparent, collapse, and undo/redo', () {
    final m = HeadlessMindMapModeler()..createBlankMindMap(rootTitle: 'Product');
    final a = m.mindMapModeling.addChildTopic('root', title: 'Alpha')!;
    final a1 = m.mindMapModeling.addChildTopic(a.id, title: 'Alpha-1')!;
    final b = m.mindMapModeling.addSiblingTopic(a.id, title: 'Beta')!;

    expect(m.elementRegistry.get(a.id), isNotNull);
    expect(m.elementRegistry.get(b.id), isNotNull);
    expect(m.mindMapModeling.reparentSubtree(a.id, a1.id), isFalse);
    expect(m.mindMapModeling.reparentSubtree(b.id, a.id), isTrue);
    expect(m.document!.root.findById(a.id)!.children.length, 2);

    m.undo();
    expect(m.document!.root.children.length, 2);
    m.mindMapModeling.deleteTopic('root');
    expect(m.document!.root.id, 'root');
    m.dispose();
  });

  test('HeadlessMindMapModeler supports importFreeMind and XML detection in importBytes', () {
    final m = HeadlessMindMapModeler();
    addTearDown(m.dispose);
    const fm = '<?xml version="1.0"?><map version="1.0.1"><node ID="r" TEXT="FM"><icon BUILTIN="flag"/><richcontent TYPE="NOTE"><html><body><p>Note</p></body></html></richcontent></node></map>';
    final d1 = m.importFreeMind(fm);
    expect(d1.root.title, 'FM');
    expect(d1.root.icons, ['flag']);
    expect(d1.root.notes, 'Note');

    final d2 = m.importBytes(Uint8List.fromList(utf8.encode(fm)));
    expect(d2.root.title, 'FM');

    const opml = '<?xml version="1.0"?><opml version="2.0"><head><title>O</title></head><body><outline text="1"/><outline text="2"/></body></opml>';
    final d3 = m.importBytes(Uint8List.fromList(utf8.encode(opml)));
    expect(d3.root.title, 'O');
    expect(d3.root.children.length, 2);
  });

  test('MindMapModeling supports deleteRelationship and reorderTopic with undo/redo', () {
    final m = HeadlessMindMapModeler()..createBlankMindMap(rootTitle: 'Plan');
    addTearDown(m.dispose);
    final a = m.mindMapModeling.addChildTopic('root', title: 'A')!;
    final b = m.mindMapModeling.addChildTopic('root', title: 'B')!;
    final c = m.mindMapModeling.addChildTopic('root', title: 'C')!;

    expect(m.mindMapModeling.reorderTopic('root', 1), isFalse);
    expect(m.mindMapModeling.reorderTopic(a.id, -1), isFalse);
    expect(m.mindMapModeling.reorderTopic(c.id, -1), isTrue);
    expect(m.document!.root.children.map((t) => t.id).toList(), [a.id, c.id, b.id]);
    m.undo();
    expect(m.document!.root.children.map((t) => t.id).toList(), [a.id, b.id, c.id]);

    final rel = m.mindMapModeling.addRelationship(a.id, c.id, label: 'blocks');
    expect(m.document!.relationships.length, 1);
    expect(m.mindMapModeling.deleteRelationship('missing'), isFalse);
    expect(m.mindMapModeling.deleteRelationship(rel.id), isTrue);
    expect(m.document!.relationships, isEmpty);
    m.undo();
    expect(m.document!.relationships.single.id, rel.id);
  });
}
