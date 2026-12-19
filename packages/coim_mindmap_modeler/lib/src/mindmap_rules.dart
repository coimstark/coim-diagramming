import 'package:coim_mindmap_core/coim_mindmap_core.dart';

final class MindMapRules {
  const MindMapRules(this._getDoc);
  final MindMapDocument? Function() _getDoc;

  bool canDelete(String topicId) => _getDoc()?.root.id != topicId;

  bool canReparent(String topicId, String newParentId) {
    final doc = _getDoc();
    if (doc == null || topicId == doc.root.id || topicId == newParentId) return false;
    final topic = doc.root.findById(topicId);
    final newParent = doc.root.findById(newParentId);
    if (topic == null || newParent == null) return false;
    return !topic.isAncestorOf(newParentId);
  }
}
