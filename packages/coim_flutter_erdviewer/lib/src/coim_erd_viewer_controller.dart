import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_erd_core/coim_erd_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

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
    List<DiagramElementRenderer> customRenderers =
        const <DiagramElementRenderer>[],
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
  bool get hasDocument =>
      viewer.document != null && viewer.elementRegistry.length > 0;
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
    clearAllBadges();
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
    clearAllBadges();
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
    clearAllBadges();
    viewer.importBytes(bytes, dialect: dialect);
    _syncRenderer();
    viewport.zoomToFit();
    notifyListeners();
  }

  Future<void> importFile(
    File file, {
    ErdDialect dialect = ErdDialect.postgresql,
  }) async {
    final bytes = await file.readAsBytes();
    importBytes(bytes, dialect: dialect);
  }

  void importSchema(ErdSchemaDocument doc) {
    _selectedColumnKey = null;
    clearAllBadges();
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

  void clearHighlightedTables() {
    final doc = viewer.document;
    if (doc == null) return;
    for (final t in doc.tables) {
      viewer.canvas.removeMarker(t.id, 'active');
    }
    notifyListeners();
  }

  void selectTable(String tableId) {
    final el = viewer.elementRegistry.get(tableId);
    if (el != null) {
      _selectedColumnKey = null;
      viewer.selection.select(el);
      _syncRenderer();
      notifyListeners();
    }
  }

  void clearSelection() {
    _selectedColumnKey = null;
    viewer.selection.clear();
    _syncRenderer();
    notifyListeners();
  }

  void focusTable(String tableId, {double? zoom}) {
    final el = viewer.elementRegistry.get(tableId);
    if (el == null) return;
    _selectedColumnKey = null;
    viewer.selection.select(el);
    if (zoom != null) viewport.setTransform(pan: viewport.pan, zoom: zoom);
    viewport.scrollToElement(el);
    _syncRenderer();
    notifyListeners();
  }

  void focusColumn(String tableId, String columnId, {double? zoom}) {
    final el = viewer.elementRegistry.get(tableId);
    if (el == null) return;
    _selectedColumnKey = '$tableId::$columnId';
    viewer.selection.select(el);
    if (zoom != null) viewport.setTransform(pan: viewport.pan, zoom: zoom);
    viewport.scrollToElement(el);
    _syncRenderer();
    notifyListeners();
  }

  final Set<String> _badgeIds = <String>{};

  void setTableBadge(
    String tableId,
    String label, {
    Color? backgroundColor,
    Color? foregroundColor,
    Alignment alignment = Alignment.topRight,
  }) {
    final id = 'badge::$tableId';
    _badgeIds.add(id);
    final bg = backgroundColor ?? theme.diagramTheme.selectionColor;
    final fg = foregroundColor ?? Colors.white;
    overlays.add(
      DiagramOverlayEntry(
        id: id,
        elementId: tableId,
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

  void removeTableBadge(String tableId) {
    final id = 'badge::$tableId';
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
