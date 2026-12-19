import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'mindmap_element_renderer.dart';
import 'mindmap_theme.dart';

final class MindMapPngExporter {
  const MindMapPngExporter();
  Future<Uint8List> exportScene(DiagramScene scene, {required MindMapThemeData theme, double pixelRatio = 2.0}) {
    final registry = DiagramRendererRegistry(initialRenderers: [MindMapElementRenderer(mmTheme: theme)]);
    return const DiagramPngExporter().export(
      scene,
      rendererRegistry: registry,
      options: DiagramPngExportOptions(pixelRatio: pixelRatio, theme: theme.diagramTheme),
    );
  }
}
