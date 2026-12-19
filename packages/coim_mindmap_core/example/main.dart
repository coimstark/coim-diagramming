import 'package:coim_mindmap_core/coim_mindmap_core.dart';

void main() {
  final doc = MindMapDocument(
    id: 'mm_1',
    root: MindMapTopic(
      id: 'root',
      title: 'Product Launch',
      children: [MindMapTopic(id: 't1', title: 'Marketing'), MindMapTopic(id: 't2', title: 'Engineering')],
    ),
  );
  print(const MindMapMarkdownCodec().encode(doc));
}
