import 'dart:typed_data';

import 'package:coim_diagram_core/flowchart.dart';

import '../../viewer.dart';
import 'flowchart_element_renderer.dart';
import 'flowchart_theme.dart';

final class FlowchartPngExporter {
  const FlowchartPngExporter();

  Future<Uint8List> exportScene(
    DiagramScene scene, {
    required FlowchartThemeData theme,
    FlowchartNodeCatalog? catalog,
    double pixelRatio = 2.0,
  }) {
    final registry = DiagramRendererRegistry(
      initialRenderers: [
        FlowchartElementRenderer(fcTheme: theme, catalog: catalog),
      ],
    );
    return const DiagramPngExporter().export(
      scene,
      rendererRegistry: registry,
      options: DiagramPngExportOptions(
        pixelRatio: pixelRatio,
        theme: theme.diagramTheme,
      ),
    );
  }
}
