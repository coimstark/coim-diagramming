import '../geometry/geometry.dart';
import '../geometry/point.dart';
import '../model/diagram_element.dart';

/// Geometric outline kind of a diagram shape used by [GeometricConnectionDocking].
enum ShapeOutlineKind {
  rectangle,
  roundedRectangle,
  circle,
  diamond,
  polygon,
}

/// Shape boundary geometry descriptor used for pure-Dart connection cropping.
final class ShapeOutlineDescriptor {
  const ShapeOutlineDescriptor.rectangle()
      : kind = ShapeOutlineKind.rectangle,
        borderRadius = 0,
        polygon = const <DiagramPoint>[];

  const ShapeOutlineDescriptor.roundedRectangle([this.borderRadius = 10])
      : kind = ShapeOutlineKind.roundedRectangle,
        polygon = const <DiagramPoint>[];

  const ShapeOutlineDescriptor.circle()
      : kind = ShapeOutlineKind.circle,
        borderRadius = 0,
        polygon = const <DiagramPoint>[];

  const ShapeOutlineDescriptor.diamond()
      : kind = ShapeOutlineKind.diamond,
        borderRadius = 0,
        polygon = const <DiagramPoint>[];

  const ShapeOutlineDescriptor.polygon(this.polygon)
      : kind = ShapeOutlineKind.polygon,
        borderRadius = 0;

  final ShapeOutlineKind kind;
  final double borderRadius;
  final List<DiagramPoint> polygon;
}

/// Resolves the geometric boundary shape of a [DiagramElement] (overridden by
/// `bpmn_modeler` for events, gateways, tasks, data objects, etc.).
typedef ShapeOutlineResolver = ShapeOutlineDescriptor Function(
  DiagramElement element,
);

/// Computed docking point and waypoint index for one end of a connection.
final class DockingResult {
  const DockingResult({
    required this.point,
    required this.actual,
    required this.idx,
  });

  final DiagramPoint point;
  final DiagramPoint actual;
  final int idx;

  DiagramPoint toWaypoint() => actual.withOriginal(point.original ?? point);
}

/// Contract for cropping connection endpoints onto shape boundaries.
abstract class ConnectionDocking {
  List<DiagramPoint> getCroppedWaypoints(
    DiagramConnection connection, {
    DiagramElement? source,
    DiagramElement? target,
  });

  DockingResult getDockingPoint(
    DiagramConnection connection,
    DiagramElement shape, {
    bool dockStart = false,
  });
}

/// Pure-Dart replacement for `diagram-js`'s `CroppingConnectionDocking` that
/// computes exact segment intersections against shape geometry without SVG DOM.
class GeometricConnectionDocking extends ConnectionDocking {
  GeometricConnectionDocking({ShapeOutlineResolver? outlineResolver})
      : _outlineResolver =
            outlineResolver ?? ((_) => const ShapeOutlineDescriptor.rectangle());

  ShapeOutlineResolver _outlineResolver;

  set outlineResolver(ShapeOutlineResolver resolver) {
    _outlineResolver = resolver;
  }

