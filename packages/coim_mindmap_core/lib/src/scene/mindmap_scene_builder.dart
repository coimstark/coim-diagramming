import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../layout/mindmap_layout_engine.dart';
import '../model/mindmap_model.dart';

final class MindMapSceneBuilder {
  const MindMapSceneBuilder();

  void build(MindMapDocument doc, DiagramScene scene) {
    const MindMapLayoutEngine().layout(doc);
    final previousSelectedIds = scene.selection.selectedElements
        .map((e) => e.id)
        .toList(growable: false);
    scene.selection.clear();
    scene.canvas.clear();
    final root = scene.elementFactory.createRoot(
      id: doc.id,
      type: 'mm:Map',
      businessObject: doc,
    );
    scene.canvas.addRootElement(root, activate: true);

    final shapes = <String, DiagramShape>{};
    final isOrgChart = doc.layoutMode == MindMapLayoutMode.orgChart;

    void addTopic(
      MindMapTopic t, {
      required bool isRoot,
      DiagramShape? parentShape,
    }) {
      final s = scene.elementFactory.createShape(
        id: t.id,
        type: isRoot ? 'mm:RootTopic' : 'mm:Topic',
        x: t.layoutX,
        y: t.layoutY,
        width: t.layoutWidth,
        height: t.layoutHeight,
        collapsed: t.collapsed,
        businessObject: t,
        metadata: <String, Object?>{
          'name': t.title,
          'colorIndex': t.branchColorIndex,
          if (t.colorHex != null) 'colorHex': t.colorHex,
          if (t.notes.isNotEmpty) 'notes': t.notes,
          if (t.priority != null) 'priority': t.priority,
          if (t.progress != null) 'progress': t.progress,
          if (t.icons.isNotEmpty) 'icons': List<String>.of(t.icons),
          if (t.tags.isNotEmpty) 'tags': List<String>.of(t.tags),
          if (t.collapsed && t.descendantCount > 0)
            'descendantCount': t.descendantCount,
        },
      );
      scene.canvas.addShape(s, root);
      shapes[t.id] = s;

      if (parentShape != null) {
        final start = isOrgChart
            ? DiagramPoint(
                parentShape.x + parentShape.width / 2,
                parentShape.y + parentShape.height,
              )
            : DiagramPoint(
                s.x >= parentShape.x
                    ? parentShape.x + parentShape.width
                    : parentShape.x,
                parentShape.y + parentShape.height / 2,
              );
        final end = isOrgChart
            ? DiagramPoint(s.x + s.width / 2, s.y)
            : DiagramPoint(
                s.x >= parentShape.x ? s.x : s.x + s.width,
                s.y + s.height / 2,
              );
        final conn = scene.elementFactory.createConnection(
          id: 'branch_${parentShape.id}_${t.id}',
          type: 'mm:Branch',
          source: parentShape,
          target: s,
          waypoints: <DiagramPoint>[start, end],
          metadata: <String, Object?>{
            'colorIndex': t.branchColorIndex,
            if (t.colorHex != null) 'colorHex': t.colorHex,
            'orgChart': isOrgChart,
          },
        );
        scene.canvas.addConnection(conn, root);
      }

      if (!t.collapsed) {
        for (final c in t.children) {
          addTopic(c, isRoot: false, parentShape: s);
        }
      }
    }

    addTopic(doc.root, isRoot: true);

    for (final rel in doc.relationships) {
      final a = shapes[rel.sourceId];
      final b = shapes[rel.targetId];
      if (a == null || b == null) continue;
      final c = scene.elementFactory.createConnection(
        id: rel.id,
        type: 'mm:Relationship',
        source: a,
        target: b,
        waypoints: <DiagramPoint>[a.bounds.exactMid, b.bounds.exactMid],
        businessObject: rel,
        metadata: <String, Object?>{'name': rel.label},
      );
      scene.canvas.addConnection(c, root);
    }

    if (previousSelectedIds.isNotEmpty) {
      final surviving = <DiagramElement>[];
      for (final id in previousSelectedIds) {
        final el = scene.elementRegistry.get(id);
        if (el != null) surviving.add(el);
      }
      if (surviving.isNotEmpty) {
        scene.selection.select(surviving);
      }
    }
  }
}
