import 'dart:math' as math;
import 'dart:ui' as ui show PointMode;

import 'package:diagram_core/diagram_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../scene/diagram_scene.dart';
import '../scene/diagram_viewport.dart';
import '../scene/render_caches.dart';
import 'diagram_element_renderer.dart';
import 'diagram_theme.dart';

/// Layer 1: Background fill & adaptive viewport-aligned grid.
class DiagramBackgroundPainter extends CustomPainter {
  DiagramBackgroundPainter({
    required this.viewport,
    required this.theme,
  }) : super(repaint: viewport);

  final DiagramViewportController viewport;
  final DiagramThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = theme.backgroundColor,
    );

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
/// 3-pass layered drawing (containers/shapes -> connections -> labels).
class DiagramScenePainter extends CustomPainter {
  DiagramScenePainter({
    required this.scene,
    required this.viewport,
    required this.rendererRegistry,
    required this.theme,
  }) : super(repaint: Listenable.merge(<Listenable>[scene.sceneRevision, viewport]));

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
    final diagramCanvas = scene.diagram.canvas;
    final selection = scene.diagram.selection;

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
      final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height)
          .inflate(3.5 / ctx.zoom.clamp(0.4, 2.0));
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

/// Layer 3: Hover/selection outlines, zoom-independent handles, drag/resize/
/// connect/lasso/space previews, and snap guides painted in logical screen pixels.
class DiagramInteractionPainter extends CustomPainter {
  DiagramInteractionPainter({
    required this.scene,
    required this.viewport,
    required this.theme,
    this.canResizePredicate,
    this.readOnly = false,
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
  final bool Function(DiagramShape shape)? canResizePredicate;
  final bool readOnly;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Hover outline
    final hoveredId = scene.hoveredElementId;
    if (hoveredId != null) {
      final el = scene.diagram.elementRegistry.get(hoveredId);
      if (el != null && !scene.diagram.selection.isSelected(el)) {
        _drawElementOutline(canvas, el, theme.hoverColor, strokeWidth: 1.5);
      }
    }

    // 2. Selection outlines + zoom-independent handles
    final selected = scene.diagram.selection.selectedElements;
    for (final el in selected) {
      _drawElementOutline(canvas, el, theme.selectionColor, strokeWidth: 2.0);
    }

    if (!readOnly && selected.length == 1) {
      final single = selected.first;
      if (single is DiagramShape &&
          !single.isRoot &&
          single is! DiagramLabel &&
          (canResizePredicate?.call(single) ?? true)) {
        _drawResizeHandles(canvas, single);
      } else if (single is DiagramConnection) {
        _drawConnectionHandles(canvas, single);
      }
    }

    // 3. Snap guides
    for (final g in scene.snapGuides) {
      final p1 = viewport.diagramToScreen(
        g.isVertical
            ? DiagramPoint(g.position, g.start)
            : DiagramPoint(g.start, g.position),
      );
      final p2 = viewport.diagramToScreen(
        g.isVertical
            ? DiagramPoint(g.position, g.end)
            : DiagramPoint(g.end, g.position),
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = theme.snapGuideColor
          ..strokeWidth = 1.2,
      );
    }

    // 4. Drag ghost outlines & drop/attach target highlight
    if (scene.draggingElements.isNotEmpty) {
      final dTarget = scene.dragTarget;
      final color = scene.dragAllowed
          ? theme.allowedHighlightColor
          : theme.disallowedHighlightColor;
      if (dTarget != null && !dTarget.isRoot) {
        _drawTargetHighlight(canvas, dTarget, color, attach: scene.dragAttach);
      }
      final d = scene.dragDelta;
      for (final el in scene.draggingElements) {
        if (el is DiagramShape && el is! DiagramLabel) {
          final r = viewport.diagramRectToScreen(el.bounds.translate(d.x, d.y));
          canvas.drawRect(
            r,
            Paint()
              ..color = color.withValues(alpha: 0.14)
              ..style = PaintingStyle.fill,
          );
          canvas.drawRect(
            r,
            Paint()
              ..color = color
              ..strokeWidth = 1.8
              ..style = PaintingStyle.stroke,
          );
        }
      }
    }

    // 5. Resize preview
    final rBounds = scene.resizePreviewBounds;
    if (rBounds != null) {
      final screenRect = viewport.diagramRectToScreen(rBounds);
      canvas.drawRect(
        screenRect,
        Paint()
          ..color = theme.selectionColor.withValues(alpha: 0.12)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        screenRect,
        Paint()
          ..color = theme.selectionColor
          ..strokeWidth = 1.8
          ..style = PaintingStyle.stroke,
      );
    }

    // 6. Connection preview
    if (scene.connectSource != null) {
      final color = scene.connectAllowed || scene.connectTarget == null
          ? theme.allowedHighlightColor
          : theme.disallowedHighlightColor;
      final wps = scene.connectPreviewWaypoints;
      if (wps.length >= 2) {
        final path = Path();
        final first = viewport.diagramToScreen(wps.first);
        path.moveTo(first.dx, first.dy);
        for (var i = 1; i < wps.length; i++) {
          final p = viewport.diagramToScreen(wps[i]);
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..strokeWidth = 2.0
            ..style = PaintingStyle.stroke,
        );
        final prev = viewport.diagramToScreen(wps[wps.length - 2]);
        final end = viewport.diagramToScreen(wps.last);
        DefaultDiagramRenderer.drawArrowHead(
          canvas: canvas,
          from: prev,
          to: end,
          color: color,
        );
      }
    }

    // 6b. Waypoint drag & reconnect preview
    final wpConn = scene.editingConnection;
    final wpIdx = scene.editingWaypointIndex;
    final wpPt = scene.editingWaypointPreview;
    if (wpConn != null && wpIdx != null && wpPt != null) {
      final rTarget = scene.reconnectTarget;
      if (rTarget != null) {
        _drawTargetHighlight(
          canvas,
          rTarget,
          scene.reconnectAllowed
              ? theme.allowedHighlightColor
              : theme.disallowedHighlightColor,
        );
      }
      final wps = scene.editingWaypointsPreview ?? List<DiagramPoint>.of(wpConn.waypoints);
      if (wps.length >= 2) {
        final previewColor = rTarget != null && !scene.reconnectAllowed
            ? theme.disallowedHighlightColor
            : (rTarget != null && scene.reconnectAllowed
                ? theme.allowedHighlightColor
                : theme.selectionColor);
        final path = Path();
        final p0 = viewport.diagramToScreen(wps.first);
        path.moveTo(p0.dx, p0.dy);
        for (var i = 1; i < wps.length; i++) {
          final sp = viewport.diagramToScreen(wps[i]);
          path.lineTo(sp.dx, sp.dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = previewColor
            ..strokeWidth = 2.0
            ..style = PaintingStyle.stroke,
        );
        canvas.drawCircle(
          viewport.diagramToScreen(wpPt),
          6.5,
          Paint()
            ..color = previewColor
            ..style = PaintingStyle.fill,
        );
      }
    }

    // 7. Create preview
    final createShape = scene.createPreviewShape;
    final createPos = scene.createPreviewPos;
    if (createShape != null && createPos != null) {
      final createColor = scene.createAllowed
          ? theme.selectionColor
          : theme.disallowedHighlightColor;
      final cTarget = scene.createTarget;
      if (cTarget != null && !cTarget.isRoot) {
        _drawTargetHighlight(
          canvas,
          cTarget,
          scene.createAllowed
              ? theme.allowedHighlightColor
              : theme.disallowedHighlightColor,
          attach: scene.createAttach,
        );
      }
      final r = viewport.diagramRectToScreen(
        DiagramRect(
          createPos.x - createShape.width / 2,
          createPos.y - createShape.height / 2,
          createShape.width,
          createShape.height,
        ),
      );
      canvas.drawRect(
        r,
        Paint()
          ..color = createColor.withValues(alpha: 0.14)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        r,
        Paint()
          ..color = createColor
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
    }

    // 8. Lasso box
    final lasso = scene.lassoRect;
    if (lasso != null) {
      final r = viewport.diagramRectToScreen(lasso);
      canvas.drawRect(
        r,
        Paint()
          ..color = theme.lassoFillColor
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        r,
        Paint()
          ..color = theme.lassoStrokeColor
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
    }

    // 9. Space tool band
    if (scene.spaceStart != null &&
        scene.spaceCurrent != null &&
        scene.spaceHorizontal != null) {
      final horiz = scene.spaceHorizontal!;
      final start = viewport.diagramToScreen(scene.spaceStart!);
      final curr = viewport.diagramToScreen(scene.spaceCurrent!);
      final guidePaint = Paint()
        ..color = theme.snapGuideColor
        ..strokeWidth = 1.5;
      if (horiz) {
        canvas.drawLine(
          Offset(start.dx, 0),
          Offset(start.dx, size.height),
          guidePaint,
        );
        canvas.drawLine(
          Offset(curr.dx, 0),
          Offset(curr.dx, size.height),
          guidePaint,
        );
      } else {
        canvas.drawLine(
          Offset(0, start.dy),
          Offset(size.width, start.dy),
          guidePaint,
        );
        canvas.drawLine(
          Offset(0, curr.dy),
          Offset(size.width, curr.dy),
          guidePaint,
        );
      }
    }
  }

  void _drawElementOutline(
    Canvas canvas,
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

  void _drawTargetHighlight(
    Canvas canvas,
    DiagramElement target,
    Color color, {
    bool attach = false,
  }) {
    final screenRect = viewport.diagramRectToScreen(target.bounds).inflate(3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(screenRect, const Radius.circular(8)),
      Paint()
        ..color = color.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(screenRect, const Radius.circular(8)),
      Paint()
        ..color = color
        ..strokeWidth = attach ? 2.5 : 2.0
        ..style = PaintingStyle.stroke,
    );
    if (attach) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(screenRect.inflate(4), const Radius.circular(10)),
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
    }
  }

  void _drawResizeHandles(Canvas canvas, DiagramShape shape) {
    final screenRect = viewport.diagramRectToScreen(shape.bounds);
    const radius = 5.5;
    final fill = Paint()
      ..color = theme.handleFillColor
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = theme.handleStrokeColor
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    for (final pt in resizeHandleScreenPositions(screenRect).values) {
      final box = Rect.fromCircle(center: pt, radius: radius);
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(2)),
        fill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(2)),
        stroke,
      );
    }
  }

  void _drawConnectionHandles(Canvas canvas, DiagramConnection conn) {
    final fill = Paint()
      ..color = theme.handleFillColor
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = theme.handleStrokeColor
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    final screenPoints =
        conn.waypoints.map(viewport.diagramToScreen).toList();
    for (var i = 0; i < screenPoints.length - 1; i++) {
      final a = screenPoints[i];
      final b = screenPoints[i + 1];
      if ((b - a).distance >= 28.0) {
        final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
        canvas.drawCircle(mid, 4.0, fill);
        canvas.drawCircle(
          mid,
          4.0,
          Paint()
            ..color = theme.handleStrokeColor.withValues(alpha: 0.7)
            ..strokeWidth = 1.4
            ..style = PaintingStyle.stroke,
        );
      }
    }

    for (final p in screenPoints) {
      canvas.drawCircle(p, 5.5, fill);
      canvas.drawCircle(p, 5.5, stroke);
    }
  }

  /// Screen coordinates for all 8 [ResizeHandle] anchors around [rect].
  static Map<ResizeHandle, Offset> resizeHandleScreenPositions(Rect rect) {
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

  @override
  bool shouldRepaint(covariant DiagramInteractionPainter oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.scene != scene ||
        oldDelegate.viewport != viewport ||
        oldDelegate.readOnly != readOnly ||
        oldDelegate.canResizePredicate != canResizePredicate;
  }
}

/// Pure geometric helper computing resized [DiagramRect] from a handle drag.
DiagramRect applyResizeHandleDelta({
  required DiagramRect initialBounds,
  required ResizeHandle handle,
  required DiagramPoint delta,
  double minWidth = 24.0,
  double minHeight = 24.0,
}) {
  var left = initialBounds.left;
  var top = initialBounds.top;
  var right = initialBounds.right;
  var bottom = initialBounds.bottom;

  switch (handle) {
    case ResizeHandle.topLeft:
      left += delta.x;
      top += delta.y;
    case ResizeHandle.top:
      top += delta.y;
    case ResizeHandle.topRight:
      right += delta.x;
      top += delta.y;
    case ResizeHandle.right:
      right += delta.x;
    case ResizeHandle.bottomRight:
      right += delta.x;
      bottom += delta.y;
    case ResizeHandle.bottom:
      bottom += delta.y;
    case ResizeHandle.bottomLeft:
      left += delta.x;
      bottom += delta.y;
    case ResizeHandle.left:
      left += delta.x;
  }

  if (right - left < minWidth) {
    if (handle == ResizeHandle.topLeft ||
        handle == ResizeHandle.left ||
        handle == ResizeHandle.bottomLeft) {
      left = right - minWidth;
    } else {
      right = left + minWidth;
    }
  }
  if (bottom - top < minHeight) {
    if (handle == ResizeHandle.topLeft ||
        handle == ResizeHandle.top ||
        handle == ResizeHandle.topRight) {
      top = bottom - minHeight;
    } else {
      bottom = top + minHeight;
    }
  }

  return DiagramRect.fromLTRB(left, top, right, bottom);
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
