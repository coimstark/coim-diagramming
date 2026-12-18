import '../geometry/geometry.dart';
import '../geometry/point.dart';
import '../geometry/rect.dart';

const double _minSegmentLength = 20.0;
const double _pointOrientationPadding = 5.0;
const double _intersectionThreshold = 20.0;

const Map<String, double> _orientationThreshold = <String, double>{
  'h:h': 20,
  'v:v': 20,
  'h:v': -10,
  'v:h': -10,
};

final RegExp _validDirectionsRe =
    RegExp(r'^(h|v|t|r|b|l):(h|v|t|r|b|l)$');
final RegExp _explicitDirectionsRe = RegExp(r'[trbl]');

bool _isValidDirections(String? directions) =>
    directions != null && _validDirectionsRe.hasMatch(directions);

bool _isExplicitDirections(String? directions) =>
    directions != null && _explicitDirectionsRe.hasMatch(directions);

String _invertDirections(String directions) {
  final parts = directions.split(':');
  return '${parts[1]}:${parts[0]}';
}

bool _needsTurn(RelativeOrientation orientation, String startDirection) {
  final label = orientation.label;
  return switch (startDirection) {
    't' => !label.contains('top'),
    'r' => !label.contains('right'),
    'b' => !label.contains('bottom'),
    'l' => !label.contains('left'),
    'h' || 'v' => false,
    _ => true,
  };
}

bool _canLayoutStraight(
  String direction,
  RelativeOrientation targetOrientation,
) {
  final label = targetOrientation.label;
  return switch (direction) {
    't' => label.contains('top'),
    'r' => label.contains('right'),
    'b' => label.contains('bottom'),
    'l' => label.contains('left'),
    'h' => label.contains('left') || label.contains('right'),
    'v' => label.contains('top') || label.contains('bottom'),
    _ => false,
  };
}

({
  List<DiagramPoint> waypoints,
  String directions,
  bool turnNextDirections,
}) _getSegmentBendpoints(
  DiagramPoint a,
  DiagramPoint b,
  String directions,
) {
  final orientation = getOrientation(
    DiagramRect(b.x, b.y, 0, 0),
    DiagramRect(a.x, a.y, 0, 0),
    paddingX: _pointOrientationPadding,
    paddingY: _pointOrientationPadding,
  );
  final startDirection = directions.split(':')[0];
  final xmid = ((b.x - a.x) / 2 + a.x).roundToDouble();
  final ymid = ((b.y - a.y) / 2 + a.y).roundToDouble();

  final layoutStraight = _canLayoutStraight(startDirection, orientation);
  final layoutHorizontal =
      startDirection == 'h' || startDirection == 'r' || startDirection == 'l';
  var turnNextDirections = false;

  late final DiagramPoint segmentEnd;
  late final String segmentDirections;

  if (layoutStraight) {
    segmentEnd =
        layoutHorizontal ? DiagramPoint(xmid, a.y) : DiagramPoint(a.x, ymid);
    segmentDirections = layoutHorizontal ? 'h:h' : 'v:v';
  } else {
    final layoutTurn = _needsTurn(orientation, startDirection);
    segmentDirections = layoutHorizontal ? 'h:v' : 'v:h';

    if (layoutTurn) {
      if (layoutHorizontal) {
        turnNextDirections = ymid == a.y;
        segmentEnd = DiagramPoint(
          a.x + _minSegmentLength * (startDirection == 'l' ? -1 : 1),
          turnNextDirections ? ymid + _minSegmentLength : ymid,
        );
      } else {
        turnNextDirections = xmid == a.x;
        segmentEnd = DiagramPoint(
          turnNextDirections ? xmid + _minSegmentLength : xmid,
          a.y + _minSegmentLength * (startDirection == 't' ? -1 : 1),
        );
      }
    } else {
      segmentEnd = DiagramPoint(xmid, ymid);
    }
  }

  return (
    waypoints: <DiagramPoint>[
      ...getManhattanBendpoints(a, segmentEnd, segmentDirections),
      segmentEnd,
    ],
    directions: segmentDirections,
    turnNextDirections: turnNextDirections,
  );
}

({
  List<DiagramPoint> waypoints,
  String directions,
  bool turnNextDirections,
}) _getStartSegment(DiagramPoint a, DiagramPoint b, String directions) =>
    _getSegmentBendpoints(a, b, directions);

