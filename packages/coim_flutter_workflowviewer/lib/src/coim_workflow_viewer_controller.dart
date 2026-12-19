import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'workflow_element_renderer.dart';
import 'workflow_png_exporter.dart';
import 'workflow_theme.dart';

/// Shared execution-state badge widget used by both viewer and editor
/// controllers to surface status, `durationMs`, and `outputPreview`.
Widget buildWorkflowExecutionBadge(WorkflowExecutionState state) {
  final label =
      state.badge ??
      (state.durationMs != null
          ? '${state.status.name} (${state.durationMs}ms)'
          : state.status.name);
  final color = switch (state.status) {
    WorkflowExecutionStatus.running => const Color(0xFF2563EB),
    WorkflowExecutionStatus.succeeded => const Color(0xFF16A34A),
    WorkflowExecutionStatus.failed => const Color(0xFFDC2626),
    WorkflowExecutionStatus.queued => const Color(0xFFF59E0B),
    _ => const Color(0xFF64748B),
  };
  final preview = state.outputPreview?.trim() ?? '';
  final tooltipParts = <String>[
    state.status.name,
    if (state.durationMs != null) '${state.durationMs}ms',
    if (preview.isNotEmpty) preview,
  ];

  return Tooltip(
    message: tooltipParts.join(' · '),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (preview.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 2),
            constraints: const BoxConstraints(maxWidth: 160),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: const Color(0xE60F172A),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              preview,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8.5,
                fontFamily: 'monospace',
              ),
            ),
          ),
      ],
    ),
  );
}

class CoimWorkflowViewerController extends ChangeNotifier {
  CoimWorkflowViewerController({
    WorkflowThemeData? theme,
    WorkflowNodeCatalog? catalog,
    bool interactive = true,
  }) : theme = theme ?? WorkflowThemeData.light() {
    viewer = HeadlessWorkflowViewer(catalog: catalog);
    viewport = DiagramViewportController(
      canvas: viewer.canvas,
      eventBus: viewer.eventBus,
    );
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    _baseRenderer = WorkflowElementRenderer(wfTheme: this.theme);
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: [_baseRenderer],
    );
    interaction = DiagramViewerInteractionController(
      diagramScene: viewer.diagramScene,
      scene: scene,
      viewport: viewport,
      interactive: interactive,
    );
    _subs.add(
      viewer.eventBus.onMany(
        const ['selection.changed', 'import.done'],
        (_) {
          if (!_disposed) notifyListeners();
          return null;
        },
      ),
    );
  }

  WorkflowThemeData theme;
  late final HeadlessWorkflowViewer viewer;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late final DiagramOverlayController overlays;
  late WorkflowElementRenderer _baseRenderer;
  final List<void Function()> _subs = [];
  final Map<String, WorkflowExecutionState> _states = {};
  final Set<String> _execBadges = {};
  final Set<String> _customBadges = {};
  bool _disposed = false;

  WorkflowDocument? get document => viewer.document;
  bool get hasDocument => viewer.document != null;
  Map<String, WorkflowExecutionState> get executionStates =>
      Map<String, WorkflowExecutionState>.unmodifiable(_states);

  void importDocument(WorkflowDocument doc) {
    if (_disposed) return;
    clearAllBadges(notify: false);
    _states.clear();
    viewer.importDocument(doc);
    viewport.zoomToFit();
    notifyListeners();
  }

  WorkflowDocument importJson(String json) {
    final doc = const WorkflowJsonCodec().decode(json);
    importDocument(doc);
    return doc;
  }

  WorkflowDocument importBytes(Uint8List bytes) => importJson(utf8.decode(bytes));

  Future<WorkflowDocument> importFile(File file) async =>
      importBytes(await file.readAsBytes());

  void selectElement(String elementId, {bool add = false}) {
    if (_disposed) return;
    final el = viewer.elementRegistry.get(elementId);
    if (el == null) return;
    viewer.selection.select(el, add: add);
  }

  void clearSelection() {
    if (_disposed) return;
    viewer.selection.clear();
  }

  bool focusElement(String elementId, {bool select = true}) {
    if (_disposed) return false;
    final el = viewer.elementRegistry.get(elementId);
    if (el == null) return false;
    if (select) viewer.selection.select(el);
    viewport.scrollToElement(el);
    return true;
  }

  String setBadge(
    String elementId, {
    String? id,
    required Widget child,
    Alignment alignment = Alignment.topRight,
    Offset offset = Offset.zero,
  }) {
    final oid = id ?? 'custom::$elementId::${_customBadges.length}';
    _customBadges.add(oid);
    overlays.add(
      DiagramOverlayEntry(
        id: oid,
        elementId: elementId,
        alignment: alignment,
        offset: offset,
        builder: (_, _) => child,
      ),
    );
    return oid;
  }

  bool removeBadge(String id) {
    _execBadges.remove(id);
    _customBadges.remove(id);
    return overlays.remove(id);
  }

  void clearAllBadges({bool notify = true}) {
    for (final e in _states.entries) {
      viewer.canvas.removeMarker(e.key, e.value.status.name);
    }
    _states.clear();
    for (final id in List<String>.of(_execBadges)) {
      overlays.remove(id);
    }
    _execBadges.clear();
    for (final id in List<String>.of(_customBadges)) {
      overlays.remove(id);
    }
    _customBadges.clear();
    if (notify && !_disposed) notifyListeners();
  }

  void clearExecutionState() {
    if (_disposed) return;
    for (final e in _states.entries) {
      viewer.canvas.removeMarker(e.key, e.value.status.name);
    }
    for (final id in List<String>.of(_execBadges)) {
      overlays.remove(id);
    }
    _execBadges.clear();
    _states.clear();
    notifyListeners();
  }

  void applyExecutionState(Map<String, WorkflowExecutionState> states) {
    if (_disposed) return;
    for (final e in _states.entries) {
      viewer.canvas.removeMarker(e.key, e.value.status.name);
    }
    for (final id in List<String>.of(_execBadges)) {
      overlays.remove(id);
    }
    _execBadges.clear();
    _states
      ..clear()
      ..addAll(states);
    for (final e in states.entries) {
      viewer.canvas.addMarker(e.key, e.value.status.name);
      final oid = 'badge::${e.key}';
      _execBadges.add(oid);
      overlays.add(
        DiagramOverlayEntry(
          id: oid,
          elementId: e.key,
          alignment: Alignment.bottomLeft,
          offset: const Offset(0, 6),
          builder: (_, _) => buildWorkflowExecutionBadge(e.value),
        ),
      );
    }
    notifyListeners();
  }

  void updateTheme(WorkflowThemeData next) {
    if (_disposed) return;
    if (theme == next) return;
    theme = next;
    rendererRegistry.unregister(_baseRenderer);
    _baseRenderer = WorkflowElementRenderer(wfTheme: next);
    rendererRegistry.register(_baseRenderer);
    scene.renderCache.clear();
    scene.rebuildScene();
    notifyListeners();
  }

  List<WorkflowValidationIssue> validate() => viewer.validate();
  void zoomIn() => viewport.zoomByFactor(1.2);
  void zoomOut() => viewport.zoomByFactor(1 / 1.2);
  void zoomToFit({double padding = 40, double maxScale = 1.5}) =>
      viewport.zoomToFit(padding: padding, maxScale: maxScale);
  String exportJson() => viewer.exportJson();
  String exportSvg({bool dark = false}) => viewer.exportSvg(dark: dark);
  Future<Uint8List> exportPng() =>
      const WorkflowPngExporter().exportScene(viewer.diagramScene, theme: theme);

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
