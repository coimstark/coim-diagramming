import 'dart:convert';
import 'dart:io';

import 'package:coim_cmmn_core/coim_cmmn_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/foundation.dart' show listEquals;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cmmn_theme.dart';
import 'coim_cmmn_viewer_controller.dart';

enum _CmmnSourceKind { xml, json, asset, memory, file, document, controllerOnly }

/// Lightweight native Flutter CMMN 1.1 read-only viewer.
class CoimCmmnViewer extends StatefulWidget {
  const CoimCmmnViewer({
    super.key,
    required CoimCmmnViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.controllerOnly,
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnViewer.controller({
    super.key,
    required CoimCmmnViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.controllerOnly,
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnViewer.xml(
    String this.xml, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.xml,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnViewer.json(
    String this.json, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.json,
       xml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnViewer.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.asset,
       xml = null,
       json = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnViewer.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.memory,
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       file = null,
       definitions = null;

  const CoimCmmnViewer.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.file,
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       definitions = null;

  const CoimCmmnViewer.document(
    CmmnDefinitions this.definitions, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.document,
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  final _CmmnSourceKind _kind;
  final String? xml;
  final String? json;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final CmmnDefinitions? definitions;
  final CoimCmmnViewerController? controller;
  final CmmnThemeData? theme;
  final bool interactive;
  final bool enableSelection;
  final bool showZoomControls;
  final bool showMinimap;
  final List<DiagramElementRenderer> customRenderers;
  final CustomPainter? foregroundPainter;
  final DiagramOverlayLayerBuilder? overlayBuilder;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> selected)? onSelectionChanged;
  final void Function(Object error)? onError;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  @override
  State<CoimCmmnViewer> createState() => _CoimCmmnViewerState();
}

class _CoimCmmnViewerState extends State<CoimCmmnViewer> {
  late CoimCmmnViewerController _controller;
  bool _ownsController = false;
  bool _loading = false;
  Object? _error;
  int _token = 0;
  List<String> _lastSelectedIds = const <String>[];

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        CoimCmmnViewerController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          interactive: widget.interactive,
          enableSelection: widget.enableSelection,
        );
    if (!_ownsController) {
      if (widget.theme != null && widget.theme != _controller.theme) {
        _controller.updateTheme(widget.theme!);
      }
      if (widget.customRenderers.isNotEmpty) {
        _controller.replaceCustomRenderers(const <DiagramElementRenderer>[], widget.customRenderers);
      }
    }
    _lastSelectedIds = _controller.selectedElements.map((e) => e.id).toList();
    _controller.addListener(_onChanged);
    _load();
  }

  @override
  void didUpdateWidget(covariant CoimCmmnViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerSwapped = oldWidget.controller != widget.controller;
    if (controllerSwapped) {
      _controller.removeListener(_onChanged);
      final oldOwned = _ownsController ? _controller : null;
      _ownsController = widget.controller == null;
      _controller = widget.controller ??
          CoimCmmnViewerController(
            theme: widget.theme,
            customRenderers: widget.customRenderers,
            interactive: widget.interactive,
            enableSelection: widget.enableSelection,
          );
      oldOwned?.dispose();
      _lastSelectedIds = _controller.selectedElements.map((e) => e.id).toList();
      _controller.addListener(_onChanged);
    }

    if (widget.theme != null && widget.theme != _controller.theme) {
      _controller.updateTheme(widget.theme!);
    }
    if (!controllerSwapped && !listEquals(oldWidget.customRenderers, widget.customRenderers)) {
      _controller.replaceCustomRenderers(oldWidget.customRenderers, widget.customRenderers);
    }
    _controller.interaction.interactive = widget.interactive;
    _controller.interaction.enableSelection = widget.enableSelection;

    final sourceChanged =
        oldWidget._kind != widget._kind ||
        oldWidget.xml != widget.xml ||
        oldWidget.json != widget.json ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.assetBundle != widget.assetBundle ||
        oldWidget.bytes != widget.bytes ||
        oldWidget.file != widget.file ||
        !identical(oldWidget.definitions, widget.definitions);
    if (sourceChanged || (controllerSwapped && widget._kind != _CmmnSourceKind.controllerOnly)) {
      _load(fromDidUpdate: true);
    }
  }

  void _onChanged() {
    final nextSelected = _controller.selectedElements;
    final nextIds = nextSelected.map((e) => e.id).toList(growable: false);
    if (!listEquals(_lastSelectedIds, nextIds)) {
      _lastSelectedIds = nextIds;
      widget.onSelectionChanged?.call(nextSelected);
    }
  }

  void _load({bool fromDidUpdate = false}) {
    final t = ++_token;
    _error = null;
    _loading = false;
    try {
      switch (widget._kind) {
        case _CmmnSourceKind.controllerOnly:
          break;
        case _CmmnSourceKind.xml:
          _controller.importXml(widget.xml!);
        case _CmmnSourceKind.json:
          _controller.importJson(widget.json!);
        case _CmmnSourceKind.memory:
          _controller.importBytes(widget.bytes!);
        case _CmmnSourceKind.document:
          _controller.importDefinitions(widget.definitions!);
        case _CmmnSourceKind.file:
          _loading = true;
          widget.file!.readAsBytes().then((raw) {
            if (!mounted || t != _token) return;
            try {
              _controller.importBytes(raw);
              setState(() => _loading = false);
            } catch (e) {
              widget.onError?.call(e);
              setState(() {
                _loading = false;
                _error = e;
              });
            }
          }).catchError((Object e) {
            if (!mounted || t != _token) return;
            widget.onError?.call(e);
            setState(() {
              _loading = false;
              _error = e;
            });
          });
        case _CmmnSourceKind.asset:
          _loading = true;
          final bundle = widget.assetBundle ?? rootBundle;
          bundle.loadString(widget.assetPath!).then((txt) {
            if (!mounted || t != _token) return;
            try {
              _controller.importBytes(Uint8List.fromList(utf8.encode(txt)));
              setState(() => _loading = false);
            } catch (e) {
              widget.onError?.call(e);
              setState(() {
                _loading = false;
                _error = e;
              });
            }
          }).catchError((Object e) {
            if (!mounted || t != _token) return;
            widget.onError?.call(e);
            setState(() {
              _loading = false;
              _error = e;
            });
          });
      }
    } catch (e) {
      _error = e;
      widget.onError?.call(e);
    }
    if (fromDidUpdate && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _token++;
    _controller.removeListener(_onChanged);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator.adaptive());
    }
    if (_error != null) {
      return widget.errorBuilder?.call(context, _error!) ??
          Center(child: Text('Failed to load CMMN: $_error'));
    }
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_controller, _controller.viewport]),
      builder: (context, _) {
        if (!_controller.hasDocument && widget.emptyBuilder != null) {
          return widget.emptyBuilder!(context);
        }
        final theme = widget.theme ?? _controller.theme;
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
              theme: theme.diagramTheme,
              interactive: widget.interactive,
              enableSelection: widget.enableSelection,
              foregroundPainter: widget.foregroundPainter,
              overlayBuilder: widget.overlayBuilder,
              labelResolver: HeadlessCmmnViewer.resolveLabel,
              onElementTap: (el, _, _) => widget.onElementTap?.call(el),
            ),
            if (widget.showMinimap && widget.interactive && _controller.hasDocument)
              Positioned(
                left: 12,
                bottom: 12,
                child: DiagramMinimap(
                  scene: _controller.scene,
                  viewport: _controller.viewport,
                  width: 148,
                  height: 98,
                ),
              ),
            if (widget.showZoomControls)
              Positioned(
                right: 12,
                bottom: 12,
                child: Card(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Zoom in',
                        icon: const Icon(Icons.add, size: 18),
                        onPressed: _controller.zoomIn,
                      ),
                      IconButton(
                        tooltip: 'Zoom out',
                        icon: const Icon(Icons.remove, size: 18),
                        onPressed: _controller.zoomOut,
                      ),
                      IconButton(
                        tooltip: 'Fit view',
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
