import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/flowchart_model.dart';

final class FlowchartSceneBuilder {
  const FlowchartSceneBuilder();

  void build(FlowchartDocument doc, DiagramScene scene) {
    scene.selection.clear();
    scene.canvas.clear();
    final root = scene.elementFactory.createRoot(id: doc.id, type: 'fc:Diagram', businessObject: doc);
    scene.canvas.addRootElement(root, activate: true);

    for (final lane in doc.swimlanes) {
      final s = scene.elementFactory.createShape(
        id: lane.id,
        type: 'fc:Swimlane',
        x: lane.x,
        y: lane.y,
        width: lane.width,
        height: lane.height,
        isFrame: true,
        businessObject: lane,
        metadata: <String, Object?>{'name': lane.name},
      );
      scene.canvas.addShape(s, root);
    }
    for (final g in doc.groups) {
      final s = scene.elementFactory.createShape(
        id: g.id,
        type: 'fc:Group',
        x: g.x,
        y: g.y,
        width: g.width,
        height: g.height,
        isFrame: true,
        businessObject: g,
        metadata: <String, Object?>{'name': g.name},
      );
      scene.canvas.addShape(s, root);
    }

    final shapes = <String, DiagramShape>{};
    for (final n in doc.nodes) {
      final s = scene.elementFactory.createShape(
        id: n.id,
        type: 'fc:${n.kind.name}',
        x: n.x,
        y: n.y,
        width: n.width,
        height: n.height,
        businessObject: n,
        metadata: <String, Object?>{'name': n.label},
      );
      scene.canvas.addShape(s, root);
      shapes[n.id] = s;
    }

    for (final e in doc.edges) {
      final src = shapes[e.sourceId];
      final tgt = shapes[e.targetId];
      if (src == null || tgt == null) continue;
      final a = src.bounds.exactMid;
      final b = tgt.bounds.exactMid;
      final wps = e.routing == FlowchartRoutingStyle.orthogonal
          ? <DiagramPoint>[
              DiagramPoint(a.x, src.y + src.height),
              DiagramPoint(a.x, (a.y + b.y) / 2),
              DiagramPoint(b.x, (a.y + b.y) / 2),
              DiagramPoint(b.x, tgt.y),
            ]
          : <DiagramPoint>[a, b];
      final c = scene.elementFactory.createConnection(
        id: e.id,
        type: 'fc:Edge',
        source: src,
        target: tgt,
        waypoints: wps,
        businessObject: e,
        metadata: <String, Object?>{'name': e.label.isNotEmpty ? e.label : (e.condition ?? '')},
      );
      scene.canvas.addConnection(c, root);
    }
  }
}
