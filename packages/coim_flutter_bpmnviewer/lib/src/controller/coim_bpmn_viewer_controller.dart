import 'dart:io';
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
  bool get hasDocument =>
      viewer.definitions != null && viewer.elementRegistry.length > 0;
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
    clearAllBadges();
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
    clearAllBadges();
    final res = await viewer.importBytes(bytes, diagramId: diagramId);
    _syncBreadcrumbs();
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  Future<BpmnImportResult> importFile(File file, {String? diagramId}) async {
    final bytes = await file.readAsBytes();
    return importBytes(bytes, diagramId: diagramId);
  }

  BpmnImportResult importDefinitions(
    BpmnDefinitions definitions, {
    BpmndiBpmnDiagram? diagram,
  }) {
    clearAllStatuses(notify: false);
    clearAllBadges();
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

  final Set<String> _badgeIds = <String>{};

  void setBadge(
    String elementId,
    String label, {
    Color? backgroundColor,
    Color? foregroundColor,
    Alignment alignment = Alignment.topRight,
  }) {
    final id = 'badge::$elementId';
    _badgeIds.add(id);
    final bg = backgroundColor ?? theme.diagramTheme.selectionColor;
    final fg = foregroundColor ?? Colors.white;
    overlays.add(
      DiagramOverlayEntry(
        id: id,
        elementId: elementId,
        alignment: alignment,
        builder: (_, _) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: fg,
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

  void applyExecutionState(
    Map<String, BpmnElementStatus> statuses, {
    Map<String, String> badges = const <String, String>{},
    Set<String> activeFlowIds = const <String>{},
    bool clearPrevious = true,
  }) {
    if (clearPrevious) {
      clearAllStatuses(notify: false);
      clearAllBadges();
    }
    for (final entry in statuses.entries) {
      _statuses[entry.key] = entry.value;
      viewer.canvas.addMarker(entry.key, entry.value.name);
    }
    for (final flowId in activeFlowIds) {
      _statuses[flowId] = BpmnElementStatus.active;
      viewer.canvas.addMarker(flowId, BpmnElementStatus.active.name);
    }
    for (final badge in badges.entries) {
      final st = statuses[badge.key];
      final bg = switch (st) {
        BpmnElementStatus.completed => const Color(0xFF16A34A),
        BpmnElementStatus.error => const Color(0xFFDC2626),
        BpmnElementStatus.warning => const Color(0xFFD97706),
        BpmnElementStatus.pending => const Color(0xFF64748B),
        BpmnElementStatus.skipped => const Color(0xFF94A3B8),
        _ => theme.diagramTheme.selectionColor,
      };
      setBadge(badge.key, badge.value, backgroundColor: bg);
    }
    notifyListeners();
  }

  void selectElement(String elementId) {
    final el = viewer.elementRegistry.get(elementId);
    if (el != null) {
      viewer.selection.select(el);
    }
  }

  void clearSelection() => viewer.selection.clear();

  void focusElement(String elementId, {double? zoom}) {
    final el = viewer.elementRegistry.get(elementId);
    if (el == null) return;
    viewer.selection.select(el);
    if (zoom != null) {
      viewport.setTransform(pan: viewport.pan, zoom: zoom);
    }
    viewport.scrollToElement(el);
  }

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
