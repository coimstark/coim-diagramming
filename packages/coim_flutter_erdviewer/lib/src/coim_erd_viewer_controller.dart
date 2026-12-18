import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_erd_core/coim_erd_core.dart';
import 'package:flutter/foundation.dart';

import 'erd_element_renderer.dart';
import 'erd_png_exporter.dart';
import 'erd_theme.dart';

/// Shared interface satisfied by both [CoimErdViewerController] and
/// `CoimErdController` so [CoimErdSearchOverlay] works across viewer and editor.
abstract interface class ErdSearchTarget {
  ErdSchemaDocument? get document;
  DiagramSearch get search;
  Selection get selection;
  DiagramViewportController get viewport;
  void selectColumn(String tableId, String columnId);
}

/// Lightweight read-only ERD viewer controller backed strictly by
/// [HeadlessErdViewer] and `coim_diagram_flutter_viewer`.
///
/// Zero editing, modeling, BPMN, or collaboration dependencies.
class CoimErdViewerController extends ChangeNotifier
    implements ErdSearchTarget {
  CoimErdViewerController({
    ErdThemeData? theme,
    bool interactive = true,
    bool enableSelection = true,
  }) : theme = theme ?? ErdThemeData.light(),
       _interactive = interactive,
       _enableSelection = enableSelection {
    viewer = HeadlessErdViewer();
    viewport = DiagramViewportController(
      canvas: viewer.canvas,
      eventBus: viewer.eventBus,
    );
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    _defaultRenderer = ErdElementRenderer(erdTheme: this.theme);
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[_defaultRenderer],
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
        const <String>['selection.changed', 'import.done', 'elements.changed'],
        (_) {
          if (!_disposed) notifyListeners();
          return null;
        },
      ),
    );
  }

  ErdThemeData theme;
  bool _interactive;
  bool _enableSelection;
  bool _disposed = false;
  String? _selectedColumnKey;

  late final HeadlessErdViewer viewer;
  @override
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late ErdElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;
  final List<void Function()> _subscriptions = <void Function()>[];

  @override
  ErdSchemaDocument? get document => viewer.document;
  @override
  DiagramSearch get search => viewer.search;
  @override
  Selection get selection => viewer.selection;
  ErdModelingMode get modelingMode => viewer.modelingMode;
  String? get selectedColumnKey => _selectedColumnKey;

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

  ErdSqlParseResult importSql(
    String sql, {
    ErdDialect dialect = ErdDialect.postgresql,
    String documentName = 'Imported Schema',
  }) {
    _selectedColumnKey = null;
    final res = viewer.importSql(
      sql,
      dialect: dialect,
      documentName: documentName,
    );
    _syncRenderer();
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  ErdSchemaDocument importJson(String jsonStr) {
    _selectedColumnKey = null;
    final doc = viewer.importJson(jsonStr);
    _syncRenderer();
    viewport.zoomToFit();
    notifyListeners();
    return doc;
  }

  void importBytes(
    Uint8List bytes, {
    ErdDialect dialect = ErdDialect.postgresql,
  }) {
    _selectedColumnKey = null;
    viewer.importBytes(bytes, dialect: dialect);
    _syncRenderer();
    viewport.zoomToFit();
    notifyListeners();
  }

  void importSchema(ErdSchemaDocument doc) {
    _selectedColumnKey = null;
    viewer.importSchema(doc);
    _syncRenderer();
    viewport.zoomToFit();
    notifyListeners();
  }

  void setModelingMode(ErdModelingMode mode) {
    viewer.setModelingMode(mode);
    _syncRenderer();
    notifyListeners();
  }

  @override
  void selectColumn(String tableId, String columnId) {
    _selectedColumnKey = '$tableId::$columnId';
    final tblEl = viewer.elementRegistry.get(tableId);
    if (tblEl != null) {
      viewer.selection.select(tblEl);
    }
    _syncRenderer();
    notifyListeners();
  }

  void clearSelectedColumn() {
    if (_selectedColumnKey == null) return;
    _selectedColumnKey = null;
    _syncRenderer();
    notifyListeners();
  }

  void highlightRelatedTables(String tableId) {
    final doc = viewer.document;
    if (doc == null) return;
    for (final t in doc.tables) {
      viewer.canvas.removeMarker(t.id, 'active');
    }
    viewer.canvas.addMarker(tableId, 'active');
    for (final rel in doc.relationships) {
      if (rel.sourceTableId == tableId) {
        viewer.canvas.addMarker(rel.targetTableId, 'active');
      } else if (rel.targetTableId == tableId) {
        viewer.canvas.addMarker(rel.sourceTableId, 'active');
      }
    }
    notifyListeners();
  }

  void updateTheme(ErdThemeData next, {bool notify = true}) {
    theme = next;
    _syncRenderer();
    if (notify) notifyListeners();
  }

  void _syncRenderer() {
    final idx = rendererRegistry.renderers.indexWhere(
      (r) => identical(r, _defaultRenderer),
    );
    _defaultRenderer = ErdElementRenderer(
      erdTheme: theme,
      modelingMode: viewer.modelingMode,
      selectedColumnKey: _selectedColumnKey,
    );
    rendererRegistry.replace(_defaultRenderer, atIndex: idx);
    scene.renderCache.clear();
    scene.sceneRevision.value++;
  }

  List<ErdValidationIssue> validate() => viewer.validate();
  String exportSvg({
    ErdSvgExportOptions options = const ErdSvgExportOptions(),
  }) => viewer.exportSvg(options: options);
  String exportSql({ErdDialect? dialect}) => viewer.exportSql(dialect: dialect);
  String exportJson({bool pretty = true}) => viewer.exportJson(pretty: pretty);

  Future<Uint8List> exportPng({double pixelRatio = 2.0}) =>
      const ErdPngExporter().exportScene(
        viewer.diagramScene,
        theme: theme,
        modelingMode: viewer.modelingMode,
        pixelRatio: pixelRatio,
      );

  void zoomIn() => viewport.zoomByFactor(1.2);
  void zoomOut() => viewport.zoomByFactor(1 / 1.2);
  void zoomToFit({double padding = 40}) => viewport.zoomToFit(padding: padding);

  void centerOnTable(String tableId) {
    final el = viewer.elementRegistry.get(tableId);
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
