import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_umlviewer/umlviewer.dart';
import 'package:coim_uml_modeler/coim_uml_modeler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Change event emitted by [CoimUmlController].
final class UmlDocumentChangeEvent {
  const UmlDocumentChangeEvent({
    required this.command,
    required this.isUndo,
    required this.isRedo,
  });

  final String command;
  final bool isUndo;
  final bool isRedo;
}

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
      modeler.eventBus.on('commandStack.changed', (event) {
        if (_disposed) return null;
        final trigger = event['trigger'] as String? ?? 'execute';
        _changesController.add(
          UmlDocumentChangeEvent(
            command: event['command'] as String? ?? trigger,
            isUndo: trigger == 'undo',
            isRedo: trigger == 'redo',
          ),
        );
        notifyListeners();
        return null;
      }),
    );
    _subs.add(
      modeler.eventBus.onMany(
        const <String>['selection.changed', 'import.done', 'diagram.switched'],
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
  final Set<String> _badgeIds = <String>{};
  final List<void Function()> _subs = <void Function()>[];
  final StreamController<UmlDocumentChangeEvent> _changesController =
      StreamController<UmlDocumentChangeEvent>.broadcast();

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
  bool get hasDocument => modeler.model != null && modeler.model!.diagrams.isNotEmpty;
  Stream<UmlDocumentChangeEvent> get changes => _changesController.stream;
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
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  void createBlankModel({String name = 'UML Model', UmlDiagramKind initialKind = UmlDiagramKind.classDiagram}) {
    clearAllBadges();
    modeler.createBlankModel(name: name, initialKind: initialKind);
    viewport.zoomToFit();
    _safeNotify();
  }

  void selectDiagram(String diagramId) {
    modeler.selectDiagram(diagramId);
    viewport.zoomToFit();
    _safeNotify();
  }

  void importModel(UmlModel model, {String? diagramId}) {
    clearAllBadges();
    modeler.importModel(model, diagramId: diagramId);
    viewport.zoomToFit();
    _safeNotify();
  }

  UmlModel importJson(String json) {
    clearAllBadges();
    final m = modeler.importJson(json);
    viewport.zoomToFit();
    _safeNotify();
    return m;
  }

  UmlModel importXmi(String xmi) {
    clearAllBadges();
    final m = modeler.importXmi(xmi);
    viewport.zoomToFit();
    _safeNotify();
    return m;
  }

  UmlModel importBytes(Uint8List bytes) {
    clearAllBadges();
    final m = modeler.importBytes(bytes);
    viewport.zoomToFit();
    _safeNotify();
    return m;
  }

  Future<UmlModel> importFile(File file) async => importBytes(await file.readAsBytes());

  void selectElement(String elementId) {
    final el = modeler.elementRegistry.get(elementId);
    if (el != null) modeler.selection.select(el);
  }

  void clearSelection() => modeler.selection.clear();

  void focusElement(String elementId, {double? zoom}) {
    final el = modeler.elementRegistry.get(elementId);
    if (el == null) return;
    modeler.selection.select(el);
    if (zoom != null) viewport.setTransform(pan: viewport.pan, zoom: zoom);
    viewport.scrollToElement(el);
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
            color: backgroundColor ?? theme.accentColor,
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

  void zoomIn() => viewport.setTransform(pan: viewport.pan, zoom: (viewport.zoom * 1.2).clamp(0.1, 4.0));
  void zoomOut() => viewport.setTransform(pan: viewport.pan, zoom: (viewport.zoom / 1.2).clamp(0.1, 4.0));
  void zoomToFit() => viewport.zoomToFit();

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
    if (theme == next) return;
    theme = next;
    final idx = rendererRegistry.renderers.indexWhere((r) => identical(r, _defaultRenderer));
    _defaultRenderer = UmlElementRenderer(umlTheme: next);
    if (idx >= 0) rendererRegistry.replace(_defaultRenderer, atIndex: idx);
    scene.renderCache.clear();
    scene.sceneRevision.value++;
    _safeNotify();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final u in _subs) {
      u();
    }
    _subs.clear();
    _changesController.close();
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    modeler.dispose();
    super.dispose();
  }
}
