import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/workflow_model.dart';
import 'workflow_port_geometry.dart';

final class WorkflowSceneBuilder {
  const WorkflowSceneBuilder();

  void build(WorkflowDocument doc, WorkflowNodeCatalog catalog, DiagramScene scene) {
    final prevSelectedIds = scene.selection.selectedElements
        .map((e) => e.id)
        .toSet();
    scene.selection.clear();
    scene.canvas.clear();
    final root = scene.elementFactory.createRoot(id: doc.id, type: 'wf:Graph', businessObject: doc);
    scene.canvas.addRootElement(root, activate: true);

    for (final g in doc.groups) {
      scene.canvas.addShape(
        scene.elementFactory.createShape(
          id: g.id,
          type: 'wf:Group',
          x: g.x,
          y: g.y,
          width: g.width,
          height: g.height,
          isFrame: true,
          businessObject: g,
          metadata: {'name': g.name},
        ),
        root,
      );
    }

    final shapes = <String, DiagramShape>{};
    for (final n in doc.nodes) {
      final def = catalog.get(n.definitionId);
      final s = scene.elementFactory.createShape(
        id: n.id,
        type: 'wf:Node',
        x: n.x,
        y: n.y,
        width: n.width,
        height: n.height,
        businessObject: n,
        metadata: <String, Object?>{'name': n.title, 'definition': def},
      );
      scene.canvas.addShape(s, root);
      shapes[n.id] = s;
    }

    for (final e in doc.edges) {
      final src = shapes[e.sourceNodeId];
      final tgt = shapes[e.targetNodeId];
      if (src == null || tgt == null) continue;
      final srcNode = src.businessObject! as WorkflowNode;
      final tgtNode = tgt.businessObject! as WorkflowNode;
      final sd = catalog.get(srcNode.definitionId);
      final td = catalog.get(tgtNode.definitionId);
      final start =
          WorkflowPortGeometry.portCenter(srcNode, sd, e.sourcePortId) ??
          DiagramPoint(src.x + src.width, src.y + src.height / 2);
      final end =
          WorkflowPortGeometry.portCenter(tgtNode, td, e.targetPortId) ??
          DiagramPoint(tgt.x, tgt.y + tgt.height / 2);
      final c = scene.elementFactory.createConnection(
        id: e.id,
        type: 'wf:Edge',
        source: src,
        target: tgt,
        waypoints: [start, end],
        businessObject: e,
        metadata: {'name': e.label.isNotEmpty ? e.label : (e.condition ?? '')},
      );
      scene.canvas.addConnection(c, root);
    }

    if (prevSelectedIds.isNotEmpty) {
      final restored = <DiagramElement>[
        for (final id in prevSelectedIds) ?scene.elementRegistry.get(id),
      ];
      if (restored.isNotEmpty) {
        scene.selection.select(restored);
      }
    }
  }
}
