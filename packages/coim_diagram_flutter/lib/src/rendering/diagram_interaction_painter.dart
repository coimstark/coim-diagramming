import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// Layer 3 editor painter: hover/selection outlines, zoom-independent handles,
/// drag/resize/connect/lasso/space previews, and snap guides painted in logical
/// screen pixels.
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
        drawDiagramElementOutline(
          canvas,
          viewport,
          el,
          theme.hoverColor,
          strokeWidth: 1.5,
        );
      }
    }

    // 2. Selection outlines + zoom-independent handles
    final selected = scene.diagram.selection.selectedElements;
    for (final el in selected) {
      drawDiagramElementOutline(
        canvas,
        viewport,
        el,
        theme.selectionColor,
        strokeWidth: 2.0,
      );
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
    for (final rawGuide in scene.snapGuides) {
      if (rawGuide is! SnapGuide) continue;
      final g = rawGuide;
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
      final wps =
          scene.editingWaypointsPreview ??
          List<DiagramPoint>.of(wpConn.waypoints);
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
        RRect.fromRectAndRadius(
          screenRect.inflate(4),
          const Radius.circular(10),
        ),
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

    final screenPoints = conn.waypoints.map(viewport.diagramToScreen).toList();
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
