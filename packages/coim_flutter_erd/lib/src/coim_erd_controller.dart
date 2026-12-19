import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_erd_modeler/coim_erd_modeler.dart';
import 'package:coim_flutter_erdviewer/erdviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Change event emitted by [CoimErdController] on schema/graph edits.
final class ErdDocumentChangeEvent {
  const ErdDocumentChangeEvent({
    required this.command,
    required this.isUndo,
    required this.isRedo,
  });

  final String command;
  final bool isUndo;
  final bool isRedo;
}

/// Public controller coordinating a full native ERD editing session.
class CoimErdController extends ChangeNotifier implements ErdSearchTarget {
  CoimErdController({
    ErdThemeData? theme,
    List<DiagramElementRenderer> customRenderers =
        const <DiagramElementRenderer>[],
    bool readOnly = false,
    int maxHistoryLength = 500,
  }) : theme = theme ?? ErdThemeData.light(),
       _readOnly = readOnly {
    modeler = HeadlessErdModeler(maxHistoryLength: maxHistoryLength);
    viewport = DiagramViewportController(
      canvas: modeler.canvas,
      eventBus: modeler.eventBus,
    );
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    _defaultRenderer = ErdElementRenderer(erdTheme: this.theme);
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
      canResizePredicate: modeler.erdRules.canResize,
      canMovePredicate: modeler.erdRules.canMove,
    );

