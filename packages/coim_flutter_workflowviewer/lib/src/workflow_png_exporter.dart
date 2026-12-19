import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'workflow_element_renderer.dart';
import 'workflow_theme.dart';

final class WorkflowPngExporter {
  const WorkflowPngExporter();
  Future<Uint8List> exportScene(DiagramScene scene, {required WorkflowThemeData theme, double pixelRatio = 2.0}) {
    final registry = DiagramRendererRegistry(initialRenderers: [WorkflowElementRenderer(wfTheme: theme)]);
    return const DiagramPngExporter().export(
      scene,
      rendererRegistry: registry,
      options: DiagramPngExportOptions(pixelRatio: pixelRatio, theme: theme.diagramTheme),
    );
  }
}
