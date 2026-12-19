import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flowchart_modeler/coim_flowchart_modeler.dart';
import 'package:coim_flutter_flowchartviewer/flowchartviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class CoimFlowchartController extends ChangeNotifier {
  CoimFlowchartController({
    FlowchartThemeData? theme,
    FlowchartNodeCatalog? catalog,
    List<DiagramElementRenderer> customRenderers = const [],
    bool readOnly = false,
  }) : theme = theme ?? FlowchartThemeData.light(),
       _readOnly = readOnly {
    modeler = HeadlessFlowchartModeler(catalog: catalog);
    viewport = DiagramViewportController(
      canvas: modeler.canvas,
      eventBus: modeler.eventBus,
    );
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    _baseRenderer = FlowchartElementRenderer(
      fcTheme: this.theme,
      catalog: modeler.catalog,
    );
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: [_baseRenderer, ...customRenderers],
    );
    interaction = DiagramInteractionController(
      diagram: modeler.diagram,
      scene: scene,
      viewport: viewport,
      readOnly: readOnly,
      canMovePredicate: modeler.flowchartRules.canMove,
      canResizePredicate: modeler.flowchartRules.canResize,
      canConnectPredicate: (src, tgt) =>
          modeler.flowchartRules.canConnect(src.id, tgt.id),
    );
    _subs.add(
      modeler.eventBus.onMany(
        const <String>[
          'commandStack.changed',
          'selection.changed',
          'import.done',
          'elements.changed',
        ],
        (event) {
          if (_disposed) return null;
          if ((event.type == 'commandStack.changed' ||
                  event.type == 'import.done') &&
              modeler.document != null &&
              !_changesController.isClosed) {
            _changesController.add(modeler.document!);
          }
          notifyListeners();
          return null;
        },
      ),
    );
  }

  FlowchartThemeData theme;
  late FlowchartElementRenderer _baseRenderer;
  bool _readOnly;
  bool _disposed = false;
  final List<void Function()> _subs = <void Function()>[];
  final StreamController<FlowchartDocument> _changesController =
      StreamController<FlowchartDocument>.broadcast();

  late final HeadlessFlowchartModeler modeler;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late final DiagramOverlayController overlays;

  Stream<FlowchartDocument> get changes => _changesController.stream;
  FlowchartDocument? get document => modeler.document;
  FlowchartModeling get modeling => modeler.flowchartModeling;
  FlowchartNodeCatalog get catalog => modeler.catalog;
  bool get hasDocument => modeler.document != null;
  List<DiagramElement> get selectedElements =>
      modeler.selection.selectedElements;
  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  bool get readOnly => _readOnly;

  set readOnly(bool v) {
    if (_disposed || _readOnly == v) return;
    _readOnly = v;
    interaction.readOnly = v;
    notifyListeners();
  }

  void createBlankFlowchart({
    String name = 'Flowchart',
    FlowchartDirection direction = FlowchartDirection.topDown,
  }) {
    if (_disposed) return;
    clearAllBadges();
    modeler.createBlankFlowchart(name: name, direction: direction);
    viewport.zoomToFit();
    notifyListeners();
  }

  void importDocument(FlowchartDocument doc) {
    if (_disposed) return;
    clearAllBadges();
    modeler.importDocument(doc);
    viewport.zoomToFit();
    notifyListeners();
  }

  FlowchartDocument importJson(String json) {
    if (_disposed) throw StateError('Controller has been disposed.');
    clearAllBadges();
    final d = modeler.importJson(json);
    viewport.zoomToFit();
    notifyListeners();
    return d;
  }

  FlowchartDocument importMermaid(String src) {
    if (_disposed) throw StateError('Controller has been disposed.');
    clearAllBadges();
    final d = modeler.importMermaid(src);
    viewport.zoomToFit();
    notifyListeners();
    return d;
  }

  FlowchartDocument importBytes(Uint8List bytes) {
    if (_disposed) throw StateError('Controller has been disposed.');
    clearAllBadges();
    final d = modeler.importBytes(bytes);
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
    final el = modeler.elementRegistry.get(elementId);
    if (el != null) {
      modeler.selection.select(el, add: add);
    }
  }

  void clearSelection() {
    if (_disposed) return;
    modeler.selection.clear();
  }

  void focusElement(String elementId) {
    if (_disposed) return;
    final el = modeler.elementRegistry.get(elementId);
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
      catalog: modeler.catalog,
    );
    rendererRegistry.register(_baseRenderer);
    scene.renderCache.clear();
    scene.rebuildScene();
    notifyListeners();
  }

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

  void undo() {
    if (_disposed) return;
    modeler.undo();
  }

  void redo() {
    if (_disposed) return;
    modeler.redo();
  }

  void runAutoLayout() {
    if (_disposed || !hasDocument) return;
    modeler.flowchartModeling.runAutoLayout();
    viewport.zoomToFit();
  }

  List<FlowchartValidationIssue> validate() => modeler.validate();
  String exportMermaid() => modeler.exportMermaid();
  String exportDot() => modeler.exportDot();
  String exportJson({bool pretty = true}) => modeler.exportJson(pretty: pretty);
  String exportSvg({bool dark = false}) => modeler.exportSvg(dark: dark);
  Future<Uint8List> exportPng({double pixelRatio = 2.0}) =>
      const FlowchartPngExporter().exportScene(
        modeler.diagram,
        theme: theme,
        catalog: modeler.catalog,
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
    if (!_changesController.isClosed) {
      unawaited(_changesController.close());
    }
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    modeler.dispose();
    super.dispose();
  }
}
