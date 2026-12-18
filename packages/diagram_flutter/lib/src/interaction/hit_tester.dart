import 'dart:math' as math;

import 'package:diagram_core/diagram_core.dart';
import 'package:flutter/rendering.dart';

import '../rendering/diagram_painters.dart';
import '../scene/diagram_scene.dart';
import '../scene/diagram_viewport.dart';

/// Kind of zoom-independent interaction handle hit by pointer.
enum HandleHitKind {
  resize,
  waypoint,
  waypointMidpoint,
}

/// Resolved handle hit descriptor.
final class DiagramHandleHit {
  const DiagramHandleHit({
    required this.kind,
    required this.element,
    required this.screenPos,
    this.resizeHandle,
    this.waypointIndex,
  });

  final HandleHitKind kind;
  final DiagramElement element;
  final Offset screenPos;
  final ResizeHandle? resizeHandle;
  final int? waypointIndex;
}

/// SpatialIndex-accelerated element and zoom-independent handle hit tester.
class DiagramHitTester {
  const DiagramHitTester({
    required this.scene,
    required this.viewport,
  });

  final DiagramSceneController scene;
  final DiagramViewportController viewport;

  DiagramHandleHit? hitTestHandle(
    Offset screenPos, {
    required bool isTouch,
    bool Function(DiagramShape shape)? canResizePredicate,
  }) {
    final selected = scene.diagram.selection.selectedElements;
    if (selected.length != 1) return null;

    final target = selected.first;
    final hitRadius = isTouch ? 24.0 : 11.0;

    if (target is DiagramShape &&
        !target.isRoot &&
        target is! DiagramLabel &&
        (canResizePredicate?.call(target) ?? true)) {
      final screenRect = viewport.diagramRectToScreen(target.bounds);
      final positions =
          DiagramInteractionPainter.resizeHandleScreenPositions(screenRect);
      ResizeHandle? bestHandle;
      Offset? bestPos;
      var bestDist = hitRadius;
      for (final entry in positions.entries) {
        final dist = (entry.value - screenPos).distance;
        if (dist <= bestDist) {
          bestDist = dist;
          bestHandle = entry.key;
          bestPos = entry.value;
        }
      }
      if (bestHandle != null && bestPos != null) {
        return DiagramHandleHit(
          kind: HandleHitKind.resize,
          element: target,
          screenPos: bestPos,
          resizeHandle: bestHandle,
        );
      }
    } else if (target is DiagramConnection && target.waypoints.length >= 2) {
      final screenPts = target.waypoints.map(viewport.diagramToScreen).toList();
      for (var i = 0; i < screenPts.length; i++) {
        if ((screenPts[i] - screenPos).distance <= hitRadius) {
          return DiagramHandleHit(
            kind: HandleHitKind.waypoint,
            element: target,
            screenPos: screenPts[i],
            waypointIndex: i,
          );
        }
      }
      for (var i = 0; i < screenPts.length - 1; i++) {
        final a = screenPts[i];
        final b = screenPts[i + 1];
        if ((b - a).distance < 28.0) continue;
        final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
        if ((mid - screenPos).distance <= hitRadius) {
          return DiagramHandleHit(
            kind: HandleHitKind.waypointMidpoint,
            element: target,
            screenPos: mid,
            waypointIndex: i + 1,
          );
        }
      }
    }

    return null;
  }

  /// Resolves the topmost interactive element at [screenPos].
  ///
  /// Precedence matches `diagram-js`: `DiagramLabel` > `DiagramConnection`
  /// > leaf/innermost `DiagramShape` > enclosing container `DiagramShape`.
  DiagramElement? hitTestElement(
    Offset screenPos, {
    required bool isTouch,
    Set<String> excludeIds = const <String>{},
  }) {
    final screenTolerance = isTouch ? 20.0 : 10.0;
    final diagramTol = math.max(4.0, screenTolerance / viewport.zoom);
    final diagramPt = viewport.screenToDiagram(screenPos);
    final candidates = scene.queryVisible(
      DiagramRect(
        diagramPt.x - diagramTol,
        diagramPt.y - diagramTol,
        diagramTol * 2,
        diagramTol * 2,
      ),
    );

    if (candidates.isEmpty) return null;

    // Reverse scan respects paint z-order (front-to-back within each pass):
    // 1. Labels
    for (var i = candidates.length - 1; i >= 0; i--) {
      final el = candidates[i];
      if (excludeIds.contains(el.id) || el is! DiagramLabel) continue;
      if (el.bounds.expand(diagramTol * 0.4).containsPoint(diagramPt)) {
        return el;
      }
    }

    // 2. Connections
    DiagramConnection? bestConn;
    var bestConnDist = screenTolerance;
    for (var i = candidates.length - 1; i >= 0; i--) {
      final el = candidates[i];
      if (excludeIds.contains(el.id) || el is! DiagramConnection) continue;
      final screenWps = el.waypoints.map(viewport.diagramToScreen).toList();
      final d = minDistanceToPolyline(screenPos, screenWps);
      if (d <= bestConnDist) {
        bestConnDist = d;
        bestConn = el;
      }
    }
    if (bestConn != null) return bestConn;

    // 3. Shapes (frontmost leaf/attached shape before container ancestors)
    for (var i = candidates.length - 1; i >= 0; i--) {
      final el = candidates[i];
      if (excludeIds.contains(el.id) ||
          el is! DiagramShape ||
          el is DiagramLabel ||
          el.isRoot) {
        continue;
      }
      final pad = el.host != null ? diagramTol * 0.5 : 2.0 / viewport.zoom;
      if (el.bounds.expand(pad).containsPoint(diagramPt)) {
        return el;
      }
    }

    return null;
  }
}
