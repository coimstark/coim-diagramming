import 'dart:math' as math;

import 'point.dart';

/// Immutable axis-aligned rectangle in diagram coordinates.
final class DiagramRect {
  const DiagramRect(this.x, this.y, this.width, this.height);

  factory DiagramRect.fromLTRB(
    double left,
    double top,
    double right,
    double bottom,
  ) {
    return DiagramRect(
      left,
      top,
      math.max(0, right - left),
      math.max(0, bottom - top),
    );
  }

  factory DiagramRect.fromPoints(DiagramPoint a, DiagramPoint b) {
    final left = math.min(a.x, b.x);
    final top = math.min(a.y, b.y);
    final right = math.max(a.x, b.x);
    final bottom = math.max(a.y, b.y);
    return DiagramRect(left, top, right - left, bottom - top);
  }

  static const DiagramRect zero = DiagramRect(0, 0, 0, 0);

  final double x;
  final double y;
  final double width;
  final double height;

  double get left => x;
  double get top => y;
  double get right => x + width;
  double get bottom => y + height;

  DiagramPoint get topLeft => DiagramPoint(x, y);
  DiagramPoint get bottomRight => DiagramPoint(right, bottom);

  DiagramPoint get mid => DiagramPoint(
        (x + width / 2).roundToDouble(),
        (y + height / 2).roundToDouble(),
      );

  DiagramPoint get exactMid => DiagramPoint(x + width / 2, y + height / 2);

  bool containsPoint(DiagramPoint p, {double tolerance = 0}) {
    return p.x >= x - tolerance &&
        p.y >= y - tolerance &&
        p.x <= right + tolerance &&
        p.y <= bottom + tolerance;
  }

  bool intersects(DiagramRect other, {double tolerance = 0}) {
    return !(other.left > right + tolerance ||
        other.right < left - tolerance ||
        other.top > bottom + tolerance ||
        other.bottom < top - tolerance);
  }

  bool containsRect(DiagramRect other) {
    return other.left >= left &&
        other.top >= top &&
        other.right <= right &&
        other.bottom <= bottom;
  }

  DiagramRect union(DiagramRect other) {
    final l = math.min(left, other.left);
    final t = math.min(top, other.top);
    final r = math.max(right, other.right);
    final b = math.max(bottom, other.bottom);
    return DiagramRect.fromLTRB(l, t, r, b);
  }

  DiagramRect expand(double padding) {
    return DiagramRect(
      x - padding,
      y - padding,
      math.max(0, width + padding * 2),
      math.max(0, height + padding * 2),
    );
  }

  DiagramRect translate(double dx, double dy) {
    return DiagramRect(x + dx, y + dy, width, height);
  }

  DiagramRect round() {
    return DiagramRect(
      x.roundToDouble(),
      y.roundToDouble(),
      width.roundToDouble(),
      height.roundToDouble(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiagramRect &&
          other.x == x &&
          other.y == y &&
          other.width == width &&
          other.height == height;

  @override
  int get hashCode => Object.hash(x, y, width, height);

  @override
  String toString() => 'DiagramRect($x, $y, $width, $height)';
}
