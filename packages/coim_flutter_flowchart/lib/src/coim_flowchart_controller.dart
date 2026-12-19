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
    bool readOnly = false,
  }) : theme = theme ?? FlowchartThemeData.light(),
       _readOnly = readOnly {
    modeler = HeadlessFlowchartModeler(catalog: catalog);
    viewport = DiagramViewportController(canvas: modeler.canvas, eventBus: modeler.eventBus);
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    rendererRegistry = DiagramRendererRegistry(initialRenderers: [FlowchartElementRenderer(fcTheme: this.theme)]);
    interaction = DiagramInteractionController(
      diagram: modeler.diagram,
      scene: scene,
      viewport: viewport,
      readOnly: readOnly,
      canMovePredicate: modeler.flowchartRules.canMove,
      canResizePredicate: modeler.flowchartRules.canResize,
    );
    _subs.add(
      modeler.eventBus.onMany(const ['commandStack.changed', 'selection.changed', 'import.done'], (_) {
        if (!_disposed) notifyListeners();
        return null;
      }),
    );
  }

  FlowchartThemeData theme;
  bool _readOnly;
  bool _disposed = false;
  final List<void Function()> _subs = [];
  late final HeadlessFlowchartModeler modeler;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late final DiagramOverlayController overlays;

  FlowchartDocument? get document => modeler.document;
  FlowchartModeling get modeling => modeler.flowchartModeling;
  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  bool get readOnly => _readOnly;
  set readOnly(bool v) {
    _readOnly = v;
    interaction.readOnly = v;
    notifyListeners();
  }

  void createBlankFlowchart({String name = 'Flowchart'}) {
    modeler.createBlankFlowchart(name: name);
    viewport.zoomToFit();
    notifyListeners();
  }
  void importDocument(FlowchartDocument doc) {
    modeler.importDocument(doc);
    viewport.zoomToFit();
    notifyListeners();
  }
  void importMermaid(String src) {
    modeler.importMermaid(src);
    viewport.zoomToFit();
    notifyListeners();
  }
  void undo() => modeler.undo();
  void redo() => modeler.redo();
  void runAutoLayout() {
    modeler.flowchartModeling.runAutoLayout();
    viewport.zoomToFit();
  }
  List<FlowchartValidationIssue> validate() => modeler.validate();
  String exportMermaid() => modeler.exportMermaid();
  String exportDot() => modeler.exportDot();
  String exportJson() => modeler.exportJson();
  String exportSvg() => modeler.exportSvg();
  Future<Uint8List> exportPng() => const FlowchartPngExporter().exportScene(modeler.diagram, theme: theme);

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final u in _subs) {
      u();
    }
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    modeler.dispose();
    super.dispose();
  }
}
