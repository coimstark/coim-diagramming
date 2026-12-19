import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'uml_element_renderer.dart';
import 'uml_theme.dart';

final class UmlPngExporter {
  const UmlPngExporter();

  Future<Uint8List> exportScene(
    DiagramScene scene, {
    required UmlThemeData theme,
    double pixelRatio = 2.0,
    double padding = 28.0,
  }) {
    final registry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[UmlElementRenderer(umlTheme: theme)],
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
