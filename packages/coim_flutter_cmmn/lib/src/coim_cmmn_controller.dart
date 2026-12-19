import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:coim_cmmn_modeler/coim_cmmn_modeler.dart';
import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_cmmnviewer/cmmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Full native Flutter CMMN 1.1 editor controller.
class CoimCmmnController extends ChangeNotifier {
  CoimCmmnController({
    CmmnThemeData? theme,
    List<DiagramElementRenderer> customRenderers = const <DiagramElementRenderer>[],
    bool readOnly = false,
    int maxHistoryLength = 500,
  }) : theme = theme ?? CmmnThemeData.light(),
       _readOnly = readOnly {
    modeler = HeadlessCmmnModeler(maxHistoryLength: maxHistoryLength);
    viewport = DiagramViewportController(canvas: modeler.canvas, eventBus: modeler.eventBus);
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    _defaultRenderer = CmmnElementRenderer(cmmnTheme: this.theme);
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[_defaultRenderer, ...customRenderers],
    );
    interaction = DiagramInteractionController(
      diagram: modeler.diagram,
      scene: scene,
      viewport: viewport,
      readOnly: readOnly,
      canResizePredicate: modeler.cmmnRules.canResize,
      canMovePredicate: modeler.cmmnRules.canMove,
    );
    _subs.add(
      modeler.eventBus.onMany(
        const <String>['commandStack.changed', 'import.done'],
        (_) {
          if (!_disposed) {
            _changesController.add(modeler.definitions);
            notifyListeners();
          }
          return null;
        },
      ),
    );
    _subs.add(
      modeler.eventBus.on('selection.changed', (_) {
        if (!_disposed) notifyListeners();
        return null;
      }),
    );
  }

  CmmnThemeData theme;
  bool _readOnly;
  bool _disposed = false;
  final StreamController<CmmnDefinitions?> _changesController =
      StreamController<CmmnDefinitions?>.broadcast();
  final Set<String> _badgeIds = <String>{};
  final Map<String, CmmnLifecycleState> _states = <String, CmmnLifecycleState>{};
  final List<void Function()> _subs = <void Function()>[];

  late final HeadlessCmmnModeler modeler;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late CmmnElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;

  Stream<CmmnDefinitions?> get changes => _changesController.stream;
  CmmnDefinitions? get definitions => modeler.definitions;
  bool get hasDocument => modeler.definitions != null && modeler.elementRegistry.length > 0;
  CmmnModeling get modeling => modeler.cmmnModeling;
  CmmnRules get rules => modeler.cmmnRules;
  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  List<DiagramElement> get selectedElements => modeler.selection.selectedElements;
  DiagramElement? get primarySelection => selectedElements.firstOrNull;
  bool get readOnly => _readOnly;
  set readOnly(bool value) {
    if (_readOnly == value) return;
    _readOnly = value;
    interaction.readOnly = value;
    if (!_disposed) notifyListeners();
  }

  void createBlankCase({String name = 'Case Plan'}) {
    clearLifecycleStates();
    modeler.createBlankCase(name: name);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
  }

  CmmnDefinitions importXml(String xml) {
    clearLifecycleStates();
    final d = modeler.importXml(xml);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  CmmnDefinitions importJson(String json) {
    clearLifecycleStates();
    final d = modeler.importJson(json);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  CmmnDefinitions importBytes(Uint8List bytes) {
    clearLifecycleStates();
    final d = modeler.importBytes(bytes);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  Future<CmmnDefinitions> importFile(File file) async => importBytes(await file.readAsBytes());

  void importDefinitions(CmmnDefinitions defs) {
    clearLifecycleStates();
    modeler.importDefinitions(defs);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
  }

  void applyCaseLifecycleState(Map<String, CmmnLifecycleState> states) {
    clearLifecycleStates();
    _states.addAll(states);
    for (final e in states.entries) {
      modeler.canvas.addMarker(e.key, e.value.name);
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

  void clearLifecycleStates() {
    for (final e in _states.entries) {
      modeler.canvas.removeMarker(e.key, e.value.name);
    }
    _states.clear();
    clearAllBadges();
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
    final el = modeler.elementRegistry.get(id);
    if (el != null) modeler.selection.select(el);
  }

  void clearSelection() => modeler.selection.clear();

  void focusElement(String id, {double? zoom}) {
    final el = modeler.elementRegistry.get(id);
    if (el == null) return;
    modeler.selection.select(el);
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

  void undo() => modeler.undo();
  void redo() => modeler.redo();
  void runAutoLayout() {
    modeler.cmmnModeling.runAutoLayout();
    viewport.zoomToFit();
  }

  List<CmmnValidationIssue> validate() => modeler.validate();
  String exportXml({bool pretty = true}) => modeler.exportXml(pretty: pretty);
  String exportJson({bool pretty = true}) => modeler.exportJson(pretty: pretty);
  String exportSvg({bool dark = false}) => modeler.exportSvg(dark: dark);
  Future<Uint8List> exportPng({double pixelRatio = 2.0}) =>
      const CmmnPngExporter().exportScene(modeler.diagram, theme: theme, pixelRatio: pixelRatio);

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
    unawaited(_changesController.close());
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    modeler.dispose();
    super.dispose();
  }
}
