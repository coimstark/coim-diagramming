import 'package:coim_mindmap_collab/coim_mindmap_collab.dart';
import 'package:coim_mindmap_modeler/coim_mindmap_modeler.dart';

void main() {
  final m = HeadlessMindMapModeler()..createBlankMindMap();
  final a = MindMapCollabAdapter(modeler: m, documentId: 'mm_1', clientId: 'c1', userId: 'alice');
  print(a.exportSnapshot().length);
  a.dispose();
  m.dispose();
}
