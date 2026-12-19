import 'dart:convert';
import 'dart:io';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_dmn_core/coim_dmn_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_dmn_viewer_controller.dart';
import 'dmn_logic_viewer.dart';
import 'dmn_theme.dart';

enum _DmnSourceKind { xml, json, asset, memory, file, document, controllerOnly }

/// Lightweight native Flutter DMN 1.3 viewer supporting DRD navigation and
/// read-only decision-table / boxed-expression inspection.
class CoimDmnViewer extends StatefulWidget {
  const CoimDmnViewer.xml(
    String this.xml, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnSourceKind.xml,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimDmnViewer.json(
    String this.json, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnSourceKind.json,
       xml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimDmnViewer.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnSourceKind.asset,
       xml = null,
       json = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimDmnViewer.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnSourceKind.memory,
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       file = null,
       definitions = null;

  const CoimDmnViewer.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnSourceKind.file,
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       definitions = null;

  const CoimDmnViewer.document(
    DmnDefinitions this.definitions, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnSourceKind.document,
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimDmnViewer.controller({
    super.key,
    required CoimDmnViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnSourceKind.controllerOnly,
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  final _DmnSourceKind _kind;
  final String? xml;
  final String? json;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final DmnDefinitions? definitions;
  final CoimDmnViewerController? controller;
  final DmnThemeData? theme;
  final bool interactive;
  final bool enableSelection;
  final bool showMinimap;
  final bool showZoomControls;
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
  State<CoimDmnViewer> createState() => _CoimDmnViewerState();
}

class _CoimDmnViewerState extends State<CoimDmnViewer> {
  late CoimDmnViewerController _controller;
  bool _ownsController = false;
  bool _isLoading = false;
  Object? _error;
  int _loadToken = 0;
  void Function()? _selUnsub;
  List<String> _lastSelectedIds = const <String>[];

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
        CoimDmnViewerController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          interactive: widget.interactive,
          enableSelection: widget.enableSelection,
        );
    if (widget.theme != null && widget.theme != _controller.theme) {
      _controller.updateTheme(widget.theme!, notify: false);
    }
    _controller.setInteractive(widget.interactive, notify: false);
    _controller.setEnableSelection(widget.enableSelection, notify: false);
    _lastSelectedIds = _controller.selection.selectedElements
        .map((e) => e.id)
        .toList(growable: false);
    _selUnsub = _controller.viewer.eventBus.on('selection.changed', (_) {
      final selected = _controller.selection.selectedElements;
      final ids = selected.map((e) => e.id).toList(growable: false);
      if (_sameIds(_lastSelectedIds, ids)) return null;
      _lastSelectedIds = ids;
      widget.onSelectionChanged?.call(selected);
      return null;
    });
  }

  @override
  void didUpdateWidget(covariant CoimDmnViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerChanged = oldWidget.controller != widget.controller;
    final sourceChanged =
        oldWidget._kind != widget._kind ||
        oldWidget.xml != widget.xml ||
        oldWidget.json != widget.json ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.assetBundle != widget.assetBundle ||
        !identical(oldWidget.bytes, widget.bytes) ||
        oldWidget.file?.path != widget.file?.path ||
        !identical(oldWidget.definitions, widget.definitions);

    if (controllerChanged) {
      final prevOwned = _ownsController ? _controller : null;
      _initController();
      prevOwned?.dispose();
      if (widget._kind != _DmnSourceKind.controllerOnly) {
        _loadSource();
      }
      return;
    }

    if (widget.theme != null && widget.theme != oldWidget.theme) {
      _controller.updateTheme(widget.theme!, notify: false);
    }
    if (oldWidget.interactive != widget.interactive) {
      _controller.setInteractive(widget.interactive, notify: false);
    }
    if (oldWidget.enableSelection != widget.enableSelection) {
      _controller.setEnableSelection(widget.enableSelection, notify: false);
    }
    if (sourceChanged) {
      _loadSource();
    }
  }

  void _loadSource() {
    final token = ++_loadToken;
    _error = null;
    _isLoading = false;
    try {
      switch (widget._kind) {
        case _DmnSourceKind.controllerOnly:
          break;
        case _DmnSourceKind.xml:
          _controller.importXml(widget.xml!);
        case _DmnSourceKind.json:
          _controller.importJson(widget.json!);
        case _DmnSourceKind.memory:
          _controller.importBytes(widget.bytes!);
        case _DmnSourceKind.document:
          _controller.importDefinitions(widget.definitions!);
        case _DmnSourceKind.file:
          _isLoading = true;
          widget.file!
              .readAsBytes()
              .then((raw) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _controller.importBytes(raw);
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
        case _DmnSourceKind.asset:
          _isLoading = true;
          final bundle = widget.assetBundle ?? rootBundle;
          bundle
              .loadString(widget.assetPath!)
              .then((text) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _controller.importBytes(
                    Uint8List.fromList(utf8.encode(text)),
                  );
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

  bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _loadToken++;
    _selUnsub?.call();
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
          Center(child: Text('Failed to load DMN: $_error'));
    }

    final effTheme = widget.theme ?? _controller.theme;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        if (!_controller.hasDocument && widget.emptyBuilder != null) {
          return widget.emptyBuilder!(context);
        }
        if (_controller.activeView == DmnActiveView.decisionLogic &&
            _controller.activeDecision != null) {
          final dec = _controller.activeDecision!;
          return Column(
            children: <Widget>[
              Material(
                elevation: 1,
                child: ListTile(
                  dense: true,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: _controller.showDrd,
                  ),
                  title: Text(dec.name.isEmpty ? dec.id : dec.name),
                  subtitle: Text(dec.decisionLogic?.runtimeType.toString() ?? ''),
                ),
              ),
              Expanded(child: DmnLogicViewer(decision: dec)),
            ],
          );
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
              theme: effTheme.diagramTheme,
              interactive: widget.interactive,
              enableSelection: widget.enableSelection,
              labelResolver: HeadlessDmnViewer.resolveLabel,
              foregroundPainter: widget.foregroundPainter,
              overlayBuilder: widget.overlayBuilder,
              onElementTap: (el, _, _) => widget.onElementTap?.call(el),
              onElementDoubleTap: (el) {
                if (el.businessObject is DmnDecision) {
                  _controller.openDecision(el.id);
                }
              },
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
            if (widget.interactive && widget.showZoomControls)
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