    _subscriptions.add(
      modeler.eventBus.on('commandStack.changed', (event) {
        final trigger = event['trigger'] as String? ?? 'execute';
        _changesController.add(
          ErdDocumentChangeEvent(
            command: event['command'] as String? ?? trigger,
            isUndo: trigger == 'undo',
            isRedo: trigger == 'redo',
          ),
        );
        _syncRenderer();
        notifyListeners();
        return null;
      }),
    );
    _subscriptions.add(
      modeler.eventBus.onMany(
        const <String>['selection.changed', 'import.done'],
        (_) {
          if (!_disposed) notifyListeners();
          return null;
        },
      ),
    );
  }

  ErdThemeData theme;
  bool _readOnly;
  bool _disposed = false;
  String? _selectedColumnKey;

  late final HeadlessErdModeler modeler;
  @override
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late ErdElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;

  final List<void Function()> _subscriptions = <void Function()>[];
  final StreamController<ErdDocumentChangeEvent> _changesController =
      StreamController<ErdDocumentChangeEvent>.broadcast();

  @override
  ErdSchemaDocument? get document => modeler.document;
  bool get hasDocument =>
      modeler.document != null && modeler.elementRegistry.length > 0;
  @override
  DiagramSearch get search => modeler.search;
  @override
  Selection get selection => modeler.selection;
  ErdModeling get modeling => modeler.erdModeling;
  Stream<ErdDocumentChangeEvent> get changes => _changesController.stream;
  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  List<DiagramElement> get selectedElements =>
      modeler.selection.selectedElements;
  DiagramElement? get primarySelection =>
      selectedElements.isEmpty ? null : selectedElements.first;
  String? get selectedColumnKey => _selectedColumnKey;
  ErdModelingMode get modelingMode =>
      modeler.document?.modelingMode ?? ErdModelingMode.physical;

  bool get readOnly => _readOnly;
  set readOnly(bool value) {
    if (_readOnly == value) return;
    _readOnly = value;
    interaction.readOnly = value;
    notifyListeners();
  }

  Future<void> importBytes(
    Uint8List bytes, {
    ErdDialect dialect = ErdDialect.postgresql,
    String documentName = 'Imported Schema',
    bool autoLayout = true,
  }) async {
    final text = utf8.decode(bytes);
    if (text.trimLeft().startsWith('{')) {
      importJson(text);
    } else {
      importSql(
        text,
        dialect: dialect,
        documentName: documentName,
        autoLayout: autoLayout,
      );
    }
  }

  void createBlankSchema({
    String name = 'New Schema',
    ErdDialect dialect = ErdDialect.postgresql,
  }) {
    _selectedColumnKey = null;
    clearAllBadges();
    modeler.createBlankSchema(name: name, dialect: dialect);
    _syncRenderer();
    viewport.zoomToFit();
    notifyListeners();
  }

  ErdSqlParseResult importSql(
    String sql, {
    ErdDialect dialect = ErdDialect.postgresql,
    String documentName = 'Imported Schema',
    bool autoLayout = true,
  }) {
    _selectedColumnKey = null;
    clearAllBadges();
    final res = modeler.importSql(
      sql,
      dialect: dialect,
      documentName: documentName,
      autoLayout: autoLayout,
    );
    _syncRenderer();
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  ErdSchemaDocument importJson(String jsonStr) {
    _selectedColumnKey = null;
    clearAllBadges();
    final doc = modeler.importJson(jsonStr);
    _syncRenderer();
    viewport.zoomToFit();
    notifyListeners();
    return doc;
  }

  void importSchema(ErdSchemaDocument doc) {
    _selectedColumnKey = null;
    clearAllBadges();
    modeler.importSchema(doc);
    _syncRenderer();
    viewport.zoomToFit();
    notifyListeners();
  }

  Future<void> importFile(
    File file, {
    ErdDialect dialect = ErdDialect.postgresql,
    bool autoLayout = true,
  }) async {
    final text = await file.readAsString();
    if (text.trimLeft().startsWith('{')) {
      importJson(text);
    } else {
      importSql(text, dialect: dialect, autoLayout: autoLayout);
    }
  }

  ErdTable addTable({String? name, DiagramPoint? position}) {
    final doc = document;
    final idx = (doc?.tables.length ?? 0) + 1;
    final center = position ?? viewport.visibleDiagramRect.exactMid;
    final table = modeling.createTable(
      name: name ?? 'table_$idx',
      x: center.x - 110 + (idx % 3) * 24,
      y: center.y - 60 + (idx % 3) * 24,
    );
    final el = modeler.elementRegistry.get(table.id);
    if (el != null) modeler.selection.select(el);
    return table;
  }

  ErdNote addNote({String text = 'Schema note', DiagramPoint? position}) {
    final center = position ?? viewport.visibleDiagramRect.exactMid;
    final note = modeling.createNote(
      text: text,
      x: center.x - 90,
      y: center.y - 45,
    );
    final el = modeler.elementRegistry.get(note.id);
    if (el != null) modeler.selection.select(el);
    return note;
  }

  ErdGroup addGroup({String name = 'Domain Group', DiagramPoint? position}) {
    final center = position ?? viewport.visibleDiagramRect.exactMid;
    final grp = modeling.createGroup(
      name: name,
      x: center.x - 200,
      y: center.y - 140,
    );
    final el = modeler.elementRegistry.get(grp.id);
    if (el != null) modeler.selection.select(el);
    return grp;
  }

  void deleteSelected() {
    final selected = List<DiagramElement>.of(selectedElements);
    if (selected.isEmpty) return;
    for (final el in selected) {
      final bo = el.businessObject;
      if (bo is ErdTable) {
        modeling.deleteTable(bo.id);
      } else if (bo is ErdRelationship) {
        modeling.deleteRelationship(bo.id);
      } else if (bo is ErdNote) {
        modeling.deleteNote(bo.id);
      } else if (bo is ErdGroup) {
        modeling.deleteGroup(bo.id);
      }
    }
    _selectedColumnKey = null;
  }

  void selectTable(String tableId) {
    final el = modeler.elementRegistry.get(tableId);
    if (el != null) {
      _selectedColumnKey = null;
      modeler.selection.select(el);
      _syncRenderer();
      notifyListeners();
    }
  }

  void clearSelection() {
    _selectedColumnKey = null;
    modeler.selection.clear();
    _syncRenderer();
    notifyListeners();
  }

  void highlightRelatedTables(String tableId) {
    final doc = modeler.document;
    if (doc == null) return;
    for (final t in doc.tables) {
      modeler.canvas.removeMarker(t.id, 'active');
    }
    modeler.canvas.addMarker(tableId, 'active');
    for (final rel in doc.relationships) {
      if (rel.sourceTableId == tableId) {
        modeler.canvas.addMarker(rel.targetTableId, 'active');
      } else if (rel.targetTableId == tableId) {
        modeler.canvas.addMarker(rel.sourceTableId, 'active');
      }
    }
    notifyListeners();
  }

  void zoomIn([double factor = 1.25]) => viewport.zoomByFactor(factor);
  void zoomOut([double factor = 1.25]) => viewport.zoomByFactor(1 / factor);
  void zoomToFit() => viewport.zoomToFit();
  void centerOnTable(String tableId) {
    final el = modeler.elementRegistry.get(tableId);
    if (el != null) viewport.scrollToElement(el);
  }

  @override
  void selectColumn(String tableId, String columnId) {
    _selectedColumnKey = '$tableId::$columnId';
    final tblEl = modeler.elementRegistry.get(tableId);
    if (tblEl != null) {
      modeler.selection.select(tblEl);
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

  void clearHighlightedTables() {
    final doc = modeler.document;
    if (doc == null) return;
    for (final t in doc.tables) {
      modeler.canvas.removeMarker(t.id, 'active');
    }
    notifyListeners();
  }

  void focusTable(String tableId, {double? zoom}) {
    final el = modeler.elementRegistry.get(tableId);
    if (el == null) return;
    _selectedColumnKey = null;
    modeler.selection.select(el);
    if (zoom != null) viewport.setTransform(pan: viewport.pan, zoom: zoom);
    viewport.scrollToElement(el);
    _syncRenderer();
    notifyListeners();
  }

  void focusColumn(String tableId, String columnId, {double? zoom}) {
    final el = modeler.elementRegistry.get(tableId);
    if (el == null) return;
    _selectedColumnKey = '$tableId::$columnId';
    modeler.selection.select(el);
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

  void setModelingMode(ErdModelingMode mode) {
    if (document == null) return;
    modeling.setModelingMode(mode);
    _syncRenderer();
    notifyListeners();
  }

  void runAutoLayout() {
    if (document == null) return;
    modeler.runAutoLayout();
    viewport.zoomToFit();
    notifyListeners();
  }

  List<ErdValidationIssue> validate() => modeler.validate();

  void undo() => modeler.undo();
  void redo() => modeler.redo();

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
      modelingMode: modelingMode,
      selectedColumnKey: _selectedColumnKey,
    );
    rendererRegistry.replace(_defaultRenderer, atIndex: idx);
    scene.renderCache.clear();
    scene.sceneRevision.value++;
  }

  String exportSql({ErdDialect? dialect}) =>
      modeler.exportSql(dialect: dialect);
  String exportJson({bool pretty = true}) => modeler.exportJson(pretty: pretty);
  String exportSvg({
    ErdSvgExportOptions options = const ErdSvgExportOptions(),
  }) => modeler.exportSvg(options: options);

  Future<Uint8List> exportPng({double pixelRatio = 2.0}) =>
      const ErdPngExporter().exportScene(
        modeler.diagram,
        theme: theme,
        modelingMode: modelingMode,
        pixelRatio: pixelRatio,
      );

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final cancel in _subscriptions) {
      cancel();
    }
    _subscriptions.clear();
    _changesController.close();
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    modeler.dispose();
    super.dispose();
  }
}
