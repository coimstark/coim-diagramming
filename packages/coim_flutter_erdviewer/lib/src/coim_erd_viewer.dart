import 'dart:convert';
import 'dart:io';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_erd_core/coim_erd_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_erd_search_overlay.dart';
import 'coim_erd_viewer_controller.dart';
import 'erd_element_renderer.dart';
import 'erd_localizations.dart';
import 'erd_theme.dart';

enum _ErdSourceKind { sql, json, asset, memory, file, schema, controllerOnly }

/// Lightweight native Flutter Entity-Relationship Diagram (ERD) viewer with
/// Crow's Foot notation, column-level tap inspection, logical/physical toggle,
/// search, minimap, and optional collaboration overlay/foreground slots.
class CoimErdViewer extends StatefulWidget {
  const CoimErdViewer.sql(
    String this.sql, {
    super.key,
    this.dialect = ErdDialect.postgresql,
    this.modelingMode = ErdModelingMode.physical,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _ErdSourceKind.sql,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       schema = null;

  const CoimErdViewer.json(
    String this.json, {
    super.key,
    this.modelingMode = ErdModelingMode.physical,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _ErdSourceKind.json,
       dialect = ErdDialect.postgresql,
       sql = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       schema = null;

  const CoimErdViewer.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.dialect = ErdDialect.postgresql,
    this.modelingMode = ErdModelingMode.physical,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _ErdSourceKind.asset,
       sql = null,
       json = null,
       bytes = null,
       file = null,
       schema = null;

  const CoimErdViewer.memory(
    Uint8List this.bytes, {
    super.key,
    this.dialect = ErdDialect.postgresql,
    this.modelingMode = ErdModelingMode.physical,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _ErdSourceKind.memory,
       sql = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       file = null,
       schema = null;

  const CoimErdViewer.file(
    File this.file, {
    super.key,
    this.dialect = ErdDialect.postgresql,
    this.modelingMode = ErdModelingMode.physical,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _ErdSourceKind.file,
       sql = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       schema = null;

  const CoimErdViewer.schema(
    ErdSchemaDocument this.schema, {
    super.key,
    this.modelingMode = ErdModelingMode.physical,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _ErdSourceKind.schema,
       dialect = ErdDialect.postgresql,
       sql = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimErdViewer.controller({
    super.key,
    required CoimErdViewerController this.controller,
    this.modelingMode = ErdModelingMode.physical,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onTableTap,
    this.onColumnTap,
    this.onRelationshipTap,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _ErdSourceKind.controllerOnly,
       dialect = ErdDialect.postgresql,
       sql = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       schema = null;

  final _ErdSourceKind _kind;
  final String? sql;
  final String? json;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final ErdSchemaDocument? schema;
  final ErdDialect dialect;
  final ErdModelingMode modelingMode;

  final CoimErdViewerController? controller;
  final ErdThemeData? theme;
  final bool interactive;
  final bool enableSelection;
  final bool showMinimap;
  final bool showZoomControls;
  final bool showSearch;
  final List<DiagramElementRenderer> customRenderers;
  final void Function(ErdTable table)? onTableTap;
  final void Function(ErdTable table, ErdColumn column)? onColumnTap;
  final void Function(ErdRelationship relationship)? onRelationshipTap;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> selected)? onSelectionChanged;
  final void Function(Object error)? onError;
  final CustomPainter? foregroundPainter;
  final DiagramOverlayLayerBuilder? overlayBuilder;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  @override
  State<CoimErdViewer> createState() => _CoimErdViewerState();
}

class _CoimErdViewerState extends State<CoimErdViewer> {
  late CoimErdViewerController _controller;
  bool _ownsController = false;
  bool _searchVisible = false;
  bool _isLoading = false;
  Object? _error;
  int _loadToken = 0;
  void Function()? _selUnsub;

  @override
  void initState() {
    super.initState();
    _initController();
    _loadSource();
  }

  void _initController() {
    _selUnsub?.call();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        CoimErdViewerController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          interactive: widget.interactive,
          enableSelection: widget.enableSelection,
        );
    if (!_ownsController) {
      if (widget.theme != null && widget.theme != _controller.theme) {
        _controller.updateTheme(widget.theme!, notify: false);
      }
      _controller.interactive = widget.interactive;
      _controller.enableSelection = widget.enableSelection;
      for (final renderer in widget.customRenderers) {
        if (!_controller.rendererRegistry.renderers.contains(renderer)) {
          _controller.rendererRegistry.register(renderer);
        }
      }
    }
    _selUnsub = _controller.viewer.eventBus.on('selection.changed', (_) {
      widget.onSelectionChanged?.call(_controller.selection.selectedElements);
      return null;
    });
  }

  void _loadSource() {
    final token = ++_loadToken;
    _error = null;
    try {
      switch (widget._kind) {
        case _ErdSourceKind.controllerOnly:
          break;
        case _ErdSourceKind.sql:
          _controller.importSql(widget.sql!, dialect: widget.dialect);
          _controller.setModelingMode(widget.modelingMode);
        case _ErdSourceKind.json:
          _controller.importJson(widget.json!);
          _controller.setModelingMode(widget.modelingMode);
        case _ErdSourceKind.memory:
          final text = utf8.decode(widget.bytes!);
          if (text.trimLeft().startsWith('{')) {
            _controller.importJson(text);
          } else {
            _controller.importSql(text, dialect: widget.dialect);
          }
          _controller.setModelingMode(widget.modelingMode);
        case _ErdSourceKind.schema:
          _controller.importSchema(widget.schema!);
          _controller.setModelingMode(widget.modelingMode);
        case _ErdSourceKind.file:
          _isLoading = true;
          widget.file!
              .readAsBytes()
              .then((raw) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _controller.importBytes(raw, dialect: widget.dialect);
                  _controller.setModelingMode(widget.modelingMode);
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
        case _ErdSourceKind.asset:
          _isLoading = true;
          final bundle = widget.assetBundle ?? rootBundle;
          bundle
              .loadString(widget.assetPath!)
              .then((text) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  if (text.trimLeft().startsWith('{')) {
                    _controller.importJson(text);
                  } else {
                    _controller.importSql(text, dialect: widget.dialect);
                  }
                  _controller.setModelingMode(widget.modelingMode);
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
  void didUpdateWidget(covariant CoimErdViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (_ownsController) _controller.dispose();
      _initController();
      _loadSource();
      return;
    }
    if (widget.theme != null && widget.theme != _controller.theme) {
      _controller.updateTheme(widget.theme!, notify: false);
    }
    _controller.interactive = widget.interactive;
    _controller.enableSelection = widget.enableSelection;
    if (oldWidget.modelingMode != widget.modelingMode) {
      _controller.setModelingMode(widget.modelingMode);
    }
    if (oldWidget.sql != widget.sql ||
        oldWidget.json != widget.json ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.bytes != widget.bytes ||
        oldWidget.file?.path != widget.file?.path ||
        !identical(oldWidget.schema, widget.schema)) {
      _loadSource();
    }
  }

  @override
  void dispose() {
    _loadToken++;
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

    final effectiveTheme = widget.theme ?? _controller.theme;
    final l10n = ErdLocalizations.of(context);
    final showControls = widget.interactive && widget.showZoomControls;
    final showSearchBtn = widget.interactive && widget.showSearch;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        if (!_controller.hasDocument && widget.emptyBuilder != null) {
          return widget.emptyBuilder!(context);
        }
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            DiagramViewerCanvasWidget(
              diagramScene: _controller.viewer.diagramScene,
              viewportController: _controller.viewport,
              sceneController: _controller.scene,
              interactionController: _controller.interaction,
              rendererRegistry: _controller.rendererRegistry,
              overlayController: _controller.overlays,
              theme: effectiveTheme.diagramTheme,
              interactive: widget.interactive,
              enableSelection: widget.enableSelection,
              foregroundPainter: widget.foregroundPainter,
              overlayBuilder: widget.overlayBuilder,
              onElementTap: (el, _, diagramPt) {
                widget.onElementTap?.call(el);
                final bo = el.businessObject;
                if (bo is ErdTable && el is DiagramShape) {
                  final col = ErdElementRenderer.hitTestColumn(el, diagramPt);
                  if (col != null) {
                    _controller.selectColumn(bo.id, col.id);
                    widget.onColumnTap?.call(bo, col);
                  } else {
                    _controller.clearSelectedColumn();
                    widget.onTableTap?.call(bo);
                  }
                } else if (bo is ErdRelationship) {
                  widget.onRelationshipTap?.call(bo);
                }
              },
              onRequestSearch: showSearchBtn
                  ? () => setState(() => _searchVisible = !_searchVisible)
                  : null,
            ),
            if (showSearchBtn && _searchVisible)
              Positioned(
                top: 12,
                right: 12,
                child: CoimErdSearchOverlay(
                  target: _controller,
                  onClose: () => setState(() => _searchVisible = false),
                ),
              ),
            if (widget.showMinimap && widget.interactive)
              Positioned(
                left: 12,
                bottom: 12,
                child: DiagramMinimap(
                  scene: _controller.scene,
                  viewport: _controller.viewport,
                  width: 156,
                  height: 104,
                ),
              ),
            if (showControls)
              Positioned(
                right: 12,
                bottom: 12,
                child: Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(10),
                  color: Theme.of(context).colorScheme.surface,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (showSearchBtn)
                        IconButton(
                          tooltip: l10n.search,
                          icon: const Icon(Icons.search, size: 18),
                          onPressed: () =>
                              setState(() => _searchVisible = !_searchVisible),
                        ),
                      IconButton(
                        tooltip: l10n.zoomIn,
                        icon: const Icon(Icons.add, size: 18),
                        onPressed: _controller.zoomIn,
                      ),
                      IconButton(
                        tooltip: l10n.zoomOut,
                        icon: const Icon(Icons.remove, size: 18),
                        onPressed: _controller.zoomOut,
                      ),
                      IconButton(
                        tooltip: l10n.zoomToFit,
                        icon: const Icon(Icons.fit_screen, size: 18),
                        onPressed: _controller.zoomToFit,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
