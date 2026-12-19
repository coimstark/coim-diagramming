import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_mindmapviewer/mindmapviewer.dart';
import 'package:coim_mindmap_modeler/coim_mindmap_modeler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class CoimMindMapController extends ChangeNotifier {
  CoimMindMapController({
    MindMapThemeData? theme,
    List<DiagramElementRenderer> customRenderers =
        const <DiagramElementRenderer>[],
    bool readOnly = false,
  }) : theme = theme ?? MindMapThemeData.light(),
       _readOnly = readOnly {
    modeler = HeadlessMindMapModeler();
    viewport = DiagramViewportController(
      canvas: modeler.canvas,
      eventBus: modeler.eventBus,
    );
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    _defaultRenderer = MindMapElementRenderer(mmTheme: this.theme);
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[
        _defaultRenderer,
        ...customRenderers,
      ],
    );
    interaction = DiagramInteractionController(
      diagram: modeler.diagram,
      scene: scene,
      viewport: viewport,
      readOnly: readOnly,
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
          if (event.type == 'commandStack.changed' ||
              event.type == 'import.done' ||
              event.type == 'elements.changed') {
            final doc = modeler.document;
            if (doc != null && !_changesController.isClosed) {
              _changesController.add(doc);
            }
          }
          notifyListeners();
          return null;
        },
      ),
    );
  }

  MindMapThemeData theme;
  bool _readOnly;
  bool _outlineMode = false;
  bool _disposed = false;
  final List<void Function()> _subs = <void Function()>[];
  final Set<String> _badgeIds = <String>{};
  final StreamController<MindMapDocument> _changesController =
      StreamController<MindMapDocument>.broadcast();

  late final HeadlessMindMapModeler modeler;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late MindMapElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;

  Stream<MindMapDocument> get changes => _changesController.stream;
  MindMapDocument? get document => modeler.document;
  bool get hasDocument =>
      modeler.document != null && modeler.elementRegistry.length > 0;
  MindMapModeling get modeling => modeler.mindMapModeling;
  Selection get selection => modeler.selection;

  bool get outlineMode => _outlineMode;
  set outlineMode(bool v) {
    if (_outlineMode == v) return;
    _outlineMode = v;
    if (!_disposed) notifyListeners();
  }

  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  bool get readOnly => _readOnly;
  set readOnly(bool v) {
    if (_readOnly == v) return;
    _readOnly = v;
    interaction.readOnly = v;
    if (!_disposed) notifyListeners();
  }

  String? get selectedElementId =>
      modeler.selection.selectedElements.firstOrNull?.id;

  MindMapRelationship? get selectedRelationship {
    final el = modeler.selection.selectedElements.firstOrNull;
    if (el?.businessObject is MindMapRelationship) {
      return el!.businessObject! as MindMapRelationship;
    }
    return null;
  }

  String get selectedTopicId {
    final el = modeler.selection.selectedElements.firstOrNull;
    if (el != null && el.businessObject is MindMapTopic) {
      return el.id;
    }
    return modeler.document?.root.id ?? 'root';
  }

  void createBlankMindMap({
    String rootTitle = 'Central Topic',
    MindMapLayoutMode mode = MindMapLayoutMode.balancedTree,
  }) {
    clearAllBadges();
    modeler.createBlankMindMap(rootTitle: rootTitle, mode: mode);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
  }

  void importDocument(MindMapDocument doc) {
    clearAllBadges();
    modeler.importDocument(doc);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
  }

  MindMapDocument importJson(String json) {
    clearAllBadges();
    final d = modeler.importJson(json);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  MindMapDocument importMarkdown(String md) {
    clearAllBadges();
    final d = modeler.importMarkdown(md);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  MindMapDocument importOpml(String opml) {
    clearAllBadges();
    final d = modeler.importOpml(opml);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  MindMapDocument importFreeMind(String xml) {
    clearAllBadges();
    final d = modeler.importFreeMind(xml);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  MindMapDocument importBytes(Uint8List bytes) {
    clearAllBadges();
    final d = modeler.importBytes(bytes);
    viewport.zoomToFit();
    if (!_disposed) notifyListeners();
    return d;
  }

  Future<MindMapDocument> importFile(File file) async {
    final bytes = await file.readAsBytes();
    return importBytes(bytes);
  }

  bool selectElement(String elementId, {bool add = false}) {
    final el = modeler.elementRegistry.get(elementId);
    if (el == null) return false;
    modeler.selection.select(el, add: add);
    return true;
  }

  void clearSelection() => modeler.selection.clear();

  bool focusElement(String elementId, {bool select = true}) {
    final el = modeler.elementRegistry.get(elementId);
    if (el == null) return false;
    if (select) modeler.selection.select(el);
    viewport.scrollToElement(el);
    return true;
  }

  void setBadge(
    String elementId, {
    required String text,
    Color? backgroundColor,
    Color? textColor,
    Alignment alignment = Alignment.topRight,
    Offset offset = const Offset(-6, -10),
  }) {
    final overlayId = 'mm_badge_$elementId';
    _badgeIds.add(overlayId);
    overlays.add(
      DiagramOverlayEntry(
        id: overlayId,
        elementId: elementId,
        alignment: alignment,
        offset: offset,
        builder: (_, _) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: backgroundColor ?? theme.diagramTheme.selectionColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: textColor ?? Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  void removeBadge(String elementId) {
    final overlayId = 'mm_badge_$elementId';
    _badgeIds.remove(overlayId);
    overlays.remove(overlayId);
  }

  void clearAllBadges() {
    if (_badgeIds.isEmpty) return;
    for (final id in _badgeIds.toList(growable: false)) {
      overlays.remove(id);
    }
    _badgeIds.clear();
  }

  void updateTheme(MindMapThemeData nextTheme) {
    if (theme == nextTheme) return;
    theme = nextTheme;
    rendererRegistry.unregister(_defaultRenderer);
    _defaultRenderer = MindMapElementRenderer(mmTheme: theme);
    rendererRegistry.register(_defaultRenderer);
    scene.renderCache.clear();
    scene.sceneRevision.value++;
    if (!_disposed) notifyListeners();
  }

  List<MindMapValidationIssue> validate() => modeler.validate();
  void undo() => modeler.undo();
  void redo() => modeler.redo();
  void zoomIn() => viewport.zoomByFactor(1.2);
  void zoomOut() => viewport.zoomByFactor(1 / 1.2);
  void zoomToFit() => viewport.zoomToFit();

  String exportJson({bool pretty = true}) => modeler.exportJson(pretty: pretty);
  String exportOpml() => modeler.exportOpml();
  String exportMarkdown() => modeler.exportMarkdown();
  String exportFreeMind() => modeler.exportFreeMind();
  String exportSvg({bool dark = false}) => modeler.exportSvg(dark: dark);
  Future<Uint8List> exportPng() =>
      const MindMapPngExporter().exportScene(modeler.diagram, theme: theme);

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
