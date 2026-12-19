import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/flowchart_model.dart';

/// Shared geometry for a routed flowchart connector (orthogonal, cubic bezier,
/// or border-docked straight line).
final class FlowchartEdgeGeometry {
  const FlowchartEdgeGeometry({
    required this.waypoints,
    required this.routing,
    this.curveCp1,
    this.curveCp2,
  });

  final List<DiagramPoint> waypoints;
  final FlowchartRoutingStyle routing;
  final DiagramPoint? curveCp1;
  final DiagramPoint? curveCp2;

  /// Computes a smooth point along the curve/polyline for label placement.
  DiagramPoint get labelMidpoint {
    if (routing == FlowchartRoutingStyle.curved &&
        waypoints.length >= 2 &&
        curveCp1 != null &&
        curveCp2 != null) {
      final p0 = waypoints.first;
      final p3 = waypoints.last;
      return _evalCubic(p0, curveCp1!, curveCp2!, p3, 0.5);
    }
    if (waypoints.length < 2) {
      return waypoints.isEmpty ? DiagramPoint.zero : waypoints.first;
    }
    final midIdx = (waypoints.length - 1) ~/ 2;
    final a = waypoints[midIdx];
    final b = waypoints[midIdx + 1];
    return DiagramPoint((a.x + b.x) / 2, (a.y + b.y) / 2);
  }

  /// Computes the tangent start point feeding the arrowhead at `waypoints.last`.
  DiagramPoint get arrowFrom {
    if (routing == FlowchartRoutingStyle.curved &&
        curveCp2 != null &&
        waypoints.length >= 2) {
      final end = waypoints.last;
      final dx = end.x - curveCp2!.x;
      final dy = end.y - curveCp2!.y;
      if (dx.abs() > 0.001 || dy.abs() > 0.001) {
        return curveCp2!;
      }
      return waypoints.first;
    }
    if (waypoints.length >= 2) {
      return waypoints[waypoints.length - 2];
    }
    return DiagramPoint.zero;
  }

