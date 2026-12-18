import 'dart:math' as math;
import 'dart:typed_data';

import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/rendering.dart';

import 'bpmn_renderer.dart';
import 'bpmn_theme.dart';

/// Configuration options for off-screen raster PNG export of BPMN diagrams.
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

/// Off-screen raster PNG exporter wrapping [DiagramPngExporter] with
/// [BpmnElementRenderer].
class BpmnPngExporter {
  const BpmnPngExporter();

  Future<Uint8List> exportScene(
    DiagramScene diagramScene, {
    DiagramRendererRegistry? rendererRegistry,
    BpmnPngExportOptions options = const BpmnPngExportOptions(),
  }) {
    final theme = options.theme ?? BpmnThemeData.light();
    final registry =
        rendererRegistry ??
        DiagramRendererRegistry(
          initialRenderers: <DiagramElementRenderer>[
            BpmnElementRenderer(bpmnTheme: theme),
          ],
        );
    return const DiagramPngExporter().export(
      diagramScene,
      rendererRegistry: registry,
      options: DiagramPngExportOptions(
        pixelRatio: options.pixelRatio,
        padding: options.padding,
        backgroundColor: options.backgroundColor,
        theme: theme.diagramTheme,
        includeMarkers: options.includeMarkers,
      ),
    );
  }

  Future<Uint8List> exportViewer(
    HeadlessBpmnViewer viewer, {
    DiagramRendererRegistry? rendererRegistry,
    BpmnPngExportOptions options = const BpmnPngExportOptions(),
  }) => exportScene(
    viewer.diagramScene,
    rendererRegistry: rendererRegistry,
    options: options,
  );

  /// Utility retained for callers computing safe scaled pixel extents.
  static int scaledPixelExtent(double logical, double ratio) =>
      math.max(1, (logical * ratio).ceil());
}
