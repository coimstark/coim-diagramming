import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'manhattan_layout.dart';

/// Base connection layouter contract matching `diagram-js/lib/layout/BaseLayouter`.
abstract class BaseLayouter {
  List<DiagramPoint> layoutConnection(
    DiagramConnection connection, {
    DiagramElement? source,
    DiagramElement? target,
    DiagramPoint? connectionStart,
    DiagramPoint? connectionEnd,
    List<DiagramPoint>? waypoints,
    List<String> preferredLayouts = const <String>[],
    String? preserveDocking,
  });
}

/// Orthogonal Manhattan connection layouter.
class ManhattanLayouter extends BaseLayouter {
  @override
  List<DiagramPoint> layoutConnection(
    DiagramConnection connection, {
    DiagramElement? source,
    DiagramElement? target,
    DiagramPoint? connectionStart,
    DiagramPoint? connectionEnd,
    List<DiagramPoint>? waypoints,
    List<String> preferredLayouts = const <String>[],
    String? preserveDocking,
  }) {
    final src = source ?? connection.source;
    final tgt = target ?? connection.target;
    if (src == null || tgt == null) {
      return List<DiagramPoint>.of(waypoints ?? connection.waypoints);
    }

    final existingWaypoints = waypoints ?? connection.waypoints;
    final start =
        connectionStart ??
        (existingWaypoints.isNotEmpty
            ? (existingWaypoints.first.original ?? existingWaypoints.first)
            : src.mid);
    final end =
        connectionEnd ??
        (existingWaypoints.isNotEmpty
            ? (existingWaypoints.last.original ?? existingWaypoints.last)
            : tgt.mid);

    if (existingWaypoints.isEmpty) {
      return connectRectangles(
        src.bounds,
        tgt.bounds,
        start: start,
        end: end,
        preferredLayouts: preferredLayouts,
      );
    }

    return repairConnection(
      src.bounds,
      tgt.bounds,
      start: start,
      end: end,
      waypoints: existingWaypoints,
      preferredLayouts: preferredLayouts,
      preserveDocking: preserveDocking,
      connectionStart: connectionStart != null,
      connectionEnd: connectionEnd != null,
    );
  }
}