  /// Computes direction-aware edge geometry between two rectangular bounds.
  static FlowchartEdgeGeometry compute({
    required DiagramRect src,
    required DiagramRect tgt,
    required FlowchartRoutingStyle routing,
    required FlowchartDirection direction,
  }) {
    final a = src.exactMid;
    final b = tgt.exactMid;
    final lr = direction == FlowchartDirection.leftRight;

    switch (routing) {
      case FlowchartRoutingStyle.orthogonal:
        if (lr) {
          if (tgt.x >= src.right) {
            final midX = (src.right + tgt.x) / 2;
            return FlowchartEdgeGeometry(
              routing: routing,
              waypoints: <DiagramPoint>[
                DiagramPoint(src.right, a.y),
                DiagramPoint(midX, a.y),
                DiagramPoint(midX, b.y),
                DiagramPoint(tgt.x, b.y),
              ],
            );
          }
          if (src.x >= tgt.right) {
            final midX = (src.x + tgt.right) / 2;
            return FlowchartEdgeGeometry(
              routing: routing,
              waypoints: <DiagramPoint>[
                DiagramPoint(src.x, a.y),
                DiagramPoint(midX, a.y),
                DiagramPoint(midX, b.y),
                DiagramPoint(tgt.right, b.y),
              ],
            );
          }
          // Horizontally overlapping in LR mode: exit bottom or top vertically.
          final targetBelow = b.y >= a.y;
          final sy = targetBelow ? src.bottom : src.y;
          final ty = targetBelow ? tgt.y : tgt.bottom;
          final midY = (sy + ty) / 2;
          return FlowchartEdgeGeometry(
            routing: routing,
            waypoints: <DiagramPoint>[
              DiagramPoint(a.x, sy),
              DiagramPoint(a.x, midY),
              DiagramPoint(b.x, midY),
              DiagramPoint(b.x, ty),
            ],
          );
        } else {
          if (tgt.y >= src.bottom) {
            final midY = (src.bottom + tgt.y) / 2;
            return FlowchartEdgeGeometry(
              routing: routing,
              waypoints: <DiagramPoint>[
                DiagramPoint(a.x, src.bottom),
                DiagramPoint(a.x, midY),
                DiagramPoint(b.x, midY),
                DiagramPoint(b.x, tgt.y),
              ],
            );
          }
          if (src.y >= tgt.bottom) {
            final midY = (src.y + tgt.bottom) / 2;
            return FlowchartEdgeGeometry(
              routing: routing,
              waypoints: <DiagramPoint>[
                DiagramPoint(a.x, src.y),
                DiagramPoint(a.x, midY),
                DiagramPoint(b.x, midY),
                DiagramPoint(b.x, tgt.bottom),
              ],
            );
          }
          // Vertically overlapping in TD mode: exit right or left horizontally.
          final targetRight = b.x >= a.x;
          final sx = targetRight ? src.right : src.x;
          final tx = targetRight ? tgt.x : tgt.right;
          final midX = (sx + tx) / 2;
          return FlowchartEdgeGeometry(
            routing: routing,
            waypoints: <DiagramPoint>[
              DiagramPoint(sx, a.y),
              DiagramPoint(midX, a.y),
              DiagramPoint(midX, b.y),
              DiagramPoint(tx, b.y),
            ],
          );
        }

      case FlowchartRoutingStyle.curved:
        final DiagramPoint p0;
        final DiagramPoint p3;
        final DiagramPoint c1;
        final DiagramPoint c2;
        if (lr) {
          final forward = b.x >= a.x;
          final overlapping = tgt.x < src.right && src.x < tgt.right;
          if (overlapping) {
            final targetBelow = b.y >= a.y;
            p0 = DiagramPoint(a.x, targetBelow ? src.bottom : src.y);
            p3 = DiagramPoint(b.x, targetBelow ? tgt.y : tgt.bottom);
            final dy = math.max(48.0, (p3.y - p0.y).abs() * 0.5);
            c1 = DiagramPoint(p0.x, p0.y + (targetBelow ? dy : -dy));
            c2 = DiagramPoint(p3.x, p3.y + (targetBelow ? -dy : dy));
          } else {
            p0 = DiagramPoint(forward ? src.right : src.x, a.y);
            p3 = DiagramPoint(forward ? tgt.x : tgt.right, b.y);
            final dx = math.max(48.0, (p3.x - p0.x).abs() * 0.5);
            c1 = DiagramPoint(p0.x + (forward ? dx : -dx), p0.y);
            c2 = DiagramPoint(p3.x + (forward ? -dx : dx), p3.y);
          }
        } else {
          final forward = b.y >= a.y;
          final overlapping = tgt.y < src.bottom && src.y < tgt.bottom;
          if (overlapping) {
            final targetRight = b.x >= a.x;
            p0 = DiagramPoint(targetRight ? src.right : src.x, a.y);
            p3 = DiagramPoint(targetRight ? tgt.x : tgt.right, b.y);
            final dx = math.max(48.0, (p3.x - p0.x).abs() * 0.5);
            c1 = DiagramPoint(p0.x + (targetRight ? dx : -dx), p0.y);
            c2 = DiagramPoint(p3.x + (targetRight ? -dx : dx), p3.y);
          } else {
            p0 = DiagramPoint(a.x, forward ? src.bottom : src.y);
            p3 = DiagramPoint(b.x, forward ? tgt.y : tgt.bottom);
            final dy = math.max(48.0, (p3.y - p0.y).abs() * 0.5);
            c1 = DiagramPoint(p0.x, p0.y + (forward ? dy : -dy));
            c2 = DiagramPoint(p3.x, p3.y + (forward ? -dy : dy));
          }
        }
        return FlowchartEdgeGeometry(
          routing: routing,
          curveCp1: c1,
          curveCp2: c2,
          waypoints: <DiagramPoint>[
            p0,
            _evalCubic(p0, c1, c2, p3, 0.25),
            _evalCubic(p0, c1, c2, p3, 0.5),
            _evalCubic(p0, c1, c2, p3, 0.75),
            p3,
          ],
        );

      case FlowchartRoutingStyle.straight:
        final p0 = _borderIntersect(src, b);
        final p1 = _borderIntersect(tgt, a);
        return FlowchartEdgeGeometry(
          routing: routing,
          waypoints: <DiagramPoint>[p0, p1],
        );
    }
  }

