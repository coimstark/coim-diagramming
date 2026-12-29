import 'package:coim_diagram_core/mindmap_editing.dart';

void main() {
  final m = HeadlessMindMapModeler()..createBlankMindMap(rootTitle: 'Ideas');
  m.mindMapModeling.addChildTopic('root', title: 'Branch A');
  print(m.exportMarkdown());
  m.dispose();
}
