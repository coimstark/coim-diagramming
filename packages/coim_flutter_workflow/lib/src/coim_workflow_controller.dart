import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_workflowviewer/workflowviewer.dart';
import 'package:coim_workflow_modeler/coim_workflow_modeler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class CoimWorkflowController extends ChangeNotifier {
  CoimWorkflowController({
    WorkflowThemeData? theme,
    WorkflowNodeCatalog? catalog,
    bool readOnly = false,
  }) : theme = theme ?? WorkflowThemeData.light(),
       _readOnly = readOnly {
    modeler = HeadlessWorkflowModeler(catalog: catalog);
    viewport = DiagramViewportController(
      canvas: modeler.canvas,
      eventBus: modeler.eventBus,
    );
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    _baseRenderer = WorkflowElementRenderer(wfTheme: this.theme);
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: [_baseRenderer],
    );
    interaction = DiagramInteractionController(
      diagram: modeler.diagram,
      scene: scene,
      viewport: viewport,
      readOnly: readOnly,
      canMovePredicate: modeler.workflowRules.canMove,
      canResizePredicate: modeler.workflowRules.canResize,
    );
    _subs.add(
      modeler.eventBus.onMany(
        const ['commandStack.changed', 'selection.changed', 'import.done'],
        (event) {
          if (_disposed) return null;
          if (event.type == 'commandStack.changed' ||
              event.type == 'import.done') {
            if (!_changes.isClosed) {
              _changes.add(modeler.document);
            }
          }
          notifyListeners();
          return null;
        },
      ),
    );
  }

  WorkflowThemeData theme;
  bool _readOnly;
  bool _disposed = false;
  final StreamController<WorkflowDocument?> _changes =
      StreamController<WorkflowDocument?>.broadcast();
  final List<void Function()> _subs = [];
  final Map<String, WorkflowExecutionState> _states = {};
  final Set<String> _execBadges = {};
  final Set<String> _customBadges = {};
  late WorkflowElementRenderer _baseRenderer;
  String? _pendingSourceNodeId;
  String? _pendingSourcePortId;
  Set<String> _compatibleTargetPorts = const <String>{};
  Set<String> _incompatibleTargetPorts = const <String>{};

  late final HeadlessWorkflowModeler modeler;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late final DiagramOverlayController overlays;

  /// Broadcast stream emitting whenever the workflow document is imported or
  /// modified through the command stack.
  Stream<WorkflowDocument?> get changes => _changes.stream;

  WorkflowDocument? get document => modeler.document;
  bool get hasDocument => modeler.document != null;
  WorkflowNodeCatalog get catalog => modeler.catalog;
  WorkflowModeling get modeling => modeler.workflowModeling;
  DiagramElement? get primarySelection =>
      modeler.selection.selectedElements.firstOrNull;
  Map<String, WorkflowExecutionState> get executionStates =>
      Map<String, WorkflowExecutionState>.unmodifiable(_states);
  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  bool get readOnly => _readOnly;
  set readOnly(bool v) {
    if (_disposed || _readOnly == v) return;
    _readOnly = v;
    interaction.readOnly = v;
    notifyListeners();
  }

  void createBlankWorkflow({String name = 'Workflow'}) {
    if (_disposed) return;
    clearAllBadges(notify: false);
    clearPortHighlight(notify: false);
    modeler.createBlankWorkflow(name: name);
    viewport.zoomToFit();
    notifyListeners();
  }

  void importDocument(WorkflowDocument doc) {
    if (_disposed) return;
    clearAllBadges(notify: false);
    clearPortHighlight(notify: false);
    modeler.importDocument(doc);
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
    final el = modeler.elementRegistry.get(elementId);
    if (el == null) return;
    modeler.selection.select(el, add: add);
  }

  void clearSelection() {
    if (_disposed) return;
    modeler.selection.clear();
  }

  bool focusElement(String elementId, {bool select = true}) {
    if (_disposed) return false;
    final el = modeler.elementRegistry.get(elementId);
    if (el == null) return false;
    if (select) modeler.selection.select(el);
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
      modeler.canvas.removeMarker(e.key, e.value.status.name);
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
      modeler.canvas.removeMarker(e.key, e.value.status.name);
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
      modeler.canvas.removeMarker(e.key, e.value.status.name);
    }
    for (final id in List<String>.of(_execBadges)) {
      overlays.remove(id);
    }
    _execBadges.clear();
    _states
      ..clear()
      ..addAll(states);
    for (final e in states.entries) {
      modeler.canvas.addMarker(e.key, e.value.status.name);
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

  void updatePortHighlight({
    String? pendingSourceNodeId,
    String? pendingSourcePortId,
    Set<String> compatibleTargetPorts = const <String>{},
    Set<String> incompatibleTargetPorts = const <String>{},
    bool notify = true,
  }) {
    if (_disposed) return;
    _pendingSourceNodeId = pendingSourceNodeId;
    _pendingSourcePortId = pendingSourcePortId;
    _compatibleTargetPorts = Set<String>.unmodifiable(compatibleTargetPorts);
    _incompatibleTargetPorts = Set<String>.unmodifiable(incompatibleTargetPorts);
    _replaceBaseRenderer();
    scene.rebuildScene();
    if (notify) notifyListeners();
  }

  void clearPortHighlight({bool notify = true}) {
    if (_pendingSourceNodeId == null &&
        _pendingSourcePortId == null &&
        _compatibleTargetPorts.isEmpty &&
        _incompatibleTargetPorts.isEmpty) {
      return;
    }
    updatePortHighlight(notify: notify);
  }

  void updateTheme(WorkflowThemeData next) {
    if (_disposed || theme == next) return;
    theme = next;
    _replaceBaseRenderer();
    scene.renderCache.clear();
    scene.rebuildScene();
    notifyListeners();
  }

  void _replaceBaseRenderer() {
    rendererRegistry.unregister(_baseRenderer);
    _baseRenderer = WorkflowElementRenderer(
      wfTheme: theme,
      pendingSourceNodeId: _pendingSourceNodeId,
      pendingSourcePortId: _pendingSourcePortId,
      compatibleTargetPorts: _compatibleTargetPorts,
      incompatibleTargetPorts: _incompatibleTargetPorts,
    );
    rendererRegistry.register(_baseRenderer);
  }

  void undo() => modeler.undo();
  void redo() => modeler.redo();
  void runAutoLayout() {
    modeler.workflowModeling.runAutoLayout();
    viewport.zoomToFit();
  }

  void zoomIn() => viewport.zoomByFactor(1.2);
  void zoomOut() => viewport.zoomByFactor(1 / 1.2);
  void zoomToFit({double padding = 40, double maxScale = 1.5}) =>
      viewport.zoomToFit(padding: padding, maxScale: maxScale);
  List<WorkflowValidationIssue> validate() => modeler.validate();
  String exportJson() => modeler.exportJson();
  String exportSvg({bool dark = false}) => modeler.exportSvg(dark: dark);
  Future<Uint8List> exportPng() =>
      const WorkflowPngExporter().exportScene(modeler.diagram, theme: theme);

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final u in _subs) {
      u();
    }
    _subs.clear();
    unawaited(_changes.close());
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    modeler.dispose();
    super.dispose();
  }
}
