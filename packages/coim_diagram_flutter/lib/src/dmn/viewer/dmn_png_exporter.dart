import 'dart:typed_data';

import 'package:coim_diagram_core/scene.dart';

import '../../viewer.dart';
import 'dmn_element_renderer.dart';
import 'dmn_theme.dart';

/// Native Flutter offscreen PNG exporter wrapping [DiagramPngExporter] with
/// [DmnElementRenderer].
final class DmnPngExporter {
  const DmnPngExporter();

  Future<Uint8List> exportScene(
    DiagramScene scene, {
    required DmnThemeData theme,
    double pixelRatio = 2.0,
    double padding = 28.0,
  }) {
    final registry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[
        DmnElementRenderer(dmnTheme: theme),
      ],
    );
    return const DiagramPngExporter().export(
      scene,
      rendererRegistry: registry,
      options: DiagramPngExportOptions(
        pixelRatio: pixelRatio,
        padding: padding,
        theme: theme.diagramTheme,
      ),
    );
  }
}