({
  List<DiagramPoint> waypoints,
  String directions,
  bool turnNextDirections,
}) _getEndSegment(DiagramPoint a, DiagramPoint b, String directions) {
  final inverted = _getSegmentBendpoints(b, a, _invertDirections(directions));
  return (
    waypoints: inverted.waypoints.reversed.toList(),
    directions: _invertDirections(inverted.directions),
    turnNextDirections: inverted.turnNextDirections,
  );
}

List<DiagramPoint> _getMidSegment(
  ({
    List<DiagramPoint> waypoints,
    String directions,
    bool turnNextDirections,
  }) startSeg,
  ({
    List<DiagramPoint> waypoints,
    String directions,
    bool turnNextDirections,
  }) endSeg,
) {
  var startDir = startSeg.directions.split(':')[1];
  var endDir = endSeg.directions.split(':')[0];

  if (startSeg.turnNextDirections) {
    startDir = startDir == 'h' ? 'v' : 'h';
  }
  if (endSeg.turnNextDirections) {
    endDir = endDir == 'h' ? 'v' : 'h';
  }

  return getManhattanBendpoints(
    startSeg.waypoints.last,
    endSeg.waypoints.first,
    '$startDir:$endDir',
  );
}

List<DiagramPoint> _getSimpleBendpoints(
  DiagramPoint a,
  DiagramPoint b,
  String directions,
) {
  final xmid = ((b.x - a.x) / 2 + a.x).roundToDouble();
  final ymid = ((b.y - a.y) / 2 + a.y).roundToDouble();

  return switch (directions) {
    'h:v' => <DiagramPoint>[DiagramPoint(b.x, a.y)],
    'v:h' => <DiagramPoint>[DiagramPoint(a.x, b.y)],
    'h:h' => <DiagramPoint>[
        DiagramPoint(xmid, a.y),
        DiagramPoint(xmid, b.y),
      ],
    'v:v' => <DiagramPoint>[
        DiagramPoint(a.x, ymid),
        DiagramPoint(b.x, ymid),
      ],
    _ => throw ArgumentError(
        'Invalid directions <$directions>: expected [hv]:[hv].',
      ),
  };
}

/// Computes orthogonal bendpoints between [a] and [b] for [directions]
/// (e.g. `'h:h'`, `'v:h'`, `'r:l'`, `'t:b'`).
List<DiagramPoint> getManhattanBendpoints(
  DiagramPoint a,
  DiagramPoint b, [
  String directions = 'h:h',
]) {
  if (!_isValidDirections(directions)) {
    throw ArgumentError(
      'Unknown directions <$directions>: must be <start>:<end> in {h,v,t,r,b,l}.',
    );
  }

  if (_isExplicitDirections(directions)) {
    final startSeg = _getStartSegment(a, b, directions);
    final endSeg = _getEndSegment(a, b, directions);
    final midWaypoints = _getMidSegment(startSeg, endSeg);
    return <DiagramPoint>[
      ...startSeg.waypoints,
      ...midWaypoints,
      ...endSeg.waypoints,
    ];
  }

  return _getSimpleBendpoints(a, b, directions);
}

/// Connects two points [a] and [b] orthogonally and removes redundant
/// collinear waypoints.
List<DiagramPoint> connectPoints(
  DiagramPoint a,
  DiagramPoint b, [
  String directions = 'h:h',
]) {
  final points = <DiagramPoint>[
    a,
    ...getManhattanBendpoints(a, b, directions),
    b,
  ];
  return withoutRedundantPoints(points);
}

/// Returns the Manhattan directions string for [orientation] and
/// [defaultLayout].
String getManhattanDirections(
  RelativeOrientation orientation,
  String defaultLayout,
) {
  if (_isExplicitDirections(defaultLayout)) {
    return defaultLayout;
  }
  return switch (orientation) {
    RelativeOrientation.intersect => 't:t',
    RelativeOrientation.top || RelativeOrientation.bottom => 'v:v',
    RelativeOrientation.left || RelativeOrientation.right => 'h:h',
    _ => defaultLayout,
  };
}

