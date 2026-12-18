import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/rendering.dart';

import '../scene/render_caches.dart';
import 'diagram_theme.dart';

/// Per-element painting context passed to [DiagramElementRenderer]s.
final class DiagramPaintContext {
  const DiagramPaintContext({
    required this.theme,
    required this.cache,
    required this.lod,
    required this.zoom,
    required this.markers,
    required this.isSelected,
    required this.isHovered,
    required this.canvas,
  });

  final DiagramThemeData theme;
  final DiagramRenderCache cache;
  final DiagramLodLevel lod;
  final double zoom;
  final Set<String> markers;
  final bool isSelected;
  final bool isHovered;
  final DiagramCanvas canvas;
}

/// Extensible renderer contract matching `diagram-js/lib/draw/BaseRenderer`.
///
/// Higher [priority] renderers claim elements via [canRender] before built-in
/// or fallback renderers.
abstract class DiagramElementRenderer {
  const DiagramElementRenderer();

  int get priority => 1000;

  bool canRender(DiagramElement element);

  void paintShape(
    Canvas canvas,
    DiagramShape shape,
    DiagramPaintContext context,
  ) {}

  void paintConnection(
    Canvas canvas,
    DiagramConnection connection,
    DiagramPaintContext context,
  ) {}

  void paintLabel(
    Canvas canvas,
    DiagramLabel label,
    DiagramPaintContext context,
  ) {}
}

/// Generic fallback renderer drawing shapes as rounded boxes, connections as
/// orthogonal/polyline paths with arrowheads, and centered labels.
class DefaultDiagramRenderer extends DiagramElementRenderer {
  const DefaultDiagramRenderer();

  @override
  int get priority => 0;

  @override
  bool canRender(DiagramElement element) => true;

  @override
  void paintShape(
    Canvas canvas,
    DiagramShape shape,
    DiagramPaintContext context,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

    final fillPaint = Paint()
      ..color = context.theme.defaultFillColor
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = context.theme.defaultStrokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = shape.isFrame ? 1.5 : 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawRRect(rrect, fillPaint);
    canvas.drawRRect(rrect, strokePaint);

    final text =
        shape.metadata['label'] as String? ?? shape.metadata['name'] as String?;
    if (text != null &&
        text.trim().isNotEmpty &&
        context.lod != DiagramLodLevel.overview) {
      paintCenteredText(
        canvas: canvas,
        text: text,
        bounds: rect.deflate(6),
        style: context.theme.labelStyle,
        cache: context.cache,
        cacheKey: '${shape.id}::shapeLabel::$text::${rect.width.round()}',
      );
    }
  }

  @override
  void paintConnection(
    Canvas canvas,
    DiagramConnection connection,
    DiagramPaintContext context,
  ) {
    final wps = connection.waypoints;
    if (wps.length < 2) return;

    final path = Path()..moveTo(wps.first.x, wps.first.y);
    for (var i = 1; i < wps.length; i++) {
      path.lineTo(wps[i].x, wps[i].y);
    }

    final strokePaint = Paint()
      ..color = context.theme.defaultStrokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, strokePaint);

    final tail = wps[wps.length - 2];
    final head = wps.last;
    drawArrowHead(
      canvas: canvas,
      from: Offset(tail.x, tail.y),
      to: Offset(head.x, head.y),
      color: context.theme.defaultStrokeColor,
    );
  }

  @override
  void paintLabel(
    Canvas canvas,
    DiagramLabel label,
    DiagramPaintContext context,
  ) {
    if (context.lod == DiagramLodLevel.overview) return;
    final text =
        label.metadata['text'] as String? ??
        label.labelTarget?.metadata['label'] as String? ??
        label.labelTarget?.metadata['name'] as String?;
    if (text == null || text.trim().isEmpty) return;

    final rect = Rect.fromLTWH(label.x, label.y, label.width, label.height);
    paintCenteredText(
      canvas: canvas,
      text: text,
      bounds: rect,
      style: context.theme.labelStyle,
      cache: context.cache,
      cacheKey: '${label.id}::extLabel::$text::${rect.width.round()}',
    );
  }

  static void paintCenteredText({
    required Canvas canvas,
    required String text,
    required Rect bounds,
    required TextStyle style,
    required DiagramRenderCache cache,
    required String cacheKey,
    TextAlign textAlign = TextAlign.center,
    Alignment verticalAlignment = Alignment.center,
  }) {
    if (bounds.width <= 4 || bounds.height <= 4) return;
    final painter = cache.getOrCreateTextPainter(cacheKey, () {
      return TextPainter(
        text: TextSpan(text: text, style: style),
        textAlign: textAlign,
        textDirection: TextDirection.ltr,
        ellipsis: '...',
        maxLines: math.max(
          1,
          (bounds.height / ((style.fontSize ?? 12) * 1.25)).floor(),
        ),
      )..layout(maxWidth: bounds.width);
    });

    final dx = switch (textAlign) {
      TextAlign.left || TextAlign.start => bounds.left,
      TextAlign.right || TextAlign.end => bounds.right - painter.width,
      _ => bounds.left + (bounds.width - painter.width) / 2,
    };
    final dy = verticalAlignment.y < 0
        ? bounds.top
        : verticalAlignment.y > 0
        ? bounds.bottom - painter.height
        : bounds.top + (bounds.height - painter.height) / 2;

    painter.paint(canvas, Offset(dx, dy));
  }

  static void drawArrowHead({
    required Canvas canvas,
    required Offset from,
    required Offset to,
    required Color color,
    double length = 10.0,
    double spread = 0.48,
    bool filled = true,
  }) {
    final dx = to.dx - from.dx;
    final dy = to.dy - from.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 0.001) return;
    final angle = math.atan2(dy, dx);

    final p1 = Offset(
      to.dx - length * math.cos(angle - spread),
      to.dy - length * math.sin(angle - spread),
    );
    final p2 = Offset(
      to.dx - length * math.cos(angle + spread),
      to.dy - length * math.sin(angle + spread),
    );

    final path = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();

    if (filled) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
    } else {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }
}

/// Priority-ordered registry selecting the best [DiagramElementRenderer] per
/// element.
class DiagramRendererRegistry {
  DiagramRendererRegistry({
    List<DiagramElementRenderer> initialRenderers =
        const <DiagramElementRenderer>[],
    this.fallback = const DefaultDiagramRenderer(),
  }) {
    for (final r in initialRenderers) {
      register(r);
    }
  }

  final DiagramElementRenderer fallback;
  final List<DiagramElementRenderer> _renderers = <DiagramElementRenderer>[];

  List<DiagramElementRenderer> get renderers =>
      List<DiagramElementRenderer>.unmodifiable(_renderers);

  void register(DiagramElementRenderer renderer) {
    if (!_renderers.contains(renderer)) {
      _renderers.add(renderer);
      _renderers.sort((a, b) => b.priority.compareTo(a.priority));
    }
  }

  void unregister(DiagramElementRenderer renderer) {
    _renderers.remove(renderer);
  }

  /// Replaces the renderer at [atIndex] (or registers if out of range).
  void replace(DiagramElementRenderer renderer, {required int atIndex}) {
    if (atIndex >= 0 && atIndex < _renderers.length) {
      _renderers[atIndex] = renderer;
      _renderers.sort((a, b) => b.priority.compareTo(a.priority));
    } else {
      register(renderer);
    }
  }

  DiagramElementRenderer resolve(DiagramElement element) {
    for (final r in _renderers) {
      if (r.canRender(element)) return r;
    }
    return fallback;
  }
}
