import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_mindmap_core/coim_mindmap_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'mindmap_element_renderer.dart';
import 'mindmap_png_exporter.dart';
import 'mindmap_theme.dart';

class CoimMindMapViewerController extends ChangeNotifier {
  CoimMindMapViewerController({
    MindMapThemeData? theme,
    List<DiagramElementRenderer> customRenderers =
        const <DiagramElementRenderer>[],
    bool interactive = true,
    bool enableSelection = true,
  }) : theme = theme ?? MindMapThemeData.light(),
       _interactive = interactive,
       _enableSelection = enableSelection {
    viewer = HeadlessMindMapViewer();
    viewport = DiagramViewportController(
      canvas: viewer.canvas,
      eventBus: viewer.eventBus,
    );
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    _defaultRenderer = MindMapElementRenderer(mmTheme: this.theme);
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[
        _defaultRenderer,
        ...customRenderers,
      ],
    );
    interaction = DiagramViewerInteractionController(
      diagramScene: viewer.diagramScene,
      scene: scene,
      viewport: viewport,
      interactive: interactive,
      enableSelection: enableSelection,
    );
    _subscriptions.add(
      viewer.eventBus.onMany(
        const <String>['selection.changed', 'import.done', 'elements.changed'],
        (_) {
          if (!_disposed) notifyListeners();
          return null;
        },
      ),
    );
  }

  MindMapThemeData theme;
  bool _interactive;
  bool _enableSelection;
  bool _disposed = false;
  final List<void Function()> _subscriptions = <void Function()>[];
  final Set<String> _badgeIds = <String>{};

  late final HeadlessMindMapViewer viewer;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late MindMapElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;

  MindMapDocument? get document => viewer.document;
  bool get hasDocument =>
      viewer.document != null && viewer.elementRegistry.length > 0;
  Selection get selection => viewer.selection;

  bool get interactive => _interactive;
  set interactive(bool value) {
    if (_interactive == value) return;
    _interactive = value;
    interaction.interactive = value;
    if (!_disposed) notifyListeners();
  }

  bool get enableSelection => _enableSelection;
  set enableSelection(bool value) {
    if (_enableSelection == value) return;
    _enableSelection = value;
    interaction.enableSelection = value;
    if (!_disposed) notifyListeners();
  }

  void importDocument(MindMapDocument doc) {
    clearAllBadges();
    viewer.importDocument(doc);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
  }

  MindMapDocument importJson(String json) {
    clearAllBadges();
    final d = viewer.importJson(json);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  MindMapDocument importMarkdown(String md) {
    clearAllBadges();
    final d = viewer.importMarkdown(md);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  MindMapDocument importOpml(String opml) {
    clearAllBadges();
    final d = viewer.importOpml(opml);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  MindMapDocument importFreeMind(String xml) {
    clearAllBadges();
    final d = viewer.importFreeMind(xml);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  MindMapDocument importBytes(Uint8List bytes) {
    clearAllBadges();
    final d = viewer.importBytes(bytes);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  Future<MindMapDocument> importFile(File file) async {
    final bytes = await file.readAsBytes();
    return importBytes(bytes);
  }

  bool selectElement(String elementId, {bool add = false}) {
    final el = viewer.elementRegistry.get(elementId);
    if (el == null) return false;
    viewer.selection.select(el, add: add);
    return true;
  }

  void clearSelection() => viewer.selection.clear();

  bool focusElement(String elementId, {bool select = true}) {
    final el = viewer.elementRegistry.get(elementId);
    if (el == null) return false;
    if (select) viewer.selection.select(el);
    viewport.scrollToElement(el);
    return true;
  }

  void setBadge(
    String elementId, {
    required String text,
    Color? backgroundColor,
    Color? textColor,
    Alignment alignment = Alignment.topRight,
    Offset offset = const Offset(-6, -10),
  }) {
    final overlayId = 'mm_badge_$elementId';
    _badgeIds.add(overlayId);
    overlays.add(
      DiagramOverlayEntry(
        id: overlayId,
        elementId: elementId,
        alignment: alignment,
        offset: offset,
        builder: (_, _) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: backgroundColor ?? theme.diagramTheme.selectionColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: textColor ?? Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  void removeBadge(String elementId) {
    final overlayId = 'mm_badge_$elementId';
    _badgeIds.remove(overlayId);
    overlays.remove(overlayId);
  }

  void clearAllBadges() {
    if (_badgeIds.isEmpty) return;
    for (final id in _badgeIds.toList(growable: false)) {
      overlays.remove(id);
    }
    _badgeIds.clear();
  }

  void updateTheme(MindMapThemeData nextTheme) {
    if (theme == nextTheme) return;
    theme = nextTheme;
    rendererRegistry.unregister(_defaultRenderer);
    _defaultRenderer = MindMapElementRenderer(mmTheme: theme);
    rendererRegistry.register(_defaultRenderer);
    scene.renderCache.clear();
    scene.sceneRevision.value++;
    if (!_disposed) notifyListeners();
  }

  List<MindMapValidationIssue> validate() => viewer.validate();
  void zoomIn() => viewport.zoomByFactor(1.2);
  void zoomOut() => viewport.zoomByFactor(1 / 1.2);
  void zoomToFit() => viewport.zoomToFit();

  String exportJson({bool pretty = true}) => viewer.exportJson(pretty: pretty);
  String exportOpml() => viewer.exportOpml();
  String exportMarkdown() => viewer.exportMarkdown();
  String exportFreeMind() => viewer.exportFreeMind();
  String exportSvg({bool dark = false}) => viewer.exportSvg(dark: dark);
  Future<Uint8List> exportPng() =>
      const MindMapPngExporter().exportScene(viewer.diagramScene, theme: theme);

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final cancel in _subscriptions) {
      cancel();
    }
    _subscriptions.clear();
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    viewer.dispose();
    super.dispose();
  }
}
