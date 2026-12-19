import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/workflow_model.dart';

final class WorkflowSceneBuilder {
  const WorkflowSceneBuilder();

  void build(WorkflowDocument doc, WorkflowNodeCatalog catalog, DiagramScene scene) {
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
      final sd = catalog.get((src.businessObject! as WorkflowNode).definitionId);
      final td = catalog.get((tgt.businessObject! as WorkflowNode).definitionId);
      final outIdx = sd?.outputPorts.indexWhere((p) => p.id == e.sourcePortId) ?? 0;
      final inIdx = td?.inputPorts.indexWhere((p) => p.id == e.targetPortId) ?? 0;
      final sy = src.y + 38 + (outIdx < 0 ? 0 : outIdx) * 18;
      final ty = tgt.y + 38 + (inIdx < 0 ? 0 : inIdx) * 18;
      final c = scene.elementFactory.createConnection(
        id: e.id,
        type: 'wf:Edge',
        source: src,
        target: tgt,
        waypoints: [DiagramPoint(src.x + src.width, sy), DiagramPoint(tgt.x, ty)],
        businessObject: e,
        metadata: {'name': e.label.isNotEmpty ? e.label : (e.condition ?? '')},
      );
      scene.canvas.addConnection(c, root);
    }
  }
}
