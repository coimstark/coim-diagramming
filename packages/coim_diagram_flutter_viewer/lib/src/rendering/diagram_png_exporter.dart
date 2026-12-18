import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/rendering.dart';

import '../scene/diagram_scene.dart';
import '../scene/render_caches.dart';
import 'diagram_element_renderer.dart';
import 'diagram_painters.dart';
import 'diagram_theme.dart';

/// Configuration options for generic off-screen raster PNG export.
final class DiagramPngExportOptions {
  const DiagramPngExportOptions({
    this.pixelRatio = 2.0,
    this.padding = 24.0,
    this.backgroundColor,
    this.theme,
    this.includeMarkers = true,
  });

  final double pixelRatio;
  final double padding;
  final Color? backgroundColor;
  final DiagramThemeData? theme;
  final bool includeMarkers;
}

/// Generic off-screen raster PNG exporter rendering any [DiagramScene] via
/// [ui.PictureRecorder] and a [DiagramRendererRegistry].
class DiagramPngExporter {
  const DiagramPngExporter();

  Future<Uint8List> export(
    DiagramScene diagramScene, {
    required DiagramRendererRegistry rendererRegistry,
    DiagramPngExportOptions options = const DiagramPngExportOptions(),
  }) async {
    final theme = options.theme ?? DiagramThemeData.light();
    final scene = DiagramSceneController(diagramScene);
    final cache = DiagramRenderCache();
    final root = diagramScene.canvas.rootElement;
    final elements = scene.orderedElements
        .where((el) => !identical(el, root) && !el.hidden)
        .toList();

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final el in elements) {
      final b = el.bounds;
      if (b.width <= 0 && b.height <= 0 && el is! DiagramConnection) continue;
      minX = math.min(minX, b.left);
      minY = math.min(minY, b.top);
      maxX = math.max(maxX, b.right);
      maxY = math.max(maxY, b.bottom);
    }

    if (!minX.isFinite) {
      minX = 0;
      minY = 0;
      maxX = 200;
      maxY = 120;
    }

    final logicalW = math.max(1.0, (maxX - minX) + options.padding * 2);
    final logicalH = math.max(1.0, (maxY - minY) + options.padding * 2);
    final pixelW = math.max(1, (logicalW * options.pixelRatio).ceil());
    final pixelH = math.max(1, (logicalH * options.pixelRatio).ceil());

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, pixelW.toDouble(), pixelH.toDouble()),
    );

    canvas.scale(options.pixelRatio);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, logicalW, logicalH),
      Paint()..color = options.backgroundColor ?? theme.backgroundColor,
    );

    canvas.translate(options.padding - minX, options.padding - minY);

    final baseShapes = elements.whereType<DiagramShape>().where(
      (e) => e is! DiagramLabel && e.host == null,
    );
    final attachedShapes = elements.whereType<DiagramShape>().where(
      (e) => e is! DiagramLabel && e.host != null,
    );
    final conns = elements.whereType<DiagramConnection>();
    final labels = elements.whereType<DiagramLabel>();

    DiagramPaintContext ctxFor(DiagramElement el) {
      return DiagramPaintContext(
        theme: theme,
        cache: cache,
        lod: DiagramLodLevel.normal,
        zoom: 1.0,
        markers: diagramScene.canvas.getMarkers(el),
        isSelected: false,
        isHovered: false,
        canvas: diagramScene.canvas,
      );
    }

    for (final s in baseShapes) {
      final ctx = ctxFor(s);
      rendererRegistry.resolve(s).paintShape(canvas, s, ctx);
      if (options.includeMarkers) {
        DiagramScenePainter.paintMarkerOutline(canvas, s, ctx);
      }
    }
    for (final c in conns) {
      final ctx = ctxFor(c);
      rendererRegistry.resolve(c).paintConnection(canvas, c, ctx);
      if (options.includeMarkers) {
        DiagramScenePainter.paintConnectionMarker(canvas, c, ctx);
      }
    }
    for (final s in attachedShapes) {
      final ctx = ctxFor(s);
      rendererRegistry.resolve(s).paintShape(canvas, s, ctx);
      if (options.includeMarkers) {
        DiagramScenePainter.paintMarkerOutline(canvas, s, ctx);
      }
    }
    for (final l in labels) {
      rendererRegistry.resolve(l).paintLabel(canvas, l, ctxFor(l));
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(pixelW, pixelH);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    picture.dispose();
    image.dispose();
    cache.clear();
    scene.dispose();

    if (byteData == null) {
      throw StateError('Failed to encode diagram scene to PNG bytes.');
    }
    return byteData.buffer.asUint8List();
  }
}
