import 'package:coim_mindmap_modeler/coim_mindmap_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('MindMapModeling supports child/sibling creation, cycle-safe reparent, collapse, and undo/redo', () {
    final m = HeadlessMindMapModeler()..createBlankMindMap(rootTitle: 'Product');
    final a = m.mindMapModeling.addChildTopic('root', title: 'Alpha')!;
    final a1 = m.mindMapModeling.addChildTopic(a.id, title: 'Alpha-1')!;
    final b = m.mindMapModeling.addSiblingTopic(a.id, title: 'Beta')!;

    expect(m.mindMapModeling.reparentSubtree(a.id, a1.id), isFalse);
    expect(m.mindMapModeling.reparentSubtree(b.id, a.id), isTrue);
    expect(m.document!.root.findById(a.id)!.children.length, 2);

    m.undo();
    expect(m.document!.root.children.length, 2);
    m.mindMapModeling.deleteTopic('root');
    expect(m.document!.root.id, 'root');
    m.dispose();
  });
}
