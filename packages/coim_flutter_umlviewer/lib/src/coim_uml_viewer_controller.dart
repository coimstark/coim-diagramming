import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_uml_core/coim_uml_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'uml_element_renderer.dart';
import 'uml_png_exporter.dart';
import 'uml_theme.dart';

class CoimUmlViewerController extends ChangeNotifier {
  CoimUmlViewerController({
    UmlThemeData? theme,
    List<DiagramElementRenderer> customRenderers = const <DiagramElementRenderer>[],
    bool interactive = true,
    bool enableSelection = true,
  }) : theme = theme ?? UmlThemeData.light() {
    viewer = HeadlessUmlViewer();
    viewport = DiagramViewportController(canvas: viewer.canvas, eventBus: viewer.eventBus);
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    _defaultRenderer = UmlElementRenderer(umlTheme: this.theme);
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[_defaultRenderer, ...customRenderers],
    );
    interaction = DiagramViewerInteractionController(
      diagramScene: viewer.diagramScene,
      scene: scene,
      viewport: viewport,
      interactive: interactive,
      enableSelection: enableSelection,
    );
    _subs.add(
      viewer.eventBus.onMany(const <String>['selection.changed', 'import.done', 'diagram.switched'], (_) {
        if (!_disposed) notifyListeners();
        return null;
      }),
    );
  }

  UmlThemeData theme;
  late final HeadlessUmlViewer viewer;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late UmlElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;
  final List<void Function()> _subs = <void Function()>[];
  bool _disposed = false;

  UmlModel? get model => viewer.model;
  UmlDiagram? get activeDiagram => viewer.activeDiagram;
  String? get activeDiagramId => viewer.activeDiagramId;
  bool get hasDocument => viewer.model != null && viewer.model!.diagrams.isNotEmpty;
  List<DiagramElement> get selectedElements => viewer.selection.selectedElements;

  UmlModel importJson(String json) {
    final m = viewer.importJson(json);
    viewport.zoomToFit();
    notifyListeners();
    return m;
  }

  UmlModel importXmi(String xmi) {
    final m = viewer.importXmi(xmi);
    viewport.zoomToFit();
    notifyListeners();
    return m;
  }

  UmlModel importBytes(Uint8List bytes) {
    final m = viewer.importBytes(bytes);
    viewport.zoomToFit();
    notifyListeners();
    return m;
  }

  Future<UmlModel> importFile(File file) async => importBytes(await file.readAsBytes());

  void importModel(UmlModel model, {String? diagramId}) {
    viewer.importModel(model, diagramId: diagramId);
    viewport.zoomToFit();
    notifyListeners();
  }

  void selectDiagram(String diagramId) {
    viewer.selectDiagram(diagramId);
    viewport.zoomToFit();
    notifyListeners();
  }

  void zoomIn() => viewport.setTransform(pan: viewport.pan, zoom: (viewport.zoom * 1.2).clamp(0.1, 4.0));
  void zoomOut() => viewport.setTransform(pan: viewport.pan, zoom: (viewport.zoom / 1.2).clamp(0.1, 4.0));
  void zoomToFit() => viewport.zoomToFit();

  String exportJson({bool pretty = true}) => viewer.exportJson(pretty: pretty);
  String exportXmi({bool pretty = true}) => viewer.exportXmi(pretty: pretty);
  String exportSvg({bool dark = false}) => viewer.exportSvg(dark: dark);
  Future<Uint8List> exportPng({double pixelRatio = 2.0}) =>
      const UmlPngExporter().exportScene(viewer.diagramScene, theme: theme, pixelRatio: pixelRatio);

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final u in _subs) {
      u();
    }
    _subs.clear();
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    viewer.dispose();
    super.dispose();
  }
}
