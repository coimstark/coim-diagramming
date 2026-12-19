import 'dart:io';
import 'dart:typed_data';

import 'package:coim_cmmn_core/coim_cmmn_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'cmmn_element_renderer.dart';
import 'cmmn_png_exporter.dart';
import 'cmmn_theme.dart';

/// Lightweight controller for [CoimCmmnViewer] supporting navigation, badges,
/// search, export, and application-driven case lifecycle state overlays.
class CoimCmmnViewerController extends ChangeNotifier {
  CoimCmmnViewerController({
    CmmnThemeData? theme,
    List<DiagramElementRenderer> customRenderers = const <DiagramElementRenderer>[],
    bool interactive = true,
    bool enableSelection = true,
  }) : theme = theme ?? CmmnThemeData.light() {
    viewer = HeadlessCmmnViewer();
    viewport = DiagramViewportController(
      canvas: viewer.canvas,
      eventBus: viewer.eventBus,
    );
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    _defaultRenderer = CmmnElementRenderer(cmmnTheme: this.theme);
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
      viewer.eventBus.onMany(const <String>['selection.changed', 'import.done'], (_) {
        if (!_disposed) notifyListeners();
        return null;
      }),
    );
  }

  CmmnThemeData theme;
  late final HeadlessCmmnViewer viewer;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late CmmnElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;
  final Set<String> _badgeIds = <String>{};
  final Map<String, CmmnLifecycleState> _lifecycleStates = <String, CmmnLifecycleState>{};
  final List<void Function()> _subs = <void Function()>[];
  bool _disposed = false;

  CmmnDefinitions? get definitions => viewer.definitions;
  bool get hasDocument => viewer.definitions != null && viewer.elementRegistry.length > 0;
  List<DiagramElement> get selectedElements => viewer.selection.selectedElements;
  Map<String, CmmnLifecycleState> get lifecycleStates =>
      Map<String, CmmnLifecycleState>.unmodifiable(_lifecycleStates);

  CmmnDefinitions importXml(String xml) {
    clearLifecycleStates();
    final defs = viewer.importXml(xml);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return defs;
  }

  CmmnDefinitions importJson(String json) {
    clearLifecycleStates();
    final defs = viewer.importJson(json);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return defs;
  }

  CmmnDefinitions importBytes(Uint8List bytes) {
    clearLifecycleStates();
    final defs = viewer.importBytes(bytes);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return defs;
  }

  Future<CmmnDefinitions> importFile(File file) async =>
      importBytes(await file.readAsBytes());

  void importDefinitions(CmmnDefinitions definitions) {
    clearLifecycleStates();
    viewer.importDefinitions(definitions);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
  }

  void clearLifecycleStates() {
    for (final prev in _lifecycleStates.entries) {
      viewer.canvas.removeMarker(prev.key, prev.value.name);
    }
    _lifecycleStates.clear();
    clearAllBadges();
  }

  /// Applies external application-driven lifecycle states to plan items.
  void applyCaseLifecycleState(Map<String, CmmnLifecycleState> states) {
    clearLifecycleStates();
    _lifecycleStates.addAll(states);
    for (final e in states.entries) {
      viewer.canvas.addMarker(e.key, e.value.name);
      final color = switch (e.value) {
        CmmnLifecycleState.active => const Color(0xFF2563EB),
        CmmnLifecycleState.completed => const Color(0xFF16A34A),
        CmmnLifecycleState.failed => const Color(0xFFDC2626),
        CmmnLifecycleState.enabled => const Color(0xFFF59E0B),
        CmmnLifecycleState.suspended => const Color(0xFF9333EA),
        CmmnLifecycleState.terminated => const Color(0xFF64748B),
        CmmnLifecycleState.available => const Color(0xFF475569),
      };
      setBadge(e.key, e.value.name, backgroundColor: color);
    }
    if (!_disposed) notifyListeners();
  }

  void setBadge(String elementId, String label, {Color? backgroundColor}) {
    final id = 'badge::$elementId';
    _badgeIds.add(id);
    overlays.add(
      DiagramOverlayEntry(
        id: id,
        elementId: elementId,
        builder: (_, _) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: backgroundColor ?? theme.badgeColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  void removeBadge(String elementId) {
    final id = 'badge::$elementId';
    if (_badgeIds.remove(id)) overlays.remove(id);
  }

  void clearAllBadges() {
    for (final id in List<String>.of(_badgeIds)) {
      overlays.remove(id);
    }
    _badgeIds.clear();
  }

  void selectElement(String id) {
    final el = viewer.elementRegistry.get(id);
    if (el != null) viewer.selection.select(el);
  }

  void clearSelection() => viewer.selection.clear();

  void focusElement(String id, {double? zoom}) {
    final el = viewer.elementRegistry.get(id);
    if (el == null) return;
    viewer.selection.select(el);
    if (zoom != null) viewport.setTransform(pan: viewport.pan, zoom: zoom);
    viewport.scrollToElement(el);
  }

  void zoomIn() => viewport.setTransform(
    pan: viewport.pan,
    zoom: (viewport.zoom * 1.2).clamp(0.1, 4.0),
  );
  void zoomOut() => viewport.setTransform(
    pan: viewport.pan,
    zoom: (viewport.zoom / 1.2).clamp(0.1, 4.0),
  );
  void zoomToFit() => viewport.zoomToFit();
  List<CmmnValidationIssue> validate() => viewer.validate();
  String exportXml({bool pretty = true}) => viewer.exportXml(pretty: pretty);
  String exportJson({bool pretty = true}) => viewer.exportJson(pretty: pretty);
  String exportSvg({bool dark = false}) => viewer.exportSvg(dark: dark);
  Future<Uint8List> exportPng({double pixelRatio = 2.0}) =>
      const CmmnPngExporter().exportScene(viewer.diagramScene, theme: theme, pixelRatio: pixelRatio);

  void replaceCustomRenderers(
    List<DiagramElementRenderer> previous,
    List<DiagramElementRenderer> next,
  ) {
    for (final r in previous) {
      if (!identical(r, _defaultRenderer)) {
        rendererRegistry.unregister(r);
      }
    }
    for (final r in next) {
      if (!identical(r, _defaultRenderer)) {
        rendererRegistry.register(r);
      }
    }
    scene.renderCache.clear();
    scene.sceneRevision.value++;
  }

  void updateTheme(CmmnThemeData next) {
    theme = next;
    final idx = rendererRegistry.renderers.indexWhere((r) => identical(r, _defaultRenderer));
    _defaultRenderer = CmmnElementRenderer(cmmnTheme: next);
    if (idx >= 0) rendererRegistry.replace(_defaultRenderer, atIndex: idx);
    scene.renderCache.clear();
    scene.sceneRevision.value++;
    if (!_disposed) notifyListeners();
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
