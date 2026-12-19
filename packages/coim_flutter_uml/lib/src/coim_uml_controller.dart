import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_umlviewer/umlviewer.dart';
import 'package:coim_uml_modeler/coim_uml_modeler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class CoimUmlController extends ChangeNotifier {
  CoimUmlController({
    UmlThemeData? theme,
    List<DiagramElementRenderer> customRenderers = const <DiagramElementRenderer>[],
    bool readOnly = false,
  }) : theme = theme ?? UmlThemeData.light(),
       _readOnly = readOnly {
    modeler = HeadlessUmlModeler();
    viewport = DiagramViewportController(canvas: modeler.canvas, eventBus: modeler.eventBus);
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    _defaultRenderer = UmlElementRenderer(umlTheme: this.theme);
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[_defaultRenderer, ...customRenderers],
    );
    interaction = DiagramInteractionController(
      diagram: modeler.diagram,
      scene: scene,
      viewport: viewport,
      readOnly: readOnly,
      canResizePredicate: modeler.umlRules.canResize,
      canMovePredicate: modeler.umlRules.canMove,
    );
    _subs.add(
      modeler.eventBus.onMany(
        const <String>['commandStack.changed', 'selection.changed', 'import.done', 'diagram.switched'],
        (_) {
          if (!_disposed) notifyListeners();
          return null;
        },
      ),
    );
  }

  UmlThemeData theme;
  bool _readOnly;
  bool _disposed = false;
  final List<void Function()> _subs = <void Function()>[];

  late final HeadlessUmlModeler modeler;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late UmlElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;

  UmlModel? get model => modeler.model;
  UmlDiagram? get activeDiagram => modeler.activeDiagram;
  String? get activeDiagramId => modeler.activeDiagramId;
  UmlModeling get modeling => modeler.umlModeling;
  UmlRules get rules => modeler.umlRules;
  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  List<DiagramElement> get selectedElements => modeler.selection.selectedElements;
  DiagramElement? get primarySelection => selectedElements.firstOrNull;
  bool get readOnly => _readOnly;
  set readOnly(bool v) {
    if (_readOnly == v) return;
    _readOnly = v;
    interaction.readOnly = v;
    notifyListeners();
  }

  void createBlankModel({String name = 'UML Model', UmlDiagramKind initialKind = UmlDiagramKind.classDiagram}) {
    modeler.createBlankModel(name: name, initialKind: initialKind);
    viewport.zoomToFit();
    notifyListeners();
  }

  void selectDiagram(String diagramId) {
    modeler.selectDiagram(diagramId);
    viewport.zoomToFit();
    notifyListeners();
  }

  void importModel(UmlModel model, {String? diagramId}) {
    modeler.importModel(model, diagramId: diagramId);
    viewport.zoomToFit();
    notifyListeners();
  }

  UmlModel importJson(String json) {
    final m = modeler.importJson(json);
    viewport.zoomToFit();
    notifyListeners();
    return m;
  }

  UmlModel importXmi(String xmi) {
    final m = modeler.importXmi(xmi);
    viewport.zoomToFit();
    notifyListeners();
    return m;
  }

  Future<UmlModel> importFile(File file) async {
    final m = modeler.importBytes(await file.readAsBytes());
    viewport.zoomToFit();
    notifyListeners();
    return m;
  }

  void runAutoLayout() {
    modeler.umlModeling.runAutoLayout();
    viewport.zoomToFit();
  }

  void undo() => modeler.undo();
  void redo() => modeler.redo();
  List<UmlValidationIssue> validate() => modeler.validate();
  String exportJson({bool pretty = true}) => modeler.exportJson(pretty: pretty);
  String exportXmi({bool pretty = true}) => modeler.exportXmi(pretty: pretty);
  String exportSvg({bool dark = false}) => modeler.exportSvg(dark: dark);
  Future<Uint8List> exportPng({double pixelRatio = 2.0}) =>
      const UmlPngExporter().exportScene(modeler.diagram, theme: theme, pixelRatio: pixelRatio);

  void updateTheme(UmlThemeData next) {
    theme = next;
    final idx = rendererRegistry.renderers.indexWhere((r) => identical(r, _defaultRenderer));
    _defaultRenderer = UmlElementRenderer(umlTheme: next);
    if (idx >= 0) rendererRegistry.replace(_defaultRenderer, atIndex: idx);
    scene.renderCache.clear();
    scene.sceneRevision.value++;
    notifyListeners();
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
    modeler.dispose();
    super.dispose();
  }
}
