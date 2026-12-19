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
    if (!added) return null;
    return getDoc()?.root.findById(t.id) ?? t;
  }

  MindMapTopic? addSiblingTopic(String topicId, {String? id, String title = 'New Topic'}) {
    final doc = getDoc();
    if (doc == null) return null;
    if (topicId == doc.root.id) {
      return addChildTopic(doc.root.id, id: id, title: title);
    }
    final t = MindMapTopic(id: id ?? _nextId('topic'), title: title);
    var added = false;
    mutate('addSiblingTopic', (d) {
      final p = d.root.findParentOf(topicId);
      if (p == null) return;
      final idx = p.children.indexWhere((c) => c.id == topicId);
      p.children.insert(idx + 1, t.copy());
      added = true;
    }, elementId: t.id);
    if (!added) return null;
    return getDoc()?.root.findById(t.id) ?? t;
  }

  void updateTopic(
    String id, {
    String? title,
    String? notes,
    int? priority,
    bool clearPriority = false,
    int? progress,
    bool clearProgress = false,
    String? colorHex,
    bool clearColorHex = false,
    List<String>? icons,
    List<String>? tags,
    bool? collapsed,
  }) {
    mutate('updateTopic', (d) {
      final t = d.root.findById(id);
      if (t == null) return;
      if (title != null) t.title = title;
      if (notes != null) t.notes = notes;
      if (clearPriority) {
        t.priority = null;
      } else if (priority != null) {
        t.priority = priority;
      }
      if (clearProgress) {
        t.progress = null;
      } else if (progress != null) {
        t.progress = progress;
      }
      if (clearColorHex) {
        t.colorHex = null;
      } else if (colorHex != null) {
        t.colorHex = colorHex;
      }
      if (icons != null) {
        t.icons
          ..clear()
          ..addAll(icons);
      }
      if (tags != null) {
        t.tags
          ..clear()
          ..addAll(tags);
      }
      if (collapsed != null) t.collapsed = collapsed;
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

  bool reorderTopic(String topicId, int delta) {
    final doc = getDoc();
    if (doc == null || topicId == doc.root.id || delta == 0) return false;
    final parent = doc.root.findParentOf(topicId);
    if (parent == null) return false;
    final idx = parent.children.indexWhere((c) => c.id == topicId);
    if (idx < 0) return false;
    final nextIdx = (idx + delta).clamp(0, parent.children.length - 1);
    if (nextIdx == idx) return false;
    mutate('reorderTopic', (d) {
      final p = d.root.findParentOf(topicId);
      if (p == null) return;
      final i = p.children.indexWhere((c) => c.id == topicId);
      if (i < 0) return;
      final node = p.children.removeAt(i);
      p.children.insert((i + delta).clamp(0, p.children.length), node);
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

  MindMapRelationship addRelationship(
    String sourceId,
    String targetId, {
    String? id,
    String label = '',
  }) {
    final rel = MindMapRelationship(
      id: id ?? _nextId('rel'),
      sourceId: sourceId,
      targetId: targetId,
      label: label,
    );
    mutate('addRelationship', (d) => d.relationships.add(rel.copy()), elementId: rel.id);
    return rel;
  }

  bool updateRelationship(String id, {String? label}) {
    final doc = getDoc();
    if (doc == null || !doc.relationships.any((r) => r.id == id)) return false;
    mutate('updateRelationship', (d) {
      final rel = d.relationships.where((r) => r.id == id).firstOrNull;
      if (rel != null && label != null) rel.label = label;
    }, elementId: id);
    return true;
  }

  bool deleteRelationship(String id) {
    final doc = getDoc();
    if (doc == null || !doc.relationships.any((r) => r.id == id)) return false;
    mutate('deleteRelationship', (d) {
      d.relationships.removeWhere((r) => r.id == id);
    }, elementId: id);
    return true;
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
