import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'cmmn_element_renderer.dart';
import 'cmmn_theme.dart';

/// Offscreen raster PNG exporter for CMMN 1.1 diagrams.
final class CmmnPngExporter {
  const CmmnPngExporter();

  Future<Uint8List> exportScene(
    DiagramScene scene, {
    required CmmnThemeData theme,
    double pixelRatio = 2.0,
    double padding = 28.0,
  }) {
    final registry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[
        CmmnElementRenderer(cmmnTheme: theme),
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
