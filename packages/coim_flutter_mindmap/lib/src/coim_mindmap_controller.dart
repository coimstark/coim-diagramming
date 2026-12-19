import 'dart:typed_data';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_mindmapviewer/mindmapviewer.dart';
import 'package:coim_mindmap_modeler/coim_mindmap_modeler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class CoimMindMapController extends ChangeNotifier {
  CoimMindMapController({MindMapThemeData? theme, bool readOnly = false})
    : theme = theme ?? MindMapThemeData.light(),
      _readOnly = readOnly {
    modeler = HeadlessMindMapModeler();
    viewport = DiagramViewportController(canvas: modeler.canvas, eventBus: modeler.eventBus);
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    rendererRegistry = DiagramRendererRegistry(initialRenderers: [MindMapElementRenderer(mmTheme: this.theme)]);
    interaction = DiagramInteractionController(
      diagram: modeler.diagram,
      scene: scene,
      viewport: viewport,
      readOnly: readOnly,
    );
    _subs.add(
      modeler.eventBus.onMany(const ['commandStack.changed', 'selection.changed', 'import.done'], (_) {
        if (!_disposed) notifyListeners();
        return null;
      }),
    );
  }

  MindMapThemeData theme;
  bool _readOnly;
  bool _outlineMode = false;
  bool _disposed = false;
  final List<void Function()> _subs = [];
  late final HeadlessMindMapModeler modeler;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late final DiagramOverlayController overlays;

  MindMapDocument? get document => modeler.document;
  MindMapModeling get modeling => modeler.mindMapModeling;
  bool get outlineMode => _outlineMode;
  set outlineMode(bool v) {
    _outlineMode = v;
    notifyListeners();
  }
  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  bool get readOnly => _readOnly;
  set readOnly(bool v) {
    _readOnly = v;
    interaction.readOnly = v;
    notifyListeners();
  }
  String get selectedTopicId =>
      modeler.selection.selectedElements.firstOrNull?.id ?? modeler.document?.root.id ?? 'root';

  void createBlankMindMap({String rootTitle = 'Central Topic'}) {
    modeler.createBlankMindMap(rootTitle: rootTitle);
    viewport.zoomToFit();
    notifyListeners();
  }
  void importDocument(MindMapDocument doc) {
    modeler.importDocument(doc);
    viewport.zoomToFit();
    notifyListeners();
  }
  void undo() => modeler.undo();
  void redo() => modeler.redo();
  String exportOpml() => modeler.exportOpml();
  String exportMarkdown() => modeler.exportMarkdown();
  String exportFreeMind() => modeler.exportFreeMind();
  String exportSvg() => modeler.exportSvg();
  Future<Uint8List> exportPng() => const MindMapPngExporter().exportScene(modeler.diagram, theme: theme);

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