  @override
  List<DiagramPoint> getCroppedWaypoints(
    DiagramConnection connection, {
    DiagramElement? source,
    DiagramElement? target,
  }) {
    final src = source ?? connection.source;
    final tgt = target ?? connection.target;
    final waypoints = connection.waypoints;
    if (waypoints.isEmpty) return const <DiagramPoint>[];
    if (src == null || tgt == null) {
      return List<DiagramPoint>.of(waypoints);
    }

    final sourceDocking = getDockingPoint(connection, src, dockStart: true);
    final targetDocking = getDockingPoint(connection, tgt, dockStart: false);

    // `sourceDocking.idx` is the waypoint right after the cropped start segment
    // (`segIdx`), or `0` if uncropped; `targetDocking.idx` is the waypoint right
    // after the entry segment (`segIdx`), or `waypoints.length - 1`.
    // Keep strictly interior waypoints between `sourceDocking.idx` (inclusive if
    // strictly inside segment) and `targetDocking.idx`.
    final middleStart = sourceDocking.idx;
    final middleEnd = targetDocking.idx;
    final middle = middleStart < middleEnd
        ? waypoints.sublist(middleStart, middleEnd)
        : <DiagramPoint>[];

    final rawResult = <DiagramPoint>[
      sourceDocking.toWaypoint(),
      ...middle,
      targetDocking.toWaypoint(),
    ];
    // Deduplicate adjacent identical rounded points while preserving >= 2 pts.
    final compact = <DiagramPoint>[rawResult.first];
    for (var i = 1; i < rawResult.length; i++) {
      final pt = rawResult[i];
      if (pt != compact.last || i == rawResult.length - 1) {
        compact.add(pt);
      }
    }
    if (compact.length < 2 && rawResult.length >= 2) {
      return <DiagramPoint>[rawResult.first, rawResult.last];
    }
    return compact;
  }

  @override
  DockingResult getDockingPoint(
    DiagramConnection connection,
    DiagramElement shape, {
    bool dockStart = false,
  }) {
    final waypoints = connection.waypoints;
    if (waypoints.isEmpty) {
      final mid = shape.mid;
      return DockingResult(point: mid, actual: mid, idx: 0);
    }

    final dockingIdx = dockStart ? 0 : waypoints.length - 1;
    final dockingPoint = waypoints[dockingIdx];
    final hit = _getIntersection(shape, waypoints, dockStart);

    if (hit == null) {
      return DockingResult(
        point: dockingPoint,
        actual: dockingPoint,
        idx: dockStart ? 1 : waypoints.length - 1,
      );
    }

    return DockingResult(
      point: dockingPoint,
      actual: hit.point,
      // Keep exterior interior waypoints strictly past source `segIdx` and
      // strictly before target `segIdx`.
      idx: hit.segIdx,
    );
  }

  ({DiagramPoint point, int segIdx})? _getIntersection(
    DiagramElement shape,
    List<DiagramPoint> waypoints,
    bool dockStart,
  ) {
    if (waypoints.length < 2) return null;
    final outline = _outlineResolver(shape);
    final rect = shape.bounds;
    final hits = <({DiagramPoint point, double pathOrder, int segIdx})>[];
    var accumulated = 0.0;

    for (var i = 1; i < waypoints.length; i++) {
      final a = waypoints[i - 1];
      final b = waypoints[i];
      final segHits = switch (outline.kind) {
        ShapeOutlineKind.rectangle => intersectSegmentWithRect(a, b, rect),
        ShapeOutlineKind.roundedRectangle =>
          intersectSegmentWithRoundedRect(a, b, rect, outline.borderRadius),
        ShapeOutlineKind.circle => intersectSegmentWithCircle(a, b, rect),
        ShapeOutlineKind.diamond => intersectSegmentWithDiamond(a, b, rect),
        ShapeOutlineKind.polygon =>
          intersectSegmentWithPolygon(a, b, outline.polygon),
      };
      for (final hit in segHits) {
        final order = accumulated + pointDistance(a, hit);
        if (hits.every((h) => pointDistance(h.point, hit) >= 1.0)) {
          hits.add((point: hit, pathOrder: order, segIdx: i));
        }
      }
      accumulated += pointDistance(a, b);
    }

    if (hits.isEmpty) return null;
    hits.sort((x, y) => x.pathOrder.compareTo(y.pathOrder));
    final chosen = dockStart
        ? (hits.firstWhere(
            (h) => h.segIdx == 1,
            orElse: () => hits.first,
          ))
        : (hits.lastWhere(
            (h) => h.segIdx == waypoints.length - 1,
            orElse: () => hits.last,
          ));
    return (point: chosen.point.round(), segIdx: chosen.segIdx);
  }
}
