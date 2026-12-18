import 'dart:math' as math;

import '../geometry/point.dart';
import '../geometry/rect.dart';
import '../model/diagram_element.dart';
import '../rules/rules.dart';

/// Cardinal direction for the space tool (`diagram-js/lib/features/space-tool`).
enum SpaceDirection {
  north,
  east,
  south,
  west,
}

/// Computes resized bounds for a container [shape] affected by the space tool,
/// preserving the fixed edge and respecting child enclosure bounds.
DiagramRect computeResizedSpaceBounds(
  DiagramShape shape,
  SpaceDirection direction,
  DiagramPoint delta, {
  double minWidth = 10,
  double minHeight = 10,
}) {
  var left = shape.x;
  var top = shape.y;
  var right = shape.bounds.right;
  var bottom = shape.bounds.bottom;

  var effectiveMinW = minWidth;
  var effectiveMinH = minHeight;
  if (shape.children.isNotEmpty) {
    // Do not shrink past children when shrinking.
    var childMinX = double.infinity;
    var childMinY = double.infinity;
    var childMaxX = double.negativeInfinity;
    var childMaxY = double.negativeInfinity;
    for (final c in shape.children) {
      if (c is DiagramShape && !c.hidden) {
        childMinX = math.min(childMinX, c.x);
        childMinY = math.min(childMinY, c.y);
        childMaxX = math.max(childMaxX, c.bounds.right);
        childMaxY = math.max(childMaxY, c.bounds.bottom);
      }
    }
    if (childMinX.isFinite) {
      effectiveMinW = math.max(effectiveMinW, (childMaxX - childMinX) + 10);
      effectiveMinH = math.max(effectiveMinH, (childMaxY - childMinY) + 10);
    }
  }

  switch (direction) {
    case SpaceDirection.east:
      right = math.max(left + effectiveMinW, right + delta.x);
    case SpaceDirection.west:
      left = math.min(right - effectiveMinW, left + delta.x);
    case SpaceDirection.south:
      bottom = math.max(top + effectiveMinH, bottom + delta.y);
    case SpaceDirection.north:
      top = math.min(bottom - effectiveMinH, top + delta.y);
  }

  return DiagramRect.fromLTRB(left, top, right, bottom);
}

/// Partitions shapes into `movingShapes` and `resizingShapes` relative to
/// [start] coordinate along [direction].
({List<DiagramShape> movingShapes, List<DiagramShape> resizingShapes})
    calculateSpaceAdjustments(
  Iterable<DiagramShape> shapes,
  SpaceDirection direction,
  double start, {
  Rules? rules,
}) {
  final moving = <DiagramShape>[];
  final resizing = <DiagramShape>[];

  bool canResize(DiagramShape s) {
    if (s.isLabel || s.host != null) return false;
    if (rules != null) {
      return rules.allowed('shape.resize', <String, Object?>{'shape': s});
    }
    return true;
  }

  for (final s in shapes) {
    if (s.isRoot || s.isLabel || s.host != null) continue;
    final b = s.bounds;
    switch (direction) {
      case SpaceDirection.east:
        if (b.left >= start) {
          moving.add(s);
        } else if (b.right > start && canResize(s)) {
          resizing.add(s);
        }
      case SpaceDirection.west:
        if (b.right <= start) {
          moving.add(s);
        } else if (b.left < start && canResize(s)) {
          resizing.add(s);
        }
      case SpaceDirection.south:
        if (b.top >= start) {
          moving.add(s);
        } else if (b.bottom > start && canResize(s)) {
          resizing.add(s);
        }
      case SpaceDirection.north:
        if (b.bottom <= start) {
          moving.add(s);
        } else if (b.top < start && canResize(s)) {
          resizing.add(s);
        }
    }
  }

  return (movingShapes: moving, resizingShapes: resizing);
}

/// Collects all unique connections attached to [movingShapes] or
/// [resizingShapes].
List<DiagramConnection> collectSpaceToolConnections(
  Iterable<DiagramShape> movingShapes,
  Iterable<DiagramShape> resizingShapes,
) {
  final conns = <DiagramConnection>{};
  for (final s in movingShapes) {
    conns.addAll(s.incoming);
    conns.addAll(s.outgoing);
  }
  for (final s in resizingShapes) {
    conns.addAll(s.incoming);
    conns.addAll(s.outgoing);
  }
  return conns.toList();
}
