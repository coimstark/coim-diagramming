import 'package:coim_diagram_core/mindmap_collab.dart';
import 'package:coim_diagram_core/mindmap_editing.dart';

void main() {
  final m = HeadlessMindMapModeler()..createBlankMindMap();
  final a = MindMapCollabAdapter(modeler: m, documentId: 'mm_1', clientId: 'c1', userId: 'alice');
  print(a.exportSnapshot().length);
  a.dispose();
  m.dispose();
}
