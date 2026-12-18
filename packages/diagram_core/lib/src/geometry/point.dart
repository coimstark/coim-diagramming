import 'dart:math' as math;

/// Immutable 2D point in diagram coordinates, with an optional [original]
/// docking reference point preserved across connection cropping.
final class DiagramPoint {
  const DiagramPoint(this.x, this.y, {this.original});

  factory DiagramPoint.fromJson(Map<String, dynamic> json) {
    final orig = json['original'] as Map<String, dynamic>?;
    return DiagramPoint(
      (json['x'] as num).toDouble(),
      (json['y'] as num).toDouble(),
      original: orig != null ? DiagramPoint.fromJson(orig) : null,
    );
  }

  static const DiagramPoint zero = DiagramPoint(0, 0);

  final double x;
  final double y;
  final DiagramPoint? original;

  DiagramPoint operator +(DiagramPoint other) =>
      DiagramPoint(x + other.x, y + other.y);

  DiagramPoint operator -(DiagramPoint other) =>
      DiagramPoint(x - other.x, y - other.y);

  DiagramPoint operator *(double factor) =>
      DiagramPoint(x * factor, y * factor);

  DiagramPoint translate(double dx, double dy) =>
      DiagramPoint(x + dx, y + dy, original: original?.translate(dx, dy));

  DiagramPoint round() => DiagramPoint(
        x.roundToDouble(),
        y.roundToDouble(),
        original: original?.round(),
      );

  DiagramPoint withOriginal(DiagramPoint? orig) =>
      DiagramPoint(x, y, original: orig);

  double distanceTo(DiagramPoint other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'x': x,
        'y': y,
        if (original != null) 'original': original!.toJson(),
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiagramPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'DiagramPoint($x, $y)';
}
