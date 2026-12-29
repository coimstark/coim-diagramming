import 'dart:math' as math;

import 'point.dart';
import 'rect.dart';

/// Cardinal or diagonal relative orientation between two rectangles, matching
/// `diagram-js/lib/layout/LayoutUtil.js#getOrientation`.
enum RelativeOrientation {
  top('top'),
  topRight('top-right'),
  right('right'),
  bottomRight('bottom-right'),
  bottom('bottom'),
  bottomLeft('bottom-left'),
  left('left'),
  topLeft('top-left'),
  intersect('intersect');

  const RelativeOrientation(this.label);
  final String label;

  RelativeOrientation get inverted {
    return switch (this) {
      RelativeOrientation.top => RelativeOrientation.bottom,
      RelativeOrientation.bottom => RelativeOrientation.top,
      RelativeOrientation.left => RelativeOrientation.right,
      RelativeOrientation.right => RelativeOrientation.left,
      RelativeOrientation.topLeft => RelativeOrientation.bottomRight,
      RelativeOrientation.bottomRight => RelativeOrientation.topLeft,
      RelativeOrientation.topRight => RelativeOrientation.bottomLeft,
      RelativeOrientation.bottomLeft => RelativeOrientation.topRight,
      RelativeOrientation.intersect => RelativeOrientation.intersect,
    };
  }
}

/// Alignment axis returned by [pointsAligned].
enum PointAlignment { horizontal, vertical }

const double _alignedThreshold = 2.0;

/// Distance between [a] and [b].
double pointDistance(DiagramPoint a, DiagramPoint b) => a.distanceTo(b);

/// Returns `true` if [r] lies on the line segment `[p, q]` within [accuracy]
/// perpendicular distance and segment bounds.
bool pointsOnLine(
  DiagramPoint? p,
  DiagramPoint? q,
  DiagramPoint? r, [
  double accuracy = 5.0,
]) {
  if (p == null || q == null || r == null) {
    return false;
  }
  final dist = pointDistance(p, q);
  if (dist == 0) {
    return pointDistance(p, r) <= accuracy;
  }
  final cross = (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x);
  if ((cross.abs() / dist) > accuracy) {
    return false;
  }
  final minX = math.min(p.x, q.x) - accuracy;
  final maxX = math.max(p.x, q.x) + accuracy;
  final minY = math.min(p.y, q.y) - accuracy;
  final maxY = math.max(p.y, q.y) + accuracy;
  return r.x >= minX && r.x <= maxX && r.y >= minY && r.y <= maxY;
}

/// Returns whether all [points] are aligned horizontally or vertically within
/// the `diagram-js` alignment threshold (2px).
PointAlignment? pointsAligned(List<DiagramPoint> points) {
  if (points.isEmpty) return null;
  final ref = points.first;
  if (points.every((p) => (ref.x - p.x).abs() <= _alignedThreshold)) {
    return PointAlignment.vertical;
  }
  if (points.every((p) => (ref.y - p.y).abs() <= _alignedThreshold)) {
    return PointAlignment.horizontal;
  }
  return null;
}

/// Strict interior point-in-rect check matching `diagram-js` `pointInRect`.
bool pointInRect(DiagramPoint p, DiagramRect rect, [double tolerance = 0]) {
  return p.x > rect.x - tolerance &&
      p.y > rect.y - tolerance &&
      p.x < rect.right + tolerance &&
      p.y < rect.bottom + tolerance;
}

/// Midpoint between two points, rounded to integer coordinates.
DiagramPoint getMidPoint(DiagramPoint p, DiagramPoint q) {
  return DiagramPoint(
    (p.x + (q.x - p.x) / 2.0).roundToDouble(),
    (p.y + (q.y - p.y) / 2.0).roundToDouble(),
  );
}

/// Center of a rectangle, rounded to integer coordinates.
DiagramPoint getBoundsMid(DiagramRect bounds) => bounds.mid;

