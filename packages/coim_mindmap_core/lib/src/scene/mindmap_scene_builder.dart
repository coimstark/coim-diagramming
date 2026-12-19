import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../layout/mindmap_layout_engine.dart';
import '../model/mindmap_model.dart';

final class MindMapSceneBuilder {
  const MindMapSceneBuilder();

  void build(MindMapDocument doc, DiagramScene scene) {
    const MindMapLayoutEngine().layout(doc);
    scene.selection.clear();
    scene.canvas.clear();
    final root = scene.elementFactory.createRoot(id: doc.id, type: 'mm:Map', businessObject: doc);
    scene.canvas.addRootElement(root, activate: true);

    final shapes = <String, DiagramShape>{};
    void addTopic(MindMapTopic t, {required bool isRoot, DiagramShape? parentShape}) {
      final s = scene.elementFactory.createShape(
        id: t.id,
        type: isRoot ? 'mm:RootTopic' : 'mm:Topic',
        x: t.layoutX,
        y: t.layoutY,
        width: t.layoutWidth,
        height: t.layoutHeight,
        collapsed: t.collapsed,
        businessObject: t,
        metadata: <String, Object?>{'name': t.title, 'colorIndex': t.branchColorIndex},
      );
      scene.canvas.addShape(s, root);
      shapes[t.id] = s;

      if (parentShape != null) {
        final conn = scene.elementFactory.createConnection(
          id: 'branch_${parentShape.id}_${t.id}',
          type: 'mm:Branch',
          source: parentShape,
          target: s,
          waypoints: <DiagramPoint>[
            DiagramPoint(
              s.x >= parentShape.x ? parentShape.x + parentShape.width : parentShape.x,
              parentShape.y + parentShape.height / 2,
            ),
            DiagramPoint(
              s.x >= parentShape.x ? s.x : s.x + s.width,
              s.y + s.height / 2,
            ),
          ],
          metadata: <String, Object?>{'colorIndex': t.branchColorIndex},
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
  }
}
