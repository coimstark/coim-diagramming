import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_flowchart_core/coim_flowchart_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'flowchart_element_renderer.dart';
import 'flowchart_png_exporter.dart';
import 'flowchart_theme.dart';

class CoimFlowchartViewerController extends ChangeNotifier {
  CoimFlowchartViewerController({
    FlowchartThemeData? theme,
    List<DiagramElementRenderer> customRenderers = const [],
    bool interactive = true,
  }) : theme = theme ?? FlowchartThemeData.light() {
    viewer = HeadlessFlowchartViewer();
    viewport = DiagramViewportController(canvas: viewer.canvas, eventBus: viewer.eventBus);
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: [FlowchartElementRenderer(fcTheme: this.theme), ...customRenderers],
    );
    interaction = DiagramViewerInteractionController(
      diagramScene: viewer.diagramScene,
      scene: scene,
      viewport: viewport,
      interactive: interactive,
    );
  }

  FlowchartThemeData theme;
  late final HeadlessFlowchartViewer viewer;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late final DiagramOverlayController overlays;

  FlowchartDocument? get document => viewer.document;
  void importDocument(FlowchartDocument doc) {
    viewer.importDocument(doc);
    viewport.zoomToFit();
    notifyListeners();
  }
  FlowchartDocument importJson(String json) {
    final d = viewer.importJson(json);
    viewport.zoomToFit();
    notifyListeners();
    return d;
  }
  FlowchartDocument importMermaid(String mermaid) {
    final d = viewer.importMermaid(mermaid);
    viewport.zoomToFit();
    notifyListeners();
    return d;
  }
  Future<FlowchartDocument> importFile(File file) async {
    final d = viewer.importBytes(await file.readAsBytes());
    viewport.zoomToFit();
    notifyListeners();
    return d;
  }
  void zoomIn() => viewport.setTransform(pan: viewport.pan, zoom: (viewport.zoom * 1.2).clamp(0.1, 4.0));
  void zoomOut() => viewport.setTransform(pan: viewport.pan, zoom: (viewport.zoom / 1.2).clamp(0.1, 4.0));
  void zoomToFit() => viewport.zoomToFit();
  String exportMermaid() => viewer.exportMermaid();
  String exportDot() => viewer.exportDot();
  String exportJson() => viewer.exportJson();
  String exportSvg() => viewer.exportSvg();
  Future<Uint8List> exportPng() => const FlowchartPngExporter().exportScene(viewer.diagramScene, theme: theme);

  @override
  void dispose() {
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    viewer.dispose();
    super.dispose();
  }
}