DiagramPoint _getDockingPoint(
  DiagramPoint point,
  DiagramRect rectangle,
  String dockingDirection,
  RelativeOrientation targetOrientation,
) {
  var dir = dockingDirection;
  if (dir == 'h') {
    dir = targetOrientation.label.contains('left') ? 'l' : 'r';
  }
  if (dir == 'v') {
    dir = targetOrientation.label.contains('top') ? 't' : 'b';
  }

  return switch (dir) {
    't' => DiagramPoint(point.x, rectangle.y, original: point),
    'r' => DiagramPoint(rectangle.right, point.y, original: point),
    'b' => DiagramPoint(point.x, rectangle.bottom, original: point),
    'l' => DiagramPoint(rectangle.x, point.y, original: point),
    _ => throw ArgumentError('Unexpected dockingDirection <$dir>.'),
  };
}

/// Connects [source] and [target] rectangles orthogonally using
/// `diagram-js/lib/layout/ManhattanLayout.js#connectRectangles`.
List<DiagramPoint> connectRectangles(
  DiagramRect source,
  DiagramRect target, {
  DiagramPoint? start,
  DiagramPoint? end,
  List<String> preferredLayouts = const <String>[],
}) {
  final preferredLayout = preferredLayouts
      .where((l) => l != 'straight')
      .firstOrNull ??
      'h:h';

  final threshold = _orientationThreshold[preferredLayout] ?? 0;
  final orientation = getOrientation(
    source,
    target,
    paddingX: threshold,
    paddingY: threshold,
  );

  final s = start ?? source.mid;
  final e = end ?? target.mid;

  // Non-degenerate self-loop when source and target share identical bounds.
  if (source == target ||
      (orientation == RelativeOrientation.intersect &&
          source.intersects(target) &&
          pointDistance(source.mid, target.mid) < 1.0)) {
    const loopMargin = _minSegmentLength;
    final startDock = DiagramPoint(source.right, source.mid.y, original: s)
        .round();
    final p1 = DiagramPoint(source.right + loopMargin, startDock.y).round();
    final p2 = DiagramPoint(source.right + loopMargin, source.top - loopMargin)
        .round();
    final p3 = DiagramPoint(source.mid.x, source.top - loopMargin).round();
    final endDock = DiagramPoint(source.mid.x, source.top, original: e).round();
    return withoutRedundantPoints(<DiagramPoint>[startDock, p1, p2, p3, endDock]);
  }

  final directions = getManhattanDirections(orientation, preferredLayout);
  final split = directions.split(':');

  final startDocking = _getDockingPoint(
    s,
    source,
    split[0],
    orientation.inverted,
  );
  final endDocking = _getDockingPoint(
    e,
    target,
    split[1],
    orientation,
  );

  return connectPoints(startDocking, endDocking, directions);
}

/// Repairs an existing orthogonal connection between [source] and [target]
/// when one endpoint or shape moved/resized.
List<DiagramPoint> repairConnection(
  DiagramRect source,
  DiagramRect target, {
  DiagramPoint? start,
  DiagramPoint? end,
  List<DiagramPoint> waypoints = const <DiagramPoint>[],
  List<String> preferredLayouts = const <String>[],
  String? preserveDocking,
  bool connectionStart = false,
  bool connectionEnd = false,
}) {
  final s = start ?? source.mid;
  final e = end ?? target.mid;
  final preferStraight = preferredLayouts.contains('straight');

  if (preferStraight) {
    final straight = _tryLayoutStraight(
      source,
      target,
      s,
      e,
      preserveDocking: preserveDocking,
    );
    if (straight != null) return straight;
  }

  if (connectionEnd) {
    final repaired = _tryRepairConnectionEnd(target, source, e, waypoints);
    if (repaired != null) return repaired;
  }

  if (connectionStart) {
    final repaired = _tryRepairConnectionStart(source, target, s, waypoints);
    if (repaired != null) return repaired;
  }

  if (!connectionStart && !connectionEnd && waypoints.isNotEmpty) {
    return List<DiagramPoint>.of(waypoints);
  }

  return connectRectangles(
    source,
    target,
    start: s,
    end: e,
    preferredLayouts: preferredLayouts,
  );
}

