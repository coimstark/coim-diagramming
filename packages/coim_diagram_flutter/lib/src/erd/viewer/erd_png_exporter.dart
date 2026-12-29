import 'dart:typed_data';

import 'package:coim_diagram_core/erd.dart';

import '../../viewer.dart';
import 'erd_element_renderer.dart';
import 'erd_theme.dart';

/// Off-screen raster PNG exporter wrapping [DiagramPngExporter] with
/// [ErdElementRenderer].
class ErdPngExporter {
  const ErdPngExporter();

  Future<Uint8List> exportScene(
    DiagramScene diagramScene, {
    ErdThemeData? theme,
    ErdModelingMode modelingMode = ErdModelingMode.physical,
    double pixelRatio = 2.0,
    double padding = 28.0,
  }) {
    final effectiveTheme = theme ?? ErdThemeData.light();
    final registry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[
        ErdElementRenderer(
          erdTheme: effectiveTheme,
          modelingMode: modelingMode,
        ),
      ],
    );
    return const DiagramPngExporter().export(
      diagramScene,
      rendererRegistry: registry,
      options: DiagramPngExportOptions(
        pixelRatio: pixelRatio,
        padding: padding,
        theme: effectiveTheme.diagramTheme,
      ),
    );
  }
}
