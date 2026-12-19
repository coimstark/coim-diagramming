import 'dart:io';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_flowchart_core/coim_flowchart_core.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_flowchart_viewer_controller.dart';
import 'flowchart_theme.dart';

enum _FcSourceKind { controllerOnly, document, json, mermaid, asset, memory, file }

class CoimFlowchartViewer extends StatefulWidget {
  const CoimFlowchartViewer({
    super.key,
    required CoimFlowchartViewerController this.controller,
    this.theme,
    this.catalog,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcSourceKind.controllerOnly,
       document = null,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimFlowchartViewer.controller({
    super.key,
    required CoimFlowchartViewerController this.controller,
    this.theme,
    this.catalog,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcSourceKind.controllerOnly,
       document = null,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimFlowchartViewer.document(
    FlowchartDocument this.document, {
    super.key,
    this.controller,
    this.theme,
    this.catalog,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcSourceKind.document,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimFlowchartViewer.json(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.catalog,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcSourceKind.json,
       document = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimFlowchartViewer.mermaid(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.catalog,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcSourceKind.mermaid,
       document = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimFlowchartViewer.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.theme,
    this.catalog,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcSourceKind.asset,
       document = null,
       source = null,
       bytes = null,
       file = null;

  const CoimFlowchartViewer.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.theme,
    this.catalog,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcSourceKind.memory,
       document = null,
       source = null,
       assetPath = null,
       assetBundle = null,
       file = null;

  const CoimFlowchartViewer.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.catalog,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcSourceKind.file,
       document = null,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null;

  final _FcSourceKind _kind;
  final FlowchartDocument? document;
  final String? source;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final CoimFlowchartViewerController? controller;
  final FlowchartThemeData? theme;
  final FlowchartNodeCatalog? catalog;
  final bool interactive;
  final bool enableSelection;
  final bool showZoomControls;
  final bool showMinimap;
  final List<DiagramElementRenderer> customRenderers;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  )? errorBuilder;
  final CustomPainter? foregroundPainter;
  final DiagramOverlayLayerBuilder? overlayBuilder;
  final void Function(DiagramElement el)? onElementTap;
  final void Function(List<DiagramElement> selected)? onSelectionChanged;
  final void Function(Object error, StackTrace? stackTrace)? onError;

  @override
  State<CoimFlowchartViewer> createState() => _CoimFlowchartViewerState();
}

class _CoimFlowchartViewerState extends State<CoimFlowchartViewer> {
  late CoimFlowchartViewerController _ctrl;
  bool _owns = false;
  bool _loading = false;
  Object? _error;
  StackTrace? _stackTrace;
  int _loadToken = 0;
  bool _assetStarted = false;
  List<String> _lastSelectedIds = const <String>[];
  List<DiagramElementRenderer> _registeredCustom =
      const <DiagramElementRenderer>[];
  void Function()? _selectionUnsub;

  @override
  void initState() {
    super.initState();
    _initController();
    if (widget._kind != _FcSourceKind.asset) {
      _loadSource();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget._kind == _FcSourceKind.asset && !_assetStarted) {
      _assetStarted = true;
      _loadSource();
    }
  }

  void _initController() {
    _owns = widget.controller == null;
    _ctrl =
        widget.controller ??
        CoimFlowchartViewerController(
          theme: widget.theme,
          catalog: widget.catalog,
          interactive: widget.interactive,
        );
    _syncCustomRenderers(widget.customRenderers);
    _bindSelectionListener();
  }

  void _bindSelectionListener() {
    _selectionUnsub?.call();
    _selectionUnsub = _ctrl.viewer.eventBus.on('selection.changed', (_) {
      if (!mounted) return null;
      final selected = _ctrl.viewer.selection.selectedElements;
      final ids = selected.map((e) => e.id).toList(growable: false);
      if (!listEquals(ids, _lastSelectedIds)) {
        _lastSelectedIds = ids;
        widget.onSelectionChanged?.call(selected);
      }
      return null;
    });
  }

  void _syncCustomRenderers(List<DiagramElementRenderer> next) {
    for (final r in _registeredCustom) {
      _ctrl.rendererRegistry.unregister(r);
    }
    _registeredCustom = List<DiagramElementRenderer>.of(next);
    for (final r in _registeredCustom) {
      _ctrl.rendererRegistry.register(r);
    }
  }

  void _setError(Object err, StackTrace st) {
    _error = err;
    _stackTrace = st;
    _loading = false;
    widget.onError?.call(err, st);
  }

  void _loadSource() {
    final token = ++_loadToken;
    _error = null;
    _stackTrace = null;
    switch (widget._kind) {
      case _FcSourceKind.controllerOnly:
        _loading = false;
      case _FcSourceKind.document:
        _loading = false;
        try {
          _ctrl.importDocument(widget.document!);
        } catch (err, st) {
          _setError(err, st);
        }
      case _FcSourceKind.json:
        _loading = false;
        try {
          _ctrl.importJson(widget.source!);
        } catch (err, st) {
          _setError(err, st);
        }
      case _FcSourceKind.mermaid:
        _loading = false;
        try {
          _ctrl.importMermaid(widget.source!);
        } catch (err, st) {
          _setError(err, st);
        }
      case _FcSourceKind.memory:
        _loading = false;
        try {
          _ctrl.importBytes(widget.bytes!);
        } catch (err, st) {
          _setError(err, st);
        }
      case _FcSourceKind.asset:
        _loading = true;
        final bundle = widget.assetBundle ?? DefaultAssetBundle.of(context);
        bundle.load(widget.assetPath!).then((data) {
          if (!mounted || token != _loadToken) return;
          try {
            final bytes = data.buffer.asUint8List(
              data.offsetInBytes,
              data.lengthInBytes,
            );
            _ctrl.importBytes(bytes);
            setState(() {
              _loading = false;
              _error = null;
              _stackTrace = null;
            });
          } catch (err, st) {
            setState(() => _setError(err, st));
          }
        }, onError: (Object err, StackTrace st) {
          if (!mounted || token != _loadToken) return;
          setState(() => _setError(err, st));
        });
      case _FcSourceKind.file:
        _loading = true;
        widget.file!.readAsBytes().then((bytes) {
          if (!mounted || token != _loadToken) return;
          try {
            _ctrl.importBytes(bytes);
            setState(() {
              _loading = false;
              _error = null;
              _stackTrace = null;
            });
          } catch (err, st) {
            setState(() => _setError(err, st));
          }
        }, onError: (Object err, StackTrace st) {
          if (!mounted || token != _loadToken) return;
          setState(() => _setError(err, st));
        });
    }
  }

  @override
  void didUpdateWidget(covariant CoimFlowchartViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerChanged = widget.controller != oldWidget.controller;
    if (controllerChanged) {
      _selectionUnsub?.call();
      _selectionUnsub = null;
      _syncCustomRenderers(const <DiagramElementRenderer>[]);
      if (_owns) _ctrl.dispose();
      _lastSelectedIds = const <String>[];
      _initController();
    } else {
      if (!listEquals(widget.customRenderers, oldWidget.customRenderers)) {
        _syncCustomRenderers(widget.customRenderers);
        _ctrl.scene.renderCache.clear();
        _ctrl.scene.rebuildScene();
      }
      if (widget.interactive != oldWidget.interactive) {
        _ctrl.interaction.interactive = widget.interactive;
      }
      if (widget.enableSelection != oldWidget.enableSelection) {
        _ctrl.interaction.enableSelection = widget.enableSelection;
      }
    }

    if (widget.theme != null &&
        widget.theme != oldWidget.theme &&
        widget.theme != _ctrl.theme) {
      _ctrl.updateTheme(widget.theme!);
    }

    final sourceChanged =
        widget._kind != oldWidget._kind ||
        widget.document != oldWidget.document ||
        widget.source != oldWidget.source ||
        widget.assetPath != oldWidget.assetPath ||
        widget.assetBundle != oldWidget.assetBundle ||
        !listEquals(widget.bytes, oldWidget.bytes) ||
        widget.file?.path != oldWidget.file?.path;
    if (sourceChanged || (controllerChanged && widget._kind != _FcSourceKind.controllerOnly)) {
      _assetStarted = widget._kind == _FcSourceKind.asset;
      _loadSource();
    }
  }

  @override
  void dispose() {
    _loadToken++;
    _selectionUnsub?.call();
    _selectionUnsub = null;
    if (_owns) {
      _ctrl.dispose();
    } else {
      for (final r in _registeredCustom) {
        _ctrl.rendererRegistry.unregister(r);
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_ctrl, _ctrl.viewport]),
      builder: (context, _) {
        if (_loading) {
          return widget.loadingBuilder?.call(context) ??
              const Center(child: CircularProgressIndicator());
        }
        if (_error != null) {
          return widget.errorBuilder?.call(context, _error!, _stackTrace) ??
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Failed to load flowchart: $_error',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
        }
        if (!_ctrl.hasDocument) {
          return widget.emptyBuilder?.call(context) ??
              const Center(child: Text('No flowchart loaded'));
        }

        final theme = widget.theme ?? _ctrl.theme;
        final canvas = DiagramViewerCanvasWidget(
          diagramScene: _ctrl.viewer.diagramScene,
          viewportController: _ctrl.viewport,
          sceneController: _ctrl.scene,
          interactionController: _ctrl.interaction,
          rendererRegistry: _ctrl.rendererRegistry,
          overlayController: _ctrl.overlays,
          theme: theme.diagramTheme,
          interactive: widget.interactive,
          enableSelection: widget.enableSelection,
          labelResolver: HeadlessFlowchartViewer.resolveLabel,
          foregroundPainter: widget.foregroundPainter,
          overlayBuilder: widget.overlayBuilder,
          onElementTap: (el, _, _) => widget.onElementTap?.call(el),
        );

        if (!widget.showZoomControls && !widget.showMinimap) {
          return canvas;
        }

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            canvas,
            if (widget.showMinimap)
              Positioned(
                left: 12,
                bottom: 12,
                child: DiagramMinimap(
                  scene: _ctrl.scene,
                  viewport: _ctrl.viewport,
                ),
              ),
            if (widget.showZoomControls)
              Positioned(
                right: 12,
                bottom: 12,
                child: _ZoomControlsBar(
                  onZoomIn: _ctrl.zoomIn,
                  onZoomOut: _ctrl.zoomOut,
                  onZoomToFit: _ctrl.zoomToFit,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ZoomControlsBar extends StatelessWidget {
  const _ZoomControlsBar({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onZoomToFit,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onZoomToFit;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(8),
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            tooltip: 'Zoom out',
            icon: const Icon(Icons.remove, size: 18),
            onPressed: onZoomOut,
          ),
          IconButton(
            tooltip: 'Fit view',
            icon: const Icon(Icons.fit_screen, size: 18),
            onPressed: onZoomToFit,
          ),
          IconButton(
            tooltip: 'Zoom in',
            icon: const Icon(Icons.add, size: 18),
            onPressed: onZoomIn,
          ),
        ],
      ),
    );
  }
}
