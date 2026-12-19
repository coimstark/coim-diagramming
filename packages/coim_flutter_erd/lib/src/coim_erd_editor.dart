import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_erdviewer/erdviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_erd_controller.dart';
import 'erd_inspector_panel.dart';

enum _ErdEditorSourceKind {
  controllerOnly,
  sql,
  json,
  asset,
  memory,
  file,
  schema,
  blank,
}

typedef ErdChromeBuilder =
    Widget Function(BuildContext context, CoimErdController controller);

enum _ErdSideTab { inspector, validation }

/// Responsive native Flutter Entity-Relationship Diagram (ERD) editor adapting
/// cleanly across smartphone (<680px bottom sheet & contextual action bar),
/// tablet (680-1079px), and desktop (>=1080px split workspace).
class CoimErdEditor extends StatefulWidget {
  const CoimErdEditor({
    super.key,
    required CoimErdController this.controller,
    this.theme,
    this.onChanged,
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
  }) : _kind = _ErdEditorSourceKind.controllerOnly,
       sql = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       schema = null,
       dialect = ErdDialect.postgresql;

  const CoimErdEditor.sql(
    String this.sql, {
    super.key,
    this.dialect = ErdDialect.postgresql,
    this.controller,
    this.theme,
    this.onChanged,
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
  }) : _kind = _ErdEditorSourceKind.sql,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       schema = null;

  const CoimErdEditor.json(
    String this.json, {
    super.key,
    this.controller,
    this.theme,
    this.onChanged,
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
  }) : _kind = _ErdEditorSourceKind.json,
       dialect = ErdDialect.postgresql,
       sql = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       schema = null;

  const CoimErdEditor.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.dialect = ErdDialect.postgresql,
    this.controller,
    this.theme,
    this.onChanged,
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
  }) : _kind = _ErdEditorSourceKind.asset,
       sql = null,
       json = null,
       bytes = null,
       file = null,
       schema = null;

  const CoimErdEditor.memory(
    Uint8List this.bytes, {
    super.key,
    this.dialect = ErdDialect.postgresql,
    this.controller,
    this.theme,
    this.onChanged,
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
  }) : _kind = _ErdEditorSourceKind.memory,
       sql = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       file = null,
       schema = null;

  const CoimErdEditor.file(
    File this.file, {
    super.key,
    this.dialect = ErdDialect.postgresql,
    this.controller,
    this.theme,
    this.onChanged,
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
  }) : _kind = _ErdEditorSourceKind.file,
       sql = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       schema = null;

  const CoimErdEditor.schema(
    ErdSchemaDocument this.schema, {
    super.key,
    this.controller,
    this.theme,
    this.onChanged,
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
  }) : _kind = _ErdEditorSourceKind.schema,
       dialect = ErdDialect.postgresql,
       sql = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimErdEditor.blank({
    super.key,
    this.dialect = ErdDialect.postgresql,
    this.controller,
    this.theme,
    this.onChanged,
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
  }) : _kind = _ErdEditorSourceKind.blank,
       sql = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       schema = null;

  final _ErdEditorSourceKind _kind;
  final CoimErdController? controller;
  final String? sql;
  final String? json;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final ErdSchemaDocument? schema;
  final ErdDialect dialect;
  final ErdThemeData? theme;
  final void Function(ErdDocumentChangeEvent event)? onChanged;
  final void Function(ErdTable table)? onTableTap;
  final void Function(ErdTable table, ErdColumn column)? onColumnTap;
  final void Function(ErdRelationship relationship)? onRelationshipTap;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> selected)? onSelectionChanged;
  final void Function(Object error)? onError;
  final List<DiagramElementRenderer> customRenderers;
  final bool readOnly;
  final bool showToolbar;
  final bool showInspector;
  final bool showMinimap;
  final Widget? headerTrailing;
  final CustomPainter? canvasForegroundPainter;
  final DiagramOverlayLayerBuilder? canvasOverlayBuilder;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;
  final ErdChromeBuilder? toolbarBuilder;
  final ErdChromeBuilder? inspectorBuilder;

  @override
  State<CoimErdEditor> createState() => _CoimErdEditorState();
}

class _CoimErdEditorState extends State<CoimErdEditor> {
  late CoimErdController _controller;
  bool _ownsController = false;
  StreamSubscription<ErdDocumentChangeEvent>? _changeSub;
  void Function()? _selUnsub;
  bool _showSearch = false;
  bool _showInspectorDrawer = true;
  bool _isLoading = false;
  Object? _error;
  int _loadToken = 0;
  _ErdSideTab _sideTab = _ErdSideTab.inspector;

  @override
  void initState() {
    super.initState();
    _initController();
    _bindChanges();
    _loadSource();
  }

