import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bpmn_modeler/bpmn_modeler.dart';
import 'package:diagram_core/diagram_core.dart';
import 'package:diagram_flutter/diagram_flutter.dart';
import 'package:flutter/rendering.dart';

import 'bpmn_renderer.dart';
import 'bpmn_theme.dart';

/// Configuration options for off-screen raster PNG export.
final class BpmnPngExportOptions {
  const BpmnPngExportOptions({
    this.pixelRatio = 2.0,
    this.padding = 24.0,
    this.backgroundColor,
    this.theme,
    this.includeMarkers = true,
  });

  final double pixelRatio;
  final double padding;
  final Color? backgroundColor;
  final BpmnThemeData? theme;
  final bool includeMarkers;
}

/// Off-screen raster PNG exporter rendering [HeadlessBpmnModeler] diagrams via
/// [ui.PictureRecorder] and [BpmnElementRenderer].
class BpmnPngExporter {
  const BpmnPngExporter();

  Future<Uint8List> export(
    HeadlessBpmnModeler modeler, {
    DiagramRendererRegistry? rendererRegistry,
    BpmnPngExportOptions options = const BpmnPngExportOptions(),
  }) async {
    final theme = options.theme ?? BpmnThemeData.light();
    final registry = rendererRegistry ??
        DiagramRendererRegistry(
          initialRenderers: <DiagramElementRenderer>[
            BpmnElementRenderer(bpmnTheme: theme),
          ],
        );

    final scene = DiagramSceneController(modeler.diagram);
    final cache = DiagramRenderCache();
    final root = modeler.canvas.rootElement;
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
      Paint()..color = options.backgroundColor ?? theme.diagramTheme.backgroundColor,
    );

    canvas.translate(options.padding - minX, options.padding - minY);

    final baseShapes = elements
        .whereType<DiagramShape>()
        .where((e) => e is! DiagramLabel && e.host == null);
    final attachedShapes = elements
        .whereType<DiagramShape>()
        .where((e) => e is! DiagramLabel && e.host != null);
    final conns = elements.whereType<DiagramConnection>();
    final labels = elements.whereType<DiagramLabel>();

    DiagramPaintContext ctxFor(DiagramElement el) {
      return DiagramPaintContext(
        theme: theme.diagramTheme,
        cache: cache,
        lod: DiagramLodLevel.normal,
        zoom: 1.0,
        markers: modeler.canvas.getMarkers(el),
        isSelected: false,
        isHovered: false,
        canvas: modeler.canvas,
      );
    }

    for (final s in baseShapes) {
      final ctx = ctxFor(s);
      registry.resolve(s).paintShape(canvas, s, ctx);
      if (options.includeMarkers) {
        DiagramScenePainter.paintMarkerOutline(canvas, s, ctx);
      }
    }
    for (final c in conns) {
      final ctx = ctxFor(c);
      registry.resolve(c).paintConnection(canvas, c, ctx);
      if (options.includeMarkers) {
        DiagramScenePainter.paintConnectionMarker(canvas, c, ctx);
      }
    }
    for (final s in attachedShapes) {
      final ctx = ctxFor(s);
      registry.resolve(s).paintShape(canvas, s, ctx);
      if (options.includeMarkers) {
        DiagramScenePainter.paintMarkerOutline(canvas, s, ctx);
      }
    }
    for (final l in labels) {
      registry.resolve(l).paintLabel(canvas, l, ctxFor(l));
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(pixelW, pixelH);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    picture.dispose();
    image.dispose();
    cache.clear();
    scene.dispose();

    if (byteData == null) {
      throw StateError('Failed to encode BPMN diagram to PNG bytes.');
    }
    return byteData.buffer.asUint8List();
  }
}