/// Midpoint along a connection's polyline length.
DiagramPoint getConnectionMid(List<DiagramPoint> waypoints) {
  if (waypoints.isEmpty) return DiagramPoint.zero;
  if (waypoints.length == 1) return waypoints.first;

  final parts =
      <
        ({
          DiagramPoint start,
          DiagramPoint end,
          double startLength,
          double endLength,
          double length,
        })
      >[];
  var totalLength = 0.0;

  for (var i = 1; i < waypoints.length; i++) {
    final start = waypoints[i - 1];
    final end = waypoints[i];
    final len = pointDistance(start, end);
    parts.add((
      start: start,
      end: end,
      startLength: totalLength,
      endLength: totalLength + len,
      length: len,
    ));
    totalLength += len;
  }

  if (totalLength == 0) return waypoints.first;

  final midLength = totalLength / 2.0;
  var idx = 0;
  while (idx < parts.length - 1 && parts[idx].endLength < midLength) {
    idx++;
  }
  final midSeg = parts[idx];
  if (midSeg.length == 0) return midSeg.start;
  final progress = (midLength - midSeg.startLength) / midSeg.length;
  return DiagramPoint(
    midSeg.start.x + (midSeg.end.x - midSeg.start.x) * progress,
    midSeg.start.y + (midSeg.end.y - midSeg.start.y) * progress,
  );
}

/// Computes orientation of [rect] relative to [reference] with optional padding.
RelativeOrientation getOrientation(
  DiagramRect rect,
  DiagramRect reference, {
  double paddingX = 0,
  double paddingY = 0,
}) {
  final isTop = rect.bottom + paddingY <= reference.top;
  final isRight = rect.left - paddingX >= reference.right;
  final isBottom = rect.top - paddingY >= reference.bottom;
  final isLeft = rect.right + paddingX <= reference.left;

  final v = isTop ? 'top' : (isBottom ? 'bottom' : null);
  final h = isLeft ? 'left' : (isRight ? 'right' : null);

  if (h != null && v != null) {
    return switch ('$v-$h') {
      'top-left' => RelativeOrientation.topLeft,
      'top-right' => RelativeOrientation.topRight,
      'bottom-left' => RelativeOrientation.bottomLeft,
      _ => RelativeOrientation.bottomRight,
    };
  }
  return switch (h ?? v) {
    'top' => RelativeOrientation.top,
    'right' => RelativeOrientation.right,
    'bottom' => RelativeOrientation.bottom,
    'left' => RelativeOrientation.left,
    _ => RelativeOrientation.intersect,
  };
}

/// Computes the combined bounding box over all [rects] (or empty zero rect).
DiagramRect getBBox(Iterable<DiagramRect> rects) {
  DiagramRect? acc;
  for (final r in rects) {
    acc = acc == null ? r : acc.union(r);
  }
  return acc ?? DiagramRect.zero;
}

/// Returns `a - b`.
DiagramPoint delta(DiagramPoint a, DiagramPoint b) => a - b;

/// Computes intersection between line segments `(a1, a2)` and `(b1, b2)`, or
/// `null` if parallel / non-intersecting.
DiagramPoint? segmentIntersection(
  DiagramPoint a1,
  DiagramPoint a2,
  DiagramPoint b1,
  DiagramPoint b2,
) {
  final dxA = a2.x - a1.x;
  final dyA = a2.y - a1.y;
  final dxB = b2.x - b1.x;
  final dyB = b2.y - b1.y;

  final denom = dxA * dyB - dyA * dxB;
  if (denom.abs() < 1e-9) return null;

  final diffX = b1.x - a1.x;
  final diffY = b1.y - a1.y;
  final t = (diffX * dyB - diffY * dxB) / denom;
  final u = (diffX * dyA - diffY * dxA) / denom;

  const eps = 1e-9;
  if (t >= -eps && t <= 1 + eps && u >= -eps && u <= 1 + eps) {
    return DiagramPoint(a1.x + t * dxA, a1.y + t * dyA);
  }
  return null;
}

