import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_flowchart_core/coim_flowchart_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'flowchart_element_renderer.dart';
import 'flowchart_png_exporter.dart';
import 'flowchart_theme.dart';

class CoimFlowchartViewerController extends ChangeNotifier {
  CoimFlowchartViewerController({
    FlowchartThemeData? theme,
    FlowchartNodeCatalog? catalog,
    List<DiagramElementRenderer> customRenderers = const [],
    bool interactive = true,
  }) : theme = theme ?? FlowchartThemeData.light() {
    viewer = HeadlessFlowchartViewer(catalog: catalog);
    viewport = DiagramViewportController(
      canvas: viewer.canvas,
      eventBus: viewer.eventBus,
    );
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    _baseRenderer = FlowchartElementRenderer(
      fcTheme: this.theme,
      catalog: viewer.catalog,
    );
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: [_baseRenderer, ...customRenderers],
    );
    interaction = DiagramViewerInteractionController(
      diagramScene: viewer.diagramScene,
      scene: scene,
      viewport: viewport,
      interactive: interactive,
    );
    _subs.add(
      viewer.eventBus.onMany(
        const <String>['selection.changed', 'import.done'],
        (_) {
          if (!_disposed) notifyListeners();
          return null;
        },
      ),
    );
  }

  FlowchartThemeData theme;
  late FlowchartElementRenderer _baseRenderer;
  late final HeadlessFlowchartViewer viewer;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late final DiagramOverlayController overlays;
  final List<void Function()> _subs = <void Function()>[];
  bool _disposed = false;

  FlowchartDocument? get document => viewer.document;
  FlowchartNodeCatalog get catalog => viewer.catalog;
  bool get hasDocument => viewer.document != null;
  List<DiagramElement> get selectedElements =>
      viewer.selection.selectedElements;

  void importDocument(FlowchartDocument doc) {
    if (_disposed) return;
    clearAllBadges();
    viewer.importDocument(doc);
    viewport.zoomToFit();
    notifyListeners();
  }

  FlowchartDocument importJson(String json) {
    if (_disposed) throw StateError('Controller has been disposed.');
    clearAllBadges();
    final d = viewer.importJson(json);
    viewport.zoomToFit();
    notifyListeners();
    return d;
  }

  FlowchartDocument importMermaid(String mermaid) {
    if (_disposed) throw StateError('Controller has been disposed.');
    clearAllBadges();
    final d = viewer.importMermaid(mermaid);
    viewport.zoomToFit();
    notifyListeners();
    return d;
  }

  FlowchartDocument importBytes(Uint8List bytes) {
    if (_disposed) throw StateError('Controller has been disposed.');
    clearAllBadges();
    final d = viewer.importBytes(bytes);
    viewport.zoomToFit();
    notifyListeners();
    return d;
  }

  Future<FlowchartDocument> importFile(File file) async {
    final bytes = await file.readAsBytes();
    if (_disposed) throw StateError('Controller has been disposed.');
    return importBytes(bytes);
  }

  void selectElement(String elementId, {bool add = false}) {
    if (_disposed) return;
    final el = viewer.elementRegistry.get(elementId);
    if (el != null) {
      viewer.selection.select(el, add: add);
    }
  }

  void clearSelection() {
    if (_disposed) return;
    viewer.selection.clear();
  }

  void focusElement(String elementId) {
    if (_disposed) return;
    final el = viewer.elementRegistry.get(elementId);
    if (el != null) {
      viewport.scrollToElement(el);
    }
  }

  void setBadge(
    String elementId,
    Widget badge, {
    String? id,
    Alignment alignment = Alignment.topRight,
    Offset offset = const Offset(-8, -8),
  }) {
    if (_disposed) return;
    final entryId = id ?? 'fc_badge:$elementId';
    overlays.add(
      DiagramOverlayEntry(
        id: entryId,
        elementId: elementId,
        alignment: alignment,
        offset: offset,
        builder: (_, _) => badge,
      ),
    );
  }

  void removeBadge(String elementId, {String? id}) {
    if (_disposed) return;
    if (id != null) {
      overlays.remove(id);
      return;
    }
    overlays.remove('fc_badge:$elementId');
  }

  void clearAllBadges() {
    if (_disposed) return;
    for (final entry in overlays.entries.toList()) {
      if (entry.id.startsWith('fc_badge:')) {
        overlays.remove(entry.id);
      }
    }
  }

  void updateTheme(FlowchartThemeData nextTheme) {
    if (_disposed || theme == nextTheme) return;
    theme = nextTheme;
    rendererRegistry.unregister(_baseRenderer);
    _baseRenderer = FlowchartElementRenderer(
      fcTheme: nextTheme,
      catalog: viewer.catalog,
    );
    rendererRegistry.register(_baseRenderer);
    scene.renderCache.clear();
    scene.rebuildScene();
    notifyListeners();
  }

  List<FlowchartValidationIssue> validate() => viewer.validate();

  void zoomIn() {
    if (_disposed) return;
    viewport.setTransform(
      pan: viewport.pan,
      zoom: (viewport.zoom * 1.2).clamp(0.1, 4.0),
    );
  }

  void zoomOut() {
    if (_disposed) return;
    viewport.setTransform(
      pan: viewport.pan,
      zoom: (viewport.zoom / 1.2).clamp(0.1, 4.0),
    );
  }

  void zoomToFit() {
    if (_disposed) return;
    viewport.zoomToFit();
  }

  String exportMermaid() => viewer.exportMermaid();
  String exportDot() => viewer.exportDot();
  String exportJson() => viewer.exportJson();
  String exportSvg({bool dark = false}) => viewer.exportSvg(dark: dark);
  Future<Uint8List> exportPng({double pixelRatio = 2.0}) =>
      const FlowchartPngExporter().exportScene(
        viewer.diagramScene,
        theme: theme,
        catalog: viewer.catalog,
        pixelRatio: pixelRatio,
      );

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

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
