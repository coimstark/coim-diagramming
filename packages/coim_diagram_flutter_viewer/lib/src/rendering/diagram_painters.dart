import 'dart:math' as math;
import 'dart:ui' as ui show PointMode;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../scene/diagram_scene.dart';
import '../scene/diagram_viewport.dart';
import '../scene/render_caches.dart';
import 'diagram_element_renderer.dart';
import 'diagram_theme.dart';

/// Layer 1: Background fill & adaptive viewport-aligned grid.
class DiagramBackgroundPainter extends CustomPainter {
  DiagramBackgroundPainter({required this.viewport, required this.theme})
    : super(repaint: viewport);

  final DiagramViewportController viewport;
  final DiagramThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.backgroundColor);

    if (theme.gridStyle == DiagramGridStyle.none || theme.gridSpacing <= 0) {
      return;
    }

    final zoom = viewport.zoom;
    var step = theme.gridSpacing;
    while (step * zoom < 12.0) {
      step *= 2.0;
    }

    final visible = viewport.visibleDiagramRect;
    final startX = (visible.left / step).floor() * step;
    final startY = (visible.top / step).floor() * step;
    final endX = visible.right + step;
    final endY = visible.bottom + step;

    final paint = Paint()
      ..color = theme.gridColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    if (theme.gridStyle == DiagramGridStyle.dots) {
      final dotRadius = zoom < 0.5 ? 0.9 : 1.15;
      final dotPaint = Paint()
        ..color = theme.gridColor
        ..strokeCap = StrokeCap.round
        ..strokeWidth = dotRadius * 2.0;
      final cols = math.max(1, ((endX - startX) / step).floor() + 1);
      final rows = math.max(1, ((endY - startY) / step).floor() + 1);
      final pts = Float32List(cols * rows * 2);
      var idx = 0;
      for (var gx = startX; gx <= endX && idx + 1 < pts.length; gx += step) {
        final sx = gx * zoom + viewport.pan.dx;
        for (var gy = startY; gy <= endY && idx + 1 < pts.length; gy += step) {
          pts[idx++] = sx;
          pts[idx++] = gy * zoom + viewport.pan.dy;
        }
      }
      if (idx >= 2) {
        canvas.drawRawPoints(
          ui.PointMode.points,
          idx == pts.length ? pts : Float32List.sublistView(pts, 0, idx),
          dotPaint,
        );
      }
    } else {
      for (var gx = startX; gx <= endX; gx += step) {
        final sx = gx * zoom + viewport.pan.dx;
        canvas.drawLine(Offset(sx, 0), Offset(sx, size.height), paint);
      }
      for (var gy = startY; gy <= endY; gy += step) {
        final sy = gy * zoom + viewport.pan.dy;
        canvas.drawLine(Offset(0, sy), Offset(size.width, sy), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DiagramBackgroundPainter oldDelegate) {
    return oldDelegate.theme != theme || oldDelegate.viewport != viewport;
  }
}

/// Layer 2: Retained diagram elements with SpatialIndex viewport culling and
/// 3-pass layered drawing (containers/shapes -> connections -> attached -> labels).
class DiagramScenePainter extends CustomPainter {
  DiagramScenePainter({
    required this.scene,
    required this.viewport,
    required this.rendererRegistry,
    required this.theme,
  }) : super(
         repaint: Listenable.merge(<Listenable>[scene.sceneRevision, viewport]),
       );

  final DiagramSceneController scene;
  final DiagramViewportController viewport;
  final DiagramRendererRegistry rendererRegistry;
  final DiagramThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final visible = viewport.visibleDiagramRect.expand(120);
    final elements = scene.queryVisible(visible);
    if (elements.isEmpty) return;

    final baseShapes = <DiagramShape>[];
    final attachedShapes = <DiagramShape>[];
    final connections = <DiagramConnection>[];
    final labels = <DiagramLabel>[];

    for (final el in elements) {
      if (el is DiagramLabel) {
        labels.add(el);
      } else if (el is DiagramShape) {
        if (el.host != null) {
          attachedShapes.add(el);
        } else {
          baseShapes.add(el);
        }
      } else if (el is DiagramConnection) {
        connections.add(el);
      }
    }

    canvas.save();
    canvas.translate(viewport.pan.dx, viewport.pan.dy);
    canvas.scale(viewport.zoom);

    final lod = resolveDiagramLod(viewport.zoom);
    final diagramCanvas = scene.diagramScene.canvas;
    final selection = scene.diagramScene.selection;

    DiagramPaintContext ctxFor(DiagramElement el) {
      return DiagramPaintContext(
        theme: theme,
        cache: scene.renderCache,
        lod: lod,
        zoom: viewport.zoom,
        markers: diagramCanvas.getMarkers(el),
        isSelected: selection.isSelected(el),
        isHovered: scene.hoveredElementId == el.id,
        canvas: diagramCanvas,
      );
    }

    for (final shape in baseShapes) {
      final ctx = ctxFor(shape);
      rendererRegistry.resolve(shape).paintShape(canvas, shape, ctx);
      paintMarkerOutline(canvas, shape, ctx);
    }

    for (final conn in connections) {
      final ctx = ctxFor(conn);
      rendererRegistry.resolve(conn).paintConnection(canvas, conn, ctx);
      paintConnectionMarker(canvas, conn, ctx);
    }

    for (final shape in attachedShapes) {
      final ctx = ctxFor(shape);
      rendererRegistry.resolve(shape).paintShape(canvas, shape, ctx);
      paintMarkerOutline(canvas, shape, ctx);
    }

    for (final label in labels) {
      final ctx = ctxFor(label);
      rendererRegistry.resolve(label).paintLabel(canvas, label, ctx);
    }

    canvas.restore();
  }

  /// Paints registered marker highlights (e.g. status/diff) around [shape].
  static void paintMarkerOutline(
    Canvas canvas,
    DiagramShape shape,
    DiagramPaintContext ctx,
  ) {
    for (final marker in ctx.markers) {
      final color = ctx.theme.markerColors[marker];
      if (color == null) continue;
      final rect = Rect.fromLTWH(
        shape.x,
        shape.y,
        shape.width,
        shape.height,
      ).inflate(3.5 / ctx.zoom.clamp(0.4, 2.0));
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(10)),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 / ctx.zoom.clamp(0.5, 2.0),
      );
      break;
    }
  }

  /// Paints registered marker highlights along [conn].
  static void paintConnectionMarker(
    Canvas canvas,
    DiagramConnection conn,
    DiagramPaintContext ctx,
  ) {
    if (conn.waypoints.length < 2) return;
    for (final marker in ctx.markers) {
      final color = ctx.theme.markerColors[marker];
      if (color == null) continue;
      final path = Path()
        ..moveTo(conn.waypoints.first.x, conn.waypoints.first.y);
      for (var i = 1; i < conn.waypoints.length; i++) {
        path.lineTo(conn.waypoints[i].x, conn.waypoints[i].y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0 / ctx.zoom.clamp(0.5, 2.0)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      break;
    }
  }

  @override
  bool shouldRepaint(covariant DiagramScenePainter oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.scene != scene ||
        oldDelegate.viewport != viewport ||
        oldDelegate.rendererRegistry != rendererRegistry;
  }
}

/// Lightweight Layer 3 painter for read-only viewers displaying only hover and
/// selection outlines (zero editing handles, drag ghosts, or tool overlays).
class DiagramViewerSelectionPainter extends CustomPainter {
  DiagramViewerSelectionPainter({
    required this.scene,
    required this.viewport,
    required this.theme,
  }) : super(
         repaint: Listenable.merge(<Listenable>[
           scene.interactionRevision,
           scene.sceneRevision,
           viewport,
         ]),
       );

  final DiagramSceneController scene;
  final DiagramViewportController viewport;
  final DiagramThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final hoveredId = scene.hoveredElementId;
    if (hoveredId != null) {
      final el = scene.diagramScene.elementRegistry.get(hoveredId);
      if (el != null && !scene.diagramScene.selection.isSelected(el)) {
        drawDiagramElementOutline(
          canvas,
          viewport,
          el,
          theme.hoverColor,
          strokeWidth: 1.5,
        );
      }
    }

    for (final el in scene.diagramScene.selection.selectedElements) {
      drawDiagramElementOutline(
        canvas,
        viewport,
        el,
        theme.selectionColor,
        strokeWidth: 2.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant DiagramViewerSelectionPainter oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.scene != scene ||
        oldDelegate.viewport != viewport;
  }
}

/// Shared outline helper used by both viewer and editor interaction painters.
void drawDiagramElementOutline(
  Canvas canvas,
  DiagramViewportController viewport,
  DiagramElement el,
  Color color, {
  required double strokeWidth,
}) {
  if (el is DiagramConnection) {
    if (el.waypoints.length < 2) return;
    final path = Path();
    final p0 = viewport.diagramToScreen(el.waypoints.first);
    path.moveTo(p0.dx, p0.dy);
    for (var i = 1; i < el.waypoints.length; i++) {
      final p = viewport.diagramToScreen(el.waypoints[i]);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..strokeWidth = strokeWidth + 3.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    return;
  }

  final screenRect = viewport.diagramRectToScreen(el.bounds).inflate(4);
  canvas.drawRRect(
    RRect.fromRectAndRadius(screenRect, const Radius.circular(6)),
    Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke,
  );
}

/// Screen coordinates for all 8 [ResizeHandle] anchors around [rect].
Map<ResizeHandle, Offset> resizeHandleScreenPositions(Rect rect) {
  final cx = rect.left + rect.width / 2;
  final cy = rect.top + rect.height / 2;
  return <ResizeHandle, Offset>{
    ResizeHandle.topLeft: Offset(rect.left, rect.top),
    ResizeHandle.top: Offset(cx, rect.top),
    ResizeHandle.topRight: Offset(rect.right, rect.top),
    ResizeHandle.right: Offset(rect.right, cy),
    ResizeHandle.bottomRight: Offset(rect.right, rect.bottom),
    ResizeHandle.bottom: Offset(cx, rect.bottom),
    ResizeHandle.bottomLeft: Offset(rect.left, rect.bottom),
    ResizeHandle.left: Offset(rect.left, cy),
  };
}

/// Distance from [p] to line segment `[a, b]`.
double distanceToSegment(Offset p, Offset a, Offset b) {
  final dx = b.dx - a.dx;
  final dy = b.dy - a.dy;
  final lenSq = dx * dx + dy * dy;
  if (lenSq <= 0.0001) return (p - a).distance;
  final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / lenSq).clamp(0.0, 1.0);
  final proj = Offset(a.dx + t * dx, a.dy + t * dy);
  return (p - proj).distance;
}

double minDistanceToPolyline(Offset p, List<Offset> points) {
  if (points.length < 2) return double.infinity;
  var best = double.infinity;
  for (var i = 0; i < points.length - 1; i++) {
    best = math.min(best, distanceToSegment(p, points[i], points[i + 1]));
  }
  return best;
}
