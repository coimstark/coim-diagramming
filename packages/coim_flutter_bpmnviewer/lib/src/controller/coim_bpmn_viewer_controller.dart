import 'dart:typed_data';

import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../rendering/bpmn_png_exporter.dart';
import '../rendering/bpmn_renderer.dart';
import '../rendering/bpmn_theme.dart';
import 'bpmn_status.dart';

/// Shared interface satisfied by both [CoimBpmnViewerController] and
/// `CoimBpmnController` so [CoimBpmnSearchOverlay] works across viewer and
/// editor packages without coupling them.
abstract interface class BpmnSearchTarget {
  DiagramSearch get search;
  Selection get selection;
  DiagramViewportController get viewport;
}

/// Lightweight read-only BPMN 2.0.2 viewer controller backed strictly by
/// [HeadlessBpmnViewer], [DiagramSceneController], [DiagramViewportController],
/// [DiagramViewerInteractionController], and [DiagramOverlayController].
///
/// Never allocates `CommandStack`, `BpmnRules`, `BpmnModeling`,
/// `BpmnTokenSimulator`, `BpmnLinter`, FEEL, or Element Templates.
class CoimBpmnViewerController extends ChangeNotifier
    implements BpmnSearchTarget {
  CoimBpmnViewerController({
    this.profile = BpmnModdleProfile.standard,
    BpmnThemeData? theme,
    List<DiagramElementRenderer> customRenderers =
        const <DiagramElementRenderer>[],
    bool interactive = true,
    bool enableSelection = true,
    List<ModdlePackageDescriptor> additionalPackages =
        const <ModdlePackageDescriptor>[],
  }) : theme = theme ?? BpmnThemeData.light(),
       _interactive = interactive,
       _enableSelection = enableSelection {
    viewer = HeadlessBpmnViewer(
      profile: profile,
      additionalPackages: additionalPackages,
    );
    viewport = DiagramViewportController(
      canvas: viewer.canvas,
      eventBus: viewer.eventBus,
    );
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    _defaultRenderer = BpmnElementRenderer(bpmnTheme: this.theme);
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
        const <String>['selection.changed', 'root.set', 'import.done'],
        (_) {
          if (!_disposed) notifyListeners();
          return null;
        },
      ),
    );
  }

  final BpmnModdleProfile profile;
  BpmnThemeData theme;
  bool _interactive;
  bool _enableSelection;
  bool _disposed = false;

  late final HeadlessBpmnViewer viewer;
  @override
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late BpmnElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;

  final List<void Function()> _subscriptions = <void Function()>[];
  final Map<String, BpmnElementStatus> _statuses =
      <String, BpmnElementStatus>{};
  final List<DiagramRoot> _breadcrumbs = <DiagramRoot>[];

  @override
  DiagramSearch get search => viewer.search;

  @override
  Selection get selection => viewer.selection;

  BpmnDefinitions? get definitions => viewer.definitions;
  List<BpmndiBpmnDiagram> get diagrams => viewer.diagrams;
  List<DiagramElement> get selectedElements =>
      viewer.selection.selectedElements;
  DiagramElement? get primarySelection =>
      selectedElements.isEmpty ? null : selectedElements.first;
  List<DiagramRoot> get breadcrumbs =>
      List<DiagramRoot>.unmodifiable(_breadcrumbs);

  bool get interactive => _interactive;
  set interactive(bool value) {
    if (_interactive == value) return;
    _interactive = value;
    interaction.interactive = value;
    notifyListeners();
  }

  bool get enableSelection => _enableSelection;
  set enableSelection(bool value) {
    if (_enableSelection == value) return;
    _enableSelection = value;
    interaction.enableSelection = value;
    notifyListeners();
  }

  Future<BpmnImportResult> importXml(String xml, {String? diagramId}) async =>
      importXmlSync(xml, diagramId: diagramId);

  BpmnImportResult importXmlSync(String xml, {String? diagramId}) {
    clearAllStatuses(notify: false);
    final res = viewer.importXmlSync(xml, diagramId: diagramId);
    _syncBreadcrumbs();
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  Future<BpmnImportResult> importBytes(
    Uint8List bytes, {
    String? diagramId,
  }) async {
    clearAllStatuses(notify: false);
    final res = await viewer.importBytes(bytes, diagramId: diagramId);
    _syncBreadcrumbs();
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  BpmnImportResult importDefinitions(
    BpmnDefinitions definitions, {
    BpmndiBpmnDiagram? diagram,
  }) {
    clearAllStatuses(notify: false);
    final res = viewer.importDefinitions(definitions, diagram: diagram);
    _syncBreadcrumbs();
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  void _syncBreadcrumbs() {
    _breadcrumbs.clear();
    final root = viewer.canvas.rootElement;
    if (root != null) {
      _breadcrumbs.add(root);
    }
  }

  void openDiagramById(String diagramId) {
    viewer.openDiagramById(diagramId);
    _syncBreadcrumbs();
    viewport.zoomToFit();
    notifyListeners();
  }

  bool canDrillInto(DiagramShape shape) {
    final bo = getBusinessObject(shape);
    if (bo == null) return false;
    if (!(bo.instanceOf('bpmn:SubProcess') ||
            bo.instanceOf('bpmn:SubChoreography')) ||
        !shape.collapsed) {
      return false;
    }
    final planeId = toPlaneId(shape.id);
    return viewer.canvas.rootElements.any(
      (r) => r.id == planeId || r.id == shape.id,
    );
  }

  bool drillInto(DiagramShape shape) {
    if (!canDrillInto(shape)) return false;
    final ok = viewer.switchToPlane(shape.id);
    if (ok && viewer.canvas.rootElement != null) {
      final root = viewer.canvas.rootElement!;
      if (!_breadcrumbs.contains(root)) {
        _breadcrumbs.add(root);
      }
      viewport.zoomToFit();
      notifyListeners();
    }
    return ok;
  }

  bool drillToRoot(DiagramRoot target) {
    final idx = _breadcrumbs.indexOf(target);
    if (idx == -1) return false;
    viewer.canvas.setRootElement(target);
    if (idx + 1 < _breadcrumbs.length) {
      _breadcrumbs.removeRange(idx + 1, _breadcrumbs.length);
    }
    viewport.zoomToFit();
    notifyListeners();
    return true;
  }

  bool drillUp() {
    if (_breadcrumbs.length <= 1) return viewer.drillUp();
    final target = _breadcrumbs[_breadcrumbs.length - 2];
    return drillToRoot(target);
  }

  void markElement(String elementId, {required BpmnElementStatus status}) {
    clearElementStatus(elementId, notify: false);
    _statuses[elementId] = status;
    viewer.canvas.addMarker(elementId, status.name);
    notifyListeners();
  }

  void clearElementStatus(String elementId, {bool notify = true}) {
    final prev = _statuses.remove(elementId);
    if (prev != null) {
      viewer.canvas.removeMarker(elementId, prev.name);
      if (notify) notifyListeners();
    }
  }

  void clearAllStatuses({bool notify = true}) {
    if (_statuses.isEmpty) return;
    for (final entry in _statuses.entries) {
      viewer.canvas.removeMarker(entry.key, entry.value.name);
    }
    _statuses.clear();
    if (notify) notifyListeners();
  }

  BpmnElementStatus? statusOf(String elementId) => _statuses[elementId];

  void updateTheme(BpmnThemeData next, {bool notify = true}) {
    theme = next;
    final idx = rendererRegistry.renderers.indexWhere(
      (r) => identical(r, _defaultRenderer),
    );
    _defaultRenderer = BpmnElementRenderer(bpmnTheme: next);
    if (idx >= 0) {
      rendererRegistry.replace(_defaultRenderer, atIndex: idx);
    } else {
      rendererRegistry.register(_defaultRenderer);
    }
    scene.renderCache.clear();
    scene.sceneRevision.value++;
    if (notify) notifyListeners();
  }

  String exportSvg({
    BpmnSvgExportOptions options = const BpmnSvgExportOptions(),
  }) => viewer.saveSvg(options: options);

  Future<Uint8List> exportPng({BpmnPngExportOptions? options}) {
    final exportTheme = options?.theme ?? theme;
    final registry = identical(exportTheme, theme)
        ? rendererRegistry
        : DiagramRendererRegistry(
            initialRenderers: <DiagramElementRenderer>[
              BpmnElementRenderer(bpmnTheme: exportTheme),
              ...rendererRegistry.renderers.where(
                (r) => !identical(r, _defaultRenderer),
              ),
            ],
          );
    return const BpmnPngExporter().exportScene(
      viewer.diagramScene,
      rendererRegistry: registry,
      options: options ?? BpmnPngExportOptions(theme: theme),
    );
  }

  void zoomIn() => viewport.zoomByFactor(1.2);
  void zoomOut() => viewport.zoomByFactor(1 / 1.2);
  void zoomToFit({double padding = 40}) => viewport.zoomToFit(padding: padding);

  void centerOnElement(String elementId) {
    final el = viewer.elementRegistry.get(elementId);
    if (el != null) {
      viewport.scrollToElement(el);
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final unsub in _subscriptions) {
      unsub();
    }
    _subscriptions.clear();
    interaction.dispose();
    viewport.dispose();
    scene.dispose();
    overlays.dispose();
    viewer.dispose();
    super.dispose();
  }
}