  void _initController() {
    _selUnsub?.call();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        CoimErdController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          readOnly: widget.readOnly,
        );
    if (widget.theme != null && widget.theme != _controller.theme) {
      _controller.updateTheme(widget.theme!, notify: false);
    }
    _selUnsub = _controller.modeler.eventBus.on('selection.changed', (_) {
      widget.onSelectionChanged?.call(_controller.selection.selectedElements);
      return null;
    });
  }

  void _bindChanges() {
    _changeSub?.cancel();
    _changeSub = _controller.changes.listen((e) => widget.onChanged?.call(e));
  }

  void _loadSource() {
    final token = ++_loadToken;
    _error = null;
    try {
      switch (widget._kind) {
        case _ErdEditorSourceKind.controllerOnly:
          if (_controller.document == null) {
            _controller.createBlankSchema(dialect: widget.dialect);
          }
        case _ErdEditorSourceKind.blank:
          if (_controller.document == null) {
            _controller.createBlankSchema(dialect: widget.dialect);
          }
        case _ErdEditorSourceKind.sql:
          _controller.importSql(widget.sql!, dialect: widget.dialect);
        case _ErdEditorSourceKind.json:
          _controller.importJson(widget.json!);
        case _ErdEditorSourceKind.memory:
          final text = utf8.decode(widget.bytes!);
          if (text.trimLeft().startsWith('{')) {
            _controller.importJson(text);
          } else {
            _controller.importSql(text, dialect: widget.dialect);
          }
        case _ErdEditorSourceKind.schema:
          _controller.importSchema(widget.schema!);
        case _ErdEditorSourceKind.file:
          _isLoading = true;
          widget.file!
              .readAsString()
              .then((text) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  try {
                    if (text.trimLeft().startsWith('{')) {
                      _controller.importJson(text);
                    } else {
                      _controller.importSql(text, dialect: widget.dialect);
                    }
                  } catch (err) {
                    _error = err;
                    widget.onError?.call(err);
                  }
                });
              })
              .catchError((Object err) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _error = err;
                });
                widget.onError?.call(err);
              });
        case _ErdEditorSourceKind.asset:
          _isLoading = true;
          final bundle = widget.assetBundle ?? rootBundle;
          bundle
              .loadString(widget.assetPath!)
              .then((text) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  try {
                    if (text.trimLeft().startsWith('{')) {
                      _controller.importJson(text);
                    } else {
                      _controller.importSql(text, dialect: widget.dialect);
                    }
                  } catch (err) {
                    _error = err;
                    widget.onError?.call(err);
                  }
                });
              })
              .catchError((Object err) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _error = err;
                });
                widget.onError?.call(err);
              });
      }
    } catch (err) {
      _error = err;
      widget.onError?.call(err);
    }
  }

  @override
  void didUpdateWidget(covariant CoimErdEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _changeSub?.cancel();
      if (_ownsController) _controller.dispose();
      _initController();
      _bindChanges();
      _loadSource();
      return;
    } else if (oldWidget.onChanged != widget.onChanged) {
      _bindChanges();
    }
    if (widget.theme != null && widget.theme != _controller.theme) {
      _controller.updateTheme(widget.theme!, notify: false);
    }
    if (oldWidget.readOnly != widget.readOnly) {
      _controller.readOnly = widget.readOnly;
    }
    final sourceChanged =
        oldWidget._kind != widget._kind ||
        oldWidget.sql != widget.sql ||
        oldWidget.json != widget.json ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.bytes != widget.bytes ||
        oldWidget.file?.path != widget.file?.path ||
        !identical(oldWidget.schema, widget.schema) ||
        oldWidget.dialect != widget.dialect;
    if (sourceChanged) {
      _loadSource();
    }
  }

  @override
  void dispose() {
    _loadToken++;
    _changeSub?.cancel();
    _selUnsub?.call();
    _selUnsub = null;
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator.adaptive());
    }
    if (_error != null) {
      return widget.errorBuilder?.call(context, _error!) ??
          Center(child: Text('Failed to load ERD: $_error'));
    }

    final ctrl = _controller;
    final theme = widget.theme ?? ctrl.theme;
    final l10n = ErdLocalizations.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isPhone = constraints.maxWidth < 680;
        return AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            ctrl,
            ctrl.interaction,
            ctrl.viewport,
          ]),
          builder: (context, _) {
            if (!ctrl.hasDocument && widget.emptyBuilder != null) {
              return widget.emptyBuilder!(context);
            }
            return Column(
              children: <Widget>[
                if (widget.showToolbar)
                  widget.toolbarBuilder?.call(context, ctrl) ??
                      _buildToolbar(context, ctrl, l10n, isPhone),
                Expanded(
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          clipBehavior: Clip.hardEdge,
                          children: <Widget>[
                            DiagramCanvasWidget(
                              diagram: ctrl.modeler.diagram,
                              viewportController: ctrl.viewport,
                              sceneController: ctrl.scene,
                              interactionController: ctrl.interaction,
                              rendererRegistry: ctrl.rendererRegistry,
                              overlayController: ctrl.overlays,
                              theme: theme.diagramTheme,
                              readOnly: ctrl.readOnly,
                              foregroundPainter: widget.canvasForegroundPainter,
                              overlayBuilder: widget.canvasOverlayBuilder,
                              onElementTap: (el) {
                                widget.onElementTap?.call(el);
                                final bo = el.businessObject;
                                if (bo is ErdTable) {
                                  widget.onTableTap?.call(bo);
                                } else if (bo is ErdRelationship) {
                                  widget.onRelationshipTap?.call(bo);
                                }
                              },
                              onElementTapWithPosition: (el, diagramPos) {
                                final bo = el.businessObject;
                                if (bo is ErdTable && el is DiagramShape) {
                                  final col = ErdElementRenderer.hitTestColumn(
                                    el,
                                    DiagramPoint(diagramPos.dx, diagramPos.dy),
                                  );
                                  if (col != null) {
                                    ctrl.selectColumn(bo.id, col.id);
                                    widget.onColumnTap?.call(bo, col);
                                  } else {
                                    ctrl.clearSelectedColumn();
                                  }
                                }
                              },
                              onElementDoubleTap: (_) {
                                if (isPhone) _openInspectorSheet(context, ctrl);
                              },
                              onRequestSearch: () =>
                                  setState(() => _showSearch = !_showSearch),
                              canResizePredicate:
                                  ctrl.modeler.erdRules.canResize,
                              canMovePredicate: ctrl.modeler.erdRules.canMove,
                            ),
                            if (_showSearch)
                              Positioned(
                                top: 12,
                                right: 12,
                                child: CoimErdSearchOverlay(
                                  target: ctrl,
                                  onClose: () =>
                                      setState(() => _showSearch = false),
                                ),
                              ),
                            if (widget.showMinimap && !isPhone)
                              Positioned(
                                left: 12,
                                bottom: 12,
                                child: DiagramMinimap(
                                  scene: ctrl.scene,
                                  viewport: ctrl.viewport,
                                  width: 156,
                                  height: 104,
                                ),
                              ),
                            if (isPhone && ctrl.primarySelection != null)
                              Positioned(
                                left: 12,
                                right: 12,
                                bottom: 10,
                                child: _PhoneContextBar(
                                  controller: ctrl,
                                  onInspect: () =>
                                      _openInspectorSheet(context, ctrl),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (widget.showInspector &&
                          !isPhone &&
                          _showInspectorDrawer)
                        SizedBox(
                          width: 310,
                          child:
                              widget.inspectorBuilder?.call(context, ctrl) ??
                              Material(
                            elevation: 1,
                            color: Theme.of(context).colorScheme.surface,
                            child: Column(
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: SegmentedButton<_ErdSideTab>(
                                    segments: <ButtonSegment<_ErdSideTab>>[
                                      const ButtonSegment<_ErdSideTab>(
                                        value: _ErdSideTab.inspector,
                                        label: Text('Inspector'),
                                        icon: Icon(Icons.tune, size: 15),
                                      ),
                                      ButtonSegment<_ErdSideTab>(
                                        value: _ErdSideTab.validation,
                                        label: Text(l10n.validation),
                                        icon: const Icon(Icons.rule, size: 15),
                                      ),
                                    ],
                                    selected: <_ErdSideTab>{_sideTab},
                                    onSelectionChanged: (s) =>
                                        setState(() => _sideTab = s.first),
                                  ),
                                ),
                                Expanded(
                                  child: ErdInspectorPanel(
                                    controller: ctrl,
                                    showValidation:
                                        _sideTab == _ErdSideTab.validation,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildToolbar(
    BuildContext context,
    CoimErdController ctrl,
    ErdLocalizations l10n,
    bool isPhone,
  ) {
    return Material(
      elevation: 2,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: <Widget>[
            IconButton(
              tooltip: 'Undo',
              icon: const Icon(Icons.undo, size: 18),
              onPressed: !ctrl.readOnly && ctrl.canUndo ? ctrl.undo : null,
            ),
            IconButton(
              tooltip: 'Redo',
              icon: const Icon(Icons.redo, size: 18),
              onPressed: !ctrl.readOnly && ctrl.canRedo ? ctrl.redo : null,
            ),
            if (!ctrl.readOnly) ...<Widget>[
              const VerticalDivider(width: 10),
              TextButton.icon(
                icon: const Icon(Icons.table_chart_outlined, size: 16),
                label: Text(l10n.addTable),
                onPressed: ctrl.addTable,
              ),
              TextButton.icon(
                icon: const Icon(Icons.sticky_note_2_outlined, size: 16),
                label: Text(l10n.addNote),
                onPressed: ctrl.addNote,
              ),
              TextButton.icon(
                icon: const Icon(Icons.workspaces_outline, size: 16),
                label: Text(l10n.addGroup),
                onPressed: ctrl.addGroup,
              ),
            ],
            const VerticalDivider(width: 10),
            IconButton(
              tooltip: l10n.autoLayout,
              icon: const Icon(Icons.account_tree_outlined, size: 18),
              onPressed: ctrl.readOnly ? null : ctrl.runAutoLayout,
            ),
            IconButton(
              tooltip: 'Export SQL',
              icon: const Icon(Icons.code, size: 18),
              onPressed: () => _showSqlDialog(context, ctrl),
            ),
            IconButton(
              tooltip: l10n.search,
              icon: const Icon(Icons.search, size: 18),
              onPressed: () => setState(() => _showSearch = !_showSearch),
            ),
            IconButton(
              tooltip: l10n.zoomToFit,
              icon: const Icon(Icons.fit_screen, size: 18),
              onPressed: ctrl.viewport.zoomToFit,
            ),
            if (widget.headerTrailing != null) ...<Widget>[
              const VerticalDivider(width: 10),
              widget.headerTrailing!,
            ],
            if (!isPhone && widget.showInspector)
              IconButton(
                tooltip: 'Toggle inspector',
                icon: const Icon(Icons.view_sidebar_outlined, size: 18),
                onPressed: () => setState(
                  () => _showInspectorDrawer = !_showInspectorDrawer,
                ),
              ),
            if (isPhone && widget.showInspector)
              IconButton(
                tooltip: 'Inspector & Validation',
                icon: const Icon(Icons.tune, size: 18),
                onPressed: () => _openInspectorSheet(context, ctrl),
              ),
          ],
        ),
      ),
    );
  }

  void _openInspectorSheet(BuildContext context, CoimErdController ctrl) {
    final l10n = ErdLocalizations.of(context);
    var tab = _sideTab;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.35,
          maxChildSize: 0.92,
          builder: (_, _) => Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                child: SegmentedButton<_ErdSideTab>(
                  segments: <ButtonSegment<_ErdSideTab>>[
                    const ButtonSegment<_ErdSideTab>(
                      value: _ErdSideTab.inspector,
                      label: Text('Inspector'),
                      icon: Icon(Icons.tune, size: 15),
                    ),
                    ButtonSegment<_ErdSideTab>(
                      value: _ErdSideTab.validation,
                      label: Text(l10n.validation),
                      icon: const Icon(Icons.rule, size: 15),
                    ),
                  ],
                  selected: <_ErdSideTab>{tab},
                  onSelectionChanged: (s) =>
                      setSheetState(() => tab = s.first),
                ),
              ),
              Expanded(
                child: ErdInspectorPanel(
                  controller: ctrl,
                  showValidation: tab == _ErdSideTab.validation,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSqlDialog(
    BuildContext context,
    CoimErdController ctrl,
  ) async {
    var dialect = ctrl.document?.dialect ?? ErdDialect.postgresql;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final ddl = ctrl.exportSql(dialect: dialect);
          return AlertDialog(
            title: const Text('Export SQL DDL'),
            content: SizedBox(
              width: 560,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DropdownButton<ErdDialect>(
                    value: dialect,
                    items: ErdDialect.values
                        .where((d) => d != ErdDialect.generic)
                        .map(
                          (d) =>
                              DropdownMenuItem(value: d, child: Text(d.name)),
                        )
                        .toList(),
                    onChanged: (d) {
                      if (d != null) setState(() => dialect = d);
                    },
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        ddl,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: ddl));
                  Navigator.of(ctx).pop();
                },
                child: const Text('Copy SQL'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PhoneContextBar extends StatelessWidget {
  const _PhoneContextBar({required this.controller, required this.onInspect});

  final CoimErdController controller;
  final VoidCallback onInspect;

  @override
  Widget build(BuildContext context) {
    final bo = controller.primarySelection?.businessObject;
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(14),
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (bo is ErdTable && !controller.readOnly)
              TextButton.icon(
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Col'),
                onPressed: () => controller.modeling.addColumn(
                  bo.id,
                  name: 'col_${bo.columns.length + 1}',
                  dataType: 'VARCHAR(120)',
                ),
              ),
            TextButton.icon(
              icon: const Icon(Icons.tune, size: 16),
              label: const Text('Inspect'),
              onPressed: onInspect,
            ),
            if (!controller.readOnly)
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: controller.deleteSelected,
              ),
          ],
        ),
      ),
    );
  }
}
