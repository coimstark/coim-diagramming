import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_dmn_core/coim_dmn_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'dmn_element_renderer.dart';
import 'dmn_png_exporter.dart';
import 'dmn_theme.dart';

/// Active presentation mode inside [CoimDmnViewer].
enum DmnActiveView { drd, decisionLogic }

/// Lightweight read-only DMN 1.3 viewer controller (zero editor, FEEL, or
/// evaluation dependencies).
class CoimDmnViewerController extends ChangeNotifier {
  CoimDmnViewerController({
    DmnThemeData? theme,
    List<DiagramElementRenderer> customRenderers =
        const <DiagramElementRenderer>[],
    bool interactive = true,
    bool enableSelection = true,
  }) : theme = theme ?? DmnThemeData.light(),
       _interactive = interactive,
       _enableSelection = enableSelection {
    viewer = HeadlessDmnViewer();
    viewport = DiagramViewportController(
      canvas: viewer.canvas,
      eventBus: viewer.eventBus,
    );
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    _defaultRenderer = DmnElementRenderer(dmnTheme: this.theme);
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

  DmnThemeData theme;
  bool _interactive;
  bool _enableSelection;
  bool _disposed = false;
  DmnActiveView _activeView = DmnActiveView.drd;
  String? _activeDecisionId;
  final Set<String> _badgeIds = <String>{};
  final List<void Function()> _subs = <void Function()>[];

  late final HeadlessDmnViewer viewer;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late DmnElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;

  DmnDefinitions? get definitions => viewer.definitions;
  bool get hasDocument =>
      viewer.definitions != null && viewer.elementRegistry.length > 0;
  DiagramSearch get search => viewer.search;
  Selection get selection => viewer.selection;
  DmnActiveView get activeView => _activeView;
  String? get activeDecisionId => _activeDecisionId;
  DmnDecision? get activeDecision => _activeDecisionId == null
      ? null
      : viewer.definitions?.decisionById(_activeDecisionId!);

  bool get interactive => _interactive;
  set interactive(bool v) => setInteractive(v);

  void setInteractive(bool v, {bool notify = true}) {
    if (_interactive == v) return;
    _interactive = v;
    interaction.interactive = v;
    if (notify && !_disposed) notifyListeners();
  }

  bool get enableSelection => _enableSelection;
  set enableSelection(bool v) => setEnableSelection(v);

  void setEnableSelection(bool v, {bool notify = true}) {
    if (_enableSelection == v) return;
    _enableSelection = v;
    interaction.enableSelection = v;
    if (notify && !_disposed) notifyListeners();
  }

  DmnDefinitions importXml(String xml) {
    clearAllBadges();
    _activeDecisionId = null;
    _activeView = DmnActiveView.drd;
    final defs = viewer.importXml(xml);
    viewport.zoomToFit();
    notifyListeners();
    return defs;
  }

  DmnDefinitions importJson(String json) {
    clearAllBadges();
    _activeDecisionId = null;
    _activeView = DmnActiveView.drd;
    final defs = viewer.importJson(json);
    viewport.zoomToFit();
    notifyListeners();
    return defs;
  }

  DmnDefinitions importBytes(Uint8List bytes) {
    clearAllBadges();
    _activeDecisionId = null;
    _activeView = DmnActiveView.drd;
    final defs = viewer.importBytes(bytes);
    viewport.zoomToFit();
    notifyListeners();
    return defs;
  }

  Future<DmnDefinitions> importFile(File file) async {
    final bytes = await file.readAsBytes();
    return importBytes(bytes);
  }

  void importDefinitions(DmnDefinitions defs) {
    clearAllBadges();
    _activeDecisionId = null;
    _activeView = DmnActiveView.drd;
    viewer.importDefinitions(defs);
    viewport.zoomToFit();
    notifyListeners();
  }

  void openDecision(String decisionId) {
    if (viewer.definitions?.decisionById(decisionId) == null) return;
    _activeDecisionId = decisionId;
    _activeView = DmnActiveView.decisionLogic;
    notifyListeners();
  }

  void showDrd() {
    _activeView = DmnActiveView.drd;
    notifyListeners();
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

  void markDecision(String id, String marker) {
    viewer.canvas.addMarker(id, marker);
    notifyListeners();
  }

  void setBadge(String elementId, String label, {Color? backgroundColor}) {
    final id = 'badge::$elementId';
    _badgeIds.add(id);
    overlays.add(
      DiagramOverlayEntry(
        id: id,
        elementId: elementId,
        builder: (_, _) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: backgroundColor ?? theme.badgeColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  void removeBadge(String elementId) {
    final id = 'badge::$elementId';
    if (_badgeIds.remove(id)) {
      overlays.remove(id);
    }
  }

  void clearAllBadges() {
    if (_badgeIds.isEmpty) return;
    for (final id in List<String>.of(_badgeIds)) {
      overlays.remove(id);
    }
    _badgeIds.clear();
  }

  void updateTheme(DmnThemeData next, {bool notify = true}) {
    if (theme == next) return;
    theme = next;
    final idx = rendererRegistry.renderers.indexWhere(
      (r) => identical(r, _defaultRenderer),
    );
    _defaultRenderer = DmnElementRenderer(dmnTheme: next);
    if (idx >= 0) {
      rendererRegistry.replace(_defaultRenderer, atIndex: idx);
    }
    scene.renderCache.clear();
    scene.sceneRevision.value++;
    if (notify && !_disposed) notifyListeners();
  }

  List<DmnValidationIssue> validate() => viewer.validate();
  String exportXml({bool pretty = true}) => viewer.exportXml(pretty: pretty);
  String exportJson({bool pretty = true}) => viewer.exportJson(pretty: pretty);
  String exportSvg({bool dark = false}) => viewer.exportSvg(dark: dark);

  Future<Uint8List> exportPng({double pixelRatio = 2.0}) =>
      const DmnPngExporter().exportScene(
        viewer.diagramScene,
        theme: theme,
        pixelRatio: pixelRatio,
      );

  void zoomIn() => viewport.zoomByFactor(1.2);
  void zoomOut() => viewport.zoomByFactor(1 / 1.2);
  void zoomToFit({double padding = 40}) => viewport.zoomToFit(padding: padding);

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final u in _subs) {
      u();
    }
    _subs.clear();
    interaction.dispose();
    viewport.dispose();
    scene.dispose();
    overlays.dispose();
    viewer.dispose();
    super.dispose();
  }
}
