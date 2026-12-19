import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_mindmap_core/coim_mindmap_core.dart';

import 'mindmap_rules.dart';

final class MindMapModeling {
  MindMapModeling({
    required this.commandStack,
    required this.diagram,
    required this.rules,
    required this.getDoc,
    required this.setDoc,
  }) {
    commandStack.register('mindmap.model.mutate', _MmMutateHandler(setDoc: setDoc, rebuild: rebuildScene));
  }

  final CommandStack commandStack;
  final Diagram diagram;
  final MindMapRules rules;
  final MindMapDocument? Function() getDoc;
  final void Function(MindMapDocument) setDoc;
  int _seq = 0;

  String _nextId(String p) {
    final used = getDoc()?.allIds ?? const <String>{};
    while (true) {
      final c = '${p}_${++_seq}';
      if (!used.contains(c)) return c;
    }
  }

  void rebuildScene() {
    final d = getDoc();
    if (d != null) const MindMapSceneBuilder().build(d, diagram);
  }

  void mutate(String action, void Function(MindMapDocument draft) apply, {String? elementId}) {
    final before = getDoc();
    if (before == null) throw StateError('No mind map loaded.');
    final after = before.copy();
    apply(after);
    commandStack.execute('mindmap.model.mutate', <String, Object?>{
      'action': action,
      'elementId': ?elementId,
      '__before': before,
      '__after': after,
    });
  }

  MindMapTopic? addChildTopic(String parentId, {String? id, String title = 'New Topic'}) {
    final t = MindMapTopic(id: id ?? _nextId('topic'), title: title);
    var added = false;
    mutate('addChildTopic', (d) {
      final p = d.root.findById(parentId);
      if (p == null) return;
      p.collapsed = false;
      p.children.add(t.copy());
      added = true;
    }, elementId: t.id);
    return added ? t : null;
  }

  MindMapTopic? addSiblingTopic(String topicId, {String? id, String title = 'New Topic'}) {
    final doc = getDoc();
    if (doc == null || topicId == doc.root.id) return addChildTopic(doc?.root.id ?? 'root', id: id, title: title);
    final t = MindMapTopic(id: id ?? _nextId('topic'), title: title);
    mutate('addSiblingTopic', (d) {
      final p = d.root.findParentOf(topicId);
      if (p == null) return;
      final idx = p.children.indexWhere((c) => c.id == topicId);
      p.children.insert(idx + 1, t.copy());
    }, elementId: t.id);
    return t;
  }

  void updateTopic(String id, {String? title, String? notes, int? priority, int? progress, String? colorHex}) {
    mutate('updateTopic', (d) {
      final t = d.root.findById(id);
      if (t == null) return;
      if (title != null) t.title = title;
      if (notes != null) t.notes = notes;
      if (priority != null) t.priority = priority;
      if (progress != null) t.progress = progress;
      if (colorHex != null) t.colorHex = colorHex;
    }, elementId: id);
  }

  void toggleCollapse(String id) {
    mutate('toggleCollapse', (d) {
      final t = d.root.findById(id);
      if (t != null) t.collapsed = !t.collapsed;
    }, elementId: id);
  }

  bool reparentSubtree(String topicId, String newParentId) {
    if (!rules.canReparent(topicId, newParentId)) return false;
    mutate('reparentSubtree', (d) {
      final oldParent = d.root.findParentOf(topicId);
      final newParent = d.root.findById(newParentId);
      final node = d.root.findById(topicId);
      if (oldParent == null || newParent == null || node == null) return;
      oldParent.children.removeWhere((c) => c.id == topicId);
      newParent.collapsed = false;
      newParent.children.add(node);
    }, elementId: topicId);
    return true;
  }

  void deleteTopic(String id) {
    if (!rules.canDelete(id)) return;
    mutate('deleteTopic', (d) {
      final p = d.root.findParentOf(id);
      p?.children.removeWhere((c) => c.id == id);
      final live = <String>{};
      d.root.collectIds(live);
      d.relationships.removeWhere((r) => !live.contains(r.sourceId) || !live.contains(r.targetId));
    }, elementId: id);
  }

  void setLayoutMode(MindMapLayoutMode mode) {
    mutate('setLayoutMode', (d) => d.layoutMode = mode);
  }

  MindMapRelationship addRelationship(String sourceId, String targetId, {String label = ''}) {
    final rel = MindMapRelationship(id: _nextId('rel'), sourceId: sourceId, targetId: targetId, label: label);
    mutate('addRelationship', (d) => d.relationships.add(rel.copy()), elementId: rel.id);
    return rel;
  }
}

final class _MmMutateHandler implements CommandHandler {
  _MmMutateHandler({required this.setDoc, required this.rebuild});
  final void Function(MindMapDocument) setDoc;
  final void Function() rebuild;
  @override
  void preExecute(CommandContext context) {}
  @override
  List<DiagramElement> execute(CommandContext context) {
    setDoc(context['__after']! as MindMapDocument);
    rebuild();
    return const [];
  }
  @override
  void postExecute(CommandContext context) {}
  @override
  List<DiagramElement> revert(CommandContext context) {
    setDoc(context['__before']! as MindMapDocument);
    rebuild();
    return const [];
  }
  @override
  bool? canExecute(CommandContext context) => true;
}