/// Shortest Euclidean distance from [p] to line segment `[a, b]`.
double pointToSegmentDistance(DiagramPoint p, DiagramPoint a, DiagramPoint b) {
  final dx = b.x - a.x;
  final dy = b.y - a.y;
  final lenSq = dx * dx + dy * dy;
  if (lenSq == 0) return pointDistance(p, a);
  final t = (((p.x - a.x) * dx + (p.y - a.y) * dy) / lenSq).clamp(0.0, 1.0);
  final proj = DiagramPoint(a.x + t * dx, a.y + t * dy);
  return pointDistance(p, proj);
}

/// Returns `true` if any segment of [polyline] intersects [rect].
bool polylineIntersectsRect(List<DiagramPoint> polyline, DiagramRect rect) {
  if (polyline.isEmpty) return false;
  if (polyline.length == 1) return rect.containsPoint(polyline.first);
  for (var i = 1; i < polyline.length; i++) {
    final a = polyline[i - 1];
    final b = polyline[i];
    if (rect.containsPoint(a) || rect.containsPoint(b)) return true;
    if (intersectSegmentWithRect(a, b, rect).isNotEmpty) return true;
  }
  return false;
}

/// All intersection points of segment `[a, b]` with the edges of [rect].
List<DiagramPoint> intersectSegmentWithRect(
  DiagramPoint a,
  DiagramPoint b,
  DiagramRect rect,
) {
  final tl = DiagramPoint(rect.left, rect.top);
  final tr = DiagramPoint(rect.right, rect.top);
  final br = DiagramPoint(rect.right, rect.bottom);
  final bl = DiagramPoint(rect.left, rect.bottom);
  return _intersectSegmentWithEdges(a, b, <(DiagramPoint, DiagramPoint)>[
    (tl, tr),
    (tr, br),
    (br, bl),
    (bl, tl),
  ]);
}

/// All intersection points of segment `[a, b]` with a diamond inscribed in
/// [rect] (used for BPMN Gateways).
List<DiagramPoint> intersectSegmentWithDiamond(
  DiagramPoint a,
  DiagramPoint b,
  DiagramRect rect,
) {
  final top = DiagramPoint(rect.left + rect.width / 2, rect.top);
  final right = DiagramPoint(rect.right, rect.top + rect.height / 2);
  final bottom = DiagramPoint(rect.left + rect.width / 2, rect.bottom);
  final left = DiagramPoint(rect.left, rect.top + rect.height / 2);
  return _intersectSegmentWithEdges(a, b, <(DiagramPoint, DiagramPoint)>[
    (top, right),
    (right, bottom),
    (bottom, left),
    (left, top),
  ]);
}

/// All intersection points of segment `[a, b]` with an ellipse/circle inscribed
/// in [rect] (used for BPMN Events).
List<DiagramPoint> intersectSegmentWithCircle(
  DiagramPoint a,
  DiagramPoint b,
  DiagramRect rect,
) {
  final rx = rect.width / 2;
  final ry = rect.height / 2;
  if (rx <= 0 || ry <= 0) return const <DiagramPoint>[];
  final cx = rect.left + rx;
  final cy = rect.top + ry;

  final ax = (a.x - cx) / rx;
  final ay = (a.y - cy) / ry;
  final dx = (b.x - a.x) / rx;
  final dy = (b.y - a.y) / ry;

  final qa = dx * dx + dy * dy;
  if (qa < 1e-12) return const <DiagramPoint>[];
  final qb = 2 * (ax * dx + ay * dy);
  final qc = ax * ax + ay * ay - 1.0;
  final disc = qb * qb - 4 * qa * qc;
  if (disc < -1e-9) return const <DiagramPoint>[];

  final sqrtDisc = math.sqrt(math.max(0.0, disc));
  final hits = <DiagramPoint>[];
  for (final t in <double>[
    (-qb - sqrtDisc) / (2 * qa),
    (-qb + sqrtDisc) / (2 * qa),
  ]) {
    if (t >= -1e-7 && t <= 1 + 1e-7) {
      final tc = t.clamp(0.0, 1.0);
      final pt = DiagramPoint(a.x + tc * (b.x - a.x), a.y + tc * (b.y - a.y));
      if (hits.every((h) => pointDistance(h, pt) >= 0.5)) {
        hits.add(pt);
      }
    }
  }
  return hits;
}

