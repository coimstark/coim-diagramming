import 'package:coim_mindmap_modeler/coim_mindmap_modeler.dart';

void main() {
  final m = HeadlessMindMapModeler()..createBlankMindMap(rootTitle: 'Ideas');
  m.mindMapModeling.addChildTopic('root', title: 'Branch A');
  print(m.exportMarkdown());
  m.dispose();
}
