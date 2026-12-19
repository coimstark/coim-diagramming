import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_mindmap_core/coim_mindmap_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'mindmap_element_renderer.dart';
import 'mindmap_png_exporter.dart';
import 'mindmap_theme.dart';

class CoimMindMapViewerController extends ChangeNotifier {
  CoimMindMapViewerController({MindMapThemeData? theme, bool interactive = true})
    : theme = theme ?? MindMapThemeData.light() {
    viewer = HeadlessMindMapViewer();
    viewport = DiagramViewportController(canvas: viewer.canvas, eventBus: viewer.eventBus);
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    rendererRegistry = DiagramRendererRegistry(initialRenderers: [MindMapElementRenderer(mmTheme: this.theme)]);
    interaction = DiagramViewerInteractionController(
      diagramScene: viewer.diagramScene,
      scene: scene,
      viewport: viewport,
      interactive: interactive,
    );
  }

  MindMapThemeData theme;
  late final HeadlessMindMapViewer viewer;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late final DiagramOverlayController overlays;

  MindMapDocument? get document => viewer.document;
  void importDocument(MindMapDocument doc) {
    viewer.importDocument(doc);
    viewport.zoomToFit();
    notifyListeners();
  }
  void importMarkdown(String md) {
    viewer.importMarkdown(md);
    viewport.zoomToFit();
    notifyListeners();
  }
  void zoomToFit() => viewport.zoomToFit();
  String exportOpml() => viewer.exportOpml();
  String exportMarkdown() => viewer.exportMarkdown();
  String exportFreeMind() => viewer.exportFreeMind();
  String exportSvg() => viewer.exportSvg();
  Future<Uint8List> exportPng() => const MindMapPngExporter().exportScene(viewer.diagramScene, theme: theme);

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