List<DiagramPoint>? _tryLayoutStraight(
  DiagramRect source,
  DiagramRect target,
  DiagramPoint start,
  DiagramPoint end, {
  String? preserveDocking,
}) {
  final orientation = getOrientation(source, target);
  if (orientation != RelativeOrientation.top &&
      orientation != RelativeOrientation.bottom &&
      orientation != RelativeOrientation.left &&
      orientation != RelativeOrientation.right) {
    return null;
  }

  final isVertical = orientation == RelativeOrientation.top ||
      orientation == RelativeOrientation.bottom;

  if (preserveDocking == 'target') {
    final inRange = isVertical
        ? (end.x >= source.left && end.x <= source.right)
        : (end.y >= source.top && end.y <= source.bottom);
    if (!inRange) return null;

    final adjustedStart = isVertical
        ? DiagramPoint(end.x, start.y, original: DiagramPoint(end.x, start.y))
        : DiagramPoint(start.x, end.y, original: DiagramPoint(start.x, end.y));
    return <DiagramPoint>[adjustedStart, end];
  } else {
    final inRange = isVertical
        ? (start.x >= target.left && start.x <= target.right)
        : (start.y >= target.top && start.y <= target.bottom);
    if (!inRange) return null;

    final adjustedEnd = isVertical
        ? DiagramPoint(start.x, end.y, original: DiagramPoint(start.x, end.y))
        : DiagramPoint(end.x, start.y, original: DiagramPoint(end.x, start.y));
    return <DiagramPoint>[start, adjustedEnd];
  }
}

List<DiagramPoint>? _tryRepairConnectionStart(
  DiagramRect moved,
  DiagramRect other,
  DiagramPoint newDocking,
  List<DiagramPoint> points,
) =>
    _tryRepairConnectionSide(moved, other, newDocking, points);

List<DiagramPoint>? _tryRepairConnectionEnd(
  DiagramRect moved,
  DiagramRect other,
  DiagramPoint newDocking,
  List<DiagramPoint> points,
) {
  final reversed = _tryRepairConnectionSide(
    moved,
    other,
    newDocking,
    points.reversed.toList(),
  );
  return reversed?.reversed.toList();
}

List<DiagramPoint>? _tryRepairConnectionSide(
  DiagramRect moved,
  DiagramRect other,
  DiagramPoint newDocking,
  List<DiagramPoint> points,
) {
  bool needsRelayout(List<DiagramPoint> pts) {
    if (pts.length < 3) return true;
    if (pts.length > 4) return false;
    for (var i = 1; i < pts.length; i++) {
      if (pointDistance(pts[i], pts[i - 1]) < 3) return true;
    }
    return false;
  }

  DiagramPoint repairBendpoint(
    DiagramPoint candidate,
    DiagramPoint oldPeer,
    DiagramPoint newPeer,
  ) {
    final alignment = pointsAligned(<DiagramPoint>[oldPeer, candidate]);
    return switch (alignment) {
      PointAlignment.vertical => DiagramPoint(newPeer.x, candidate.y),
      PointAlignment.horizontal => DiagramPoint(candidate.x, newPeer.y),
      null => DiagramPoint(candidate.x, candidate.y),
    };
  }

  List<DiagramPoint> removeOverlapping(
    List<DiagramPoint> pts,
    DiagramRect a,
    DiagramRect b,
  ) {
    for (var i = pts.length - 2; i > 0; i--) {
      if (pointInRect(pts[i], a, _intersectionThreshold) ||
          pointInRect(pts[i], b, _intersectionThreshold)) {
        return pts.sublist(i);
      }
    }
    return pts;
  }

  if (needsRelayout(points)) return null;

  final oldDocking = points.first;
  var newPoints = List<DiagramPoint>.of(points);
  newPoints[0] = newDocking;
  newPoints[1] = repairBendpoint(newPoints[1], oldDocking, newDocking);

  final sliced = removeOverlapping(newPoints, moved, other);
  if (!identical(sliced, newPoints)) {
    final nested = _tryRepairConnectionSide(moved, other, newDocking, sliced);
    if (nested == null) return null;
    newPoints = nested;
  }

  if (pointsAligned(newPoints) != null) return null;
  return newPoints;
}

/// Filters redundant collinear intermediate waypoints from [waypoints].
List<DiagramPoint> withoutRedundantPoints(List<DiagramPoint> waypoints) {
  final result = <DiagramPoint>[];
  for (var i = 0; i < waypoints.length; i++) {
    final p = waypoints[i];
    final previous = result.isNotEmpty ? result.last : null;
    final next = i + 1 < waypoints.length ? waypoints[i + 1] : null;
    if (!pointsOnLine(previous, next, p, 0)) {
      result.add(p);
    }
  }
  return result;
}