  static DiagramPoint _evalCubic(
    DiagramPoint p0,
    DiagramPoint p1,
    DiagramPoint p2,
    DiagramPoint p3,
    double t,
  ) {
    final mt = 1.0 - t;
    final mt2 = mt * mt;
    final mt3 = mt2 * mt;
    final t2 = t * t;
    final t3 = t2 * t;
    return DiagramPoint(
      mt3 * p0.x + 3 * mt2 * t * p1.x + 3 * mt * t2 * p2.x + t3 * p3.x,
      mt3 * p0.y + 3 * mt2 * t * p1.y + 3 * mt * t2 * p2.y + t3 * p3.y,
    );
  }

  static DiagramPoint _borderIntersect(DiagramRect rect, DiagramPoint toward) {
    final c = rect.exactMid;
    final dx = toward.x - c.x;
    final dy = toward.y - c.y;
    if (dx.abs() < 0.001 && dy.abs() < 0.001) return c;
    final hw = math.max(1.0, rect.width / 2);
    final hh = math.max(1.0, rect.height / 2);
    final tx = dx.abs() < 0.001 ? double.infinity : hw / dx.abs();
    final ty = dy.abs() < 0.001 ? double.infinity : hh / dy.abs();
    final t = math.min(tx, ty);
    return DiagramPoint(c.x + dx * t, c.y + dy * t);
  }
}

final class FlowchartSceneBuilder {
  const FlowchartSceneBuilder();

  void build(
    FlowchartDocument doc,
    DiagramScene scene, {
    FlowchartNodeCatalog? catalog,
  }) {
    final selectedIds = scene.selection.selectedElements
        .map((e) => e.id)
        .toSet();
    scene.canvas.clear();
    final root = scene.elementFactory.createRoot(
      id: doc.id,
      type: 'fc:Diagram',
      businessObject: doc,
      metadata: <String, Object?>{
        'name': doc.name,
        'direction': doc.direction.name,
        'defaultRouting': doc.defaultRouting.name,
      },
    );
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
      final def = n.customTypeKey == null
          ? null
          : catalog?.get(n.customTypeKey!);
      final s = scene.elementFactory.createShape(
        id: n.id,
        type: 'fc:${n.kind.name}',
        x: n.x,
        y: n.y,
        width: n.width,
        height: n.height,
        businessObject: n,
        metadata: <String, Object?>{
          'name': n.label,
          'fillHex': ?n.fillHex,
          'strokeHex': ?n.strokeHex,
          if (def != null) 'defaultFillHex': def.defaultFillHex,
          if (def != null) 'defaultStrokeHex': def.defaultStrokeHex,
        },
      );
      scene.canvas.addShape(s, root);
      shapes[n.id] = s;
    }

    for (final e in doc.edges) {
      final src = shapes[e.sourceId];
      final tgt = shapes[e.targetId];
      if (src == null || tgt == null) continue;
      final geom = FlowchartEdgeGeometry.compute(
        src: src.bounds,
        tgt: tgt.bounds,
        routing: e.routing,
        direction: doc.direction,
      );
      final c = scene.elementFactory.createConnection(
        id: e.id,
        type: 'fc:Edge',
        source: src,
        target: tgt,
        waypoints: geom.waypoints,
        businessObject: e,
        metadata: <String, Object?>{
          'name': e.label.isNotEmpty ? e.label : (e.condition ?? ''),
          'routing': e.routing.name,
          'lineStyle': e.lineStyle.name,
          if (geom.curveCp1 != null)
            'curveCp1': <String, double>{
              'x': geom.curveCp1!.x,
              'y': geom.curveCp1!.y,
            },
          if (geom.curveCp2 != null)
            'curveCp2': <String, double>{
              'x': geom.curveCp2!.x,
              'y': geom.curveCp2!.y,
            },
        },
      );
      scene.canvas.addConnection(c, root);
    }

    if (selectedIds.isNotEmpty) {
      final surviving = <DiagramElement>[
        for (final id in selectedIds) ?scene.elementRegistry.get(id),
      ];
      if (surviving.isNotEmpty) {
        scene.selection.select(surviving);
      }
    }
  }
}