/// All intersection points of segment `[a, b]` with a rounded rectangle of
/// corner [radius] (used for BPMN Tasks/SubProcesses).
List<DiagramPoint> intersectSegmentWithRoundedRect(
  DiagramPoint a,
  DiagramPoint b,
  DiagramRect rect,
  double radius,
) {
  final r = math.min(
    math.max(0.0, radius),
    math.min(rect.width / 2, rect.height / 2),
  );
  if (r <= 0) return intersectSegmentWithRect(a, b, rect);

  final hits = <DiagramPoint>[];
  // Straight edge segments outside corner radii
  final edges = <(DiagramPoint, DiagramPoint)>[
    (
      DiagramPoint(rect.left + r, rect.top),
      DiagramPoint(rect.right - r, rect.top),
    ),
    (
      DiagramPoint(rect.right, rect.top + r),
      DiagramPoint(rect.right, rect.bottom - r),
    ),
    (
      DiagramPoint(rect.right - r, rect.bottom),
      DiagramPoint(rect.left + r, rect.bottom),
    ),
    (
      DiagramPoint(rect.left, rect.bottom - r),
      DiagramPoint(rect.left, rect.top + r),
    ),
  ];
  hits.addAll(_intersectSegmentWithEdges(a, b, edges));

  // Corner arcs
  final corners = <({double cx, double cy, int sx, int sy})>[
    (cx: rect.left + r, cy: rect.top + r, sx: -1, sy: -1),
    (cx: rect.right - r, cy: rect.top + r, sx: 1, sy: -1),
    (cx: rect.right - r, cy: rect.bottom - r, sx: 1, sy: 1),
    (cx: rect.left + r, cy: rect.bottom - r, sx: -1, sy: 1),
  ];
  for (final c in corners) {
    final cornerHits = intersectSegmentWithCircle(
      a,
      b,
      DiagramRect(c.cx - r, c.cy - r, r * 2, r * 2),
    );
    for (final h in cornerHits) {
      final inX = c.sx < 0 ? h.x <= c.cx + 1e-6 : h.x >= c.cx - 1e-6;
      final inY = c.sy < 0 ? h.y <= c.cy + 1e-6 : h.y >= c.cy - 1e-6;
      if (inX && inY && hits.every((p) => pointDistance(p, h) >= 0.5)) {
        hits.add(h);
      }
    }
  }
  return hits;
}

/// All intersection points of segment `[a, b]` with a closed [polygon].
List<DiagramPoint> intersectSegmentWithPolygon(
  DiagramPoint a,
  DiagramPoint b,
  List<DiagramPoint> polygon,
) {
  if (polygon.length < 2) return const <DiagramPoint>[];
  final edges = <(DiagramPoint, DiagramPoint)>[];
  for (var i = 0; i < polygon.length; i++) {
    edges.add((polygon[i], polygon[(i + 1) % polygon.length]));
  }
  return _intersectSegmentWithEdges(a, b, edges);
}

List<DiagramPoint> _intersectSegmentWithEdges(
  DiagramPoint a,
  DiagramPoint b,
  List<(DiagramPoint, DiagramPoint)> edges,
) {
  final hits = <DiagramPoint>[];
  for (final (e1, e2) in edges) {
    final hit = segmentIntersection(a, b, e1, e2);
    if (hit != null && hits.every((h) => pointDistance(h, hit) >= 0.5)) {
      hits.add(hit);
    }
  }
  return hits;
}
