import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/uml_model.dart';

/// Builds a [DiagramScene] for any of the 14 [UmlDiagramKind]s in a [UmlModel].
final class UmlSceneBuilder {
  const UmlSceneBuilder();

  void build(UmlModel model, UmlDiagram diagram, DiagramScene scene) {
    final prevIds = scene.selection.selectedElements.map((e) => e.id).toList();
    scene.selection.clear();
    scene.canvas.clear();
    final root = scene.elementFactory.createRoot(
      id: diagram.id,
      type: 'uml:${diagram.kind.name}',
      businessObject: diagram,
    );
    scene.canvas.addRootElement(root, activate: true);

    final shapes = <String, DiagramShape>{};
    // Paint container/frame shapes first so inner nodes render on top.
    final sortedNodes = List<UmlDiagramNode>.of(diagram.nodes)
      ..sort((a, b) {
        final ka = model.elementById(a.elementId)?.kind;
        final kb = model.elementById(b.elementId)?.kind;
        int rank(UmlElementKind? k) => switch (k) {
          UmlElementKind.umlPackage ||
          UmlElementKind.systemBoundary ||
          UmlElementKind.swimlanePartition ||
          UmlElementKind.node ||
          UmlElementKind.device ||
          UmlElementKind.executionEnvironment ||
          UmlElementKind.profile ||
          UmlElementKind.compositeState ||
          UmlElementKind.combinedFragment => 0,
          _ => 1,
        };
        return rank(ka).compareTo(rank(kb));
      });

    for (final n in sortedNodes) {
      final el = model.elementById(n.elementId);
      if (el == null) continue;
      final shape = scene.elementFactory.createShape(
        id: el.id,
        type: 'uml:${el.kind.name}',
        x: n.x,
        y: n.y,
        width: n.width,
        height: n.height,
        businessObject: el,
        metadata: <String, Object?>{
          'name': el.name,
          'diagramKind': diagram.kind.name,
        },
      );
      scene.canvas.addShape(shape, root);
      shapes[el.id] = shape;
    }

    var msgRow = 0;
    for (final edge in diagram.edges) {
      final rel = model.relationshipById(edge.relationshipId);
      if (rel == null) continue;
      final src = shapes[rel.sourceId];
      final tgt = shapes[rel.targetId];
      if (src == null || tgt == null) continue;

      final isSeqMsg = diagram.kind == UmlDiagramKind.sequenceDiagram ||
          rel.kind == UmlRelationshipKind.syncMessage ||
          rel.kind == UmlRelationshipKind.asyncMessage ||
          rel.kind == UmlRelationshipKind.replyMessage ||
          rel.kind == UmlRelationshipKind.createMessage ||
          rel.kind == UmlRelationshipKind.destroyMessage;

      List<DiagramPoint> wps;
      if (isSeqMsg) {
        final y = edge.messageY ?? (130.0 + (msgRow++) * 52.0);
        final sx = src.x + src.width / 2;
        final tx = tgt.x + tgt.width / 2;
        wps = src.id == tgt.id
            ? <DiagramPoint>[
                DiagramPoint(sx, y),
                DiagramPoint(sx + 48, y),
                DiagramPoint(sx + 48, y + 26),
                DiagramPoint(sx, y + 26),
              ]
            : <DiagramPoint>[DiagramPoint(sx, y), DiagramPoint(tx, y)];
      } else if (edge.waypoints.length >= 2) {
        wps = edge.waypoints.map((p) => DiagramPoint(p.x, p.y)).toList();
      } else {
        wps = <DiagramPoint>[
          _clip(src.bounds, tgt.bounds.exactMid),
          _clip(tgt.bounds, src.bounds.exactMid),
        ];
      }

      final conn = scene.elementFactory.createConnection(
        id: rel.id,
        type: 'uml:${rel.kind.name}',
        source: src,
        target: tgt,
        waypoints: wps,
        businessObject: rel,
        metadata: <String, Object?>{'name': rel.displayLabel()},
      );
      scene.canvas.addConnection(conn, root);
    }

    if (prevIds.isNotEmpty) {
      final surviving = <DiagramElement>[
        for (final id in prevIds) ?scene.elementRegistry.get(id),
      ];
      if (surviving.isNotEmpty) {
        scene.selection.select(surviving);
      }
    }
  }

  static DiagramPoint _clip(DiagramRect r, DiagramPoint to) {
    final cx = r.x + r.width / 2;
    final cy = r.y + r.height / 2;
    final dx = to.x - cx;
    final dy = to.y - cy;
    if (dx == 0 && dy == 0) return DiagramPoint(cx, cy);
    final sx = (r.width / 2) / (dx.abs() < 1e-6 ? 1e-6 : dx.abs());
    final sy = (r.height / 2) / (dy.abs() < 1e-6 ? 1e-6 : dy.abs());
    final s = sx < sy ? sx : sy;
    return DiagramPoint(cx + dx * s, cy + dy * s);
  }
}
