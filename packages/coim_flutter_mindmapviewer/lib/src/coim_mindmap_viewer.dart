import 'dart:async';
import 'dart:io';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_mindmap_core/coim_mindmap_core.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_mindmap_viewer_controller.dart';
import 'mindmap_theme.dart';

enum _MmKind {
  controllerOnly,
  document,
  markdown,
  json,
  opml,
  freemind,
  asset,
  memory,
  file,
}

class CoimMindMapViewer extends StatefulWidget {
  const CoimMindMapViewer({
    super.key,
    required CoimMindMapViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmKind.controllerOnly,
       document = null,
       markdown = null,
       json = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapViewer.controller({
    super.key,
    required CoimMindMapViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmKind.controllerOnly,
       document = null,
       markdown = null,
       json = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapViewer.document(
    MindMapDocument this.document, {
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
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmKind.document,
       markdown = null,
       json = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapViewer.markdown(
    String this.markdown, {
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
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmKind.markdown,
       document = null,
       json = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapViewer.json(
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
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmKind.json,
       document = null,
       markdown = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapViewer.opml(
    String this.opml, {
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
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmKind.opml,
       document = null,
       markdown = null,
       json = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapViewer.freemind(
    String this.freemind, {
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
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmKind.freemind,
       document = null,
       markdown = null,
       json = null,
       opml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapViewer.asset(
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
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmKind.asset,
       document = null,
       markdown = null,
       json = null,
       opml = null,
       freemind = null,
       bytes = null,
       file = null;

  const CoimMindMapViewer.memory(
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
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmKind.memory,
       document = null,
       markdown = null,
       json = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       file = null;

  const CoimMindMapViewer.file(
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
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmKind.file,
       document = null,
       markdown = null,
       json = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null;

  final _MmKind _kind;
  final MindMapDocument? document;
  final String? markdown;
  final String? json;
  final String? opml;
  final String? freemind;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final CoimMindMapViewerController? controller;
  final MindMapThemeData? theme;
  final bool interactive;
  final bool enableSelection;
  final bool showZoomControls;
  final bool showMinimap;
  final List<DiagramElementRenderer> customRenderers;
  final CustomPainter? foregroundPainter;
  final DiagramOverlayLayerBuilder? overlayBuilder;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> selection)? onSelectionChanged;
  final void Function(Object error, StackTrace stackTrace)? onError;

  @override
  State<CoimMindMapViewer> createState() => _CoimMindMapViewerState();
}

class _CoimMindMapViewerState extends State<CoimMindMapViewer> {
  late CoimMindMapViewerController _ctrl;
  bool _owns = false;
  bool _loading = false;
  Object? _error;
  int _loadGeneration = 0;
  VoidCallback? _selectionUnsub;
  String _lastSelectionKey = '';
  List<DiagramElementRenderer> _registeredCustom = const [];

  @override
  void initState() {
    super.initState();
    _attachController(widget.controller);
    _loadSource();
  }

  void _attachController(CoimMindMapViewerController? external) {
    _owns = external == null;
    _ctrl =
        external ??
        CoimMindMapViewerController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          interactive: widget.interactive,
          enableSelection: widget.enableSelection,
        );
    if (external != null) {
      if (widget.theme != null && _ctrl.theme != widget.theme) {
        _ctrl.updateTheme(widget.theme!);
      }
      _ctrl.interactive = widget.interactive;
      _ctrl.enableSelection = widget.enableSelection;
      _syncCustomRenderers(const [], widget.customRenderers);
    } else {
      _registeredCustom = List<DiagramElementRenderer>.of(
        widget.customRenderers,
      );
    }
    _bindSelectionListener();
  }

  void _detachController({required bool disposeOwned}) {
    _selectionUnsub?.call();
    _selectionUnsub = null;
    if (!_owns) {
      for (final r in _registeredCustom) {
        _ctrl.rendererRegistry.unregister(r);
      }
    }
    _registeredCustom = const [];
    if (disposeOwned && _owns) {
      _ctrl.dispose();
    }
  }

  void _syncCustomRenderers(
    List<DiagramElementRenderer> oldList,
    List<DiagramElementRenderer> newList,
  ) {
    if (listEquals(oldList, newList)) return;
    for (final r in _registeredCustom) {
      if (!newList.contains(r)) _ctrl.rendererRegistry.unregister(r);
    }
    for (final r in newList) {
      if (!_ctrl.rendererRegistry.renderers.contains(r)) {
        _ctrl.rendererRegistry.register(r);
      }
    }
    _registeredCustom = List<DiagramElementRenderer>.of(newList);
    _ctrl.scene.renderCache.clear();
    _ctrl.scene.sceneRevision.value++;
  }

  void _bindSelectionListener() {
    _selectionUnsub?.call();
    _lastSelectionKey = _ctrl.selection.selectedElements
        .map((e) => e.id)
        .join('\x00');
    _selectionUnsub = _ctrl.viewer.eventBus.on('selection.changed', (_) {
      final sel = _ctrl.selection.selectedElements;
      final key = sel.map((e) => e.id).join('\x00');
      if (key == _lastSelectionKey) return null;
      _lastSelectionKey = key;
      widget.onSelectionChanged?.call(sel);
      return null;
    });
  }

  @override
  void didUpdateWidget(covariant CoimMindMapViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerSwapped = oldWidget.controller != widget.controller;
    if (controllerSwapped) {
      _detachController(disposeOwned: true);
      _attachController(widget.controller);
    } else {
      if (widget.theme != null && widget.theme != oldWidget.theme) {
        _ctrl.updateTheme(widget.theme!);
      }
      if (widget.interactive != oldWidget.interactive) {
        _ctrl.interactive = widget.interactive;
      }
      if (widget.enableSelection != oldWidget.enableSelection) {
        _ctrl.enableSelection = widget.enableSelection;
      }
      _syncCustomRenderers(oldWidget.customRenderers, widget.customRenderers);
    }

    final sourceChanged =
        oldWidget._kind != widget._kind ||
        oldWidget.document != widget.document ||
        oldWidget.markdown != widget.markdown ||
        oldWidget.json != widget.json ||
        oldWidget.opml != widget.opml ||
        oldWidget.freemind != widget.freemind ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.assetBundle != widget.assetBundle ||
        !listEquals(oldWidget.bytes, widget.bytes) ||
        oldWidget.file?.path != widget.file?.path;

    if (sourceChanged || (controllerSwapped && widget._kind != _MmKind.controllerOnly)) {
      _loadSource();
    }
  }

  void _reportError(Object err, StackTrace st) {
    if (mounted) {
      setState(() {
        _loading = false;
        _error = err;
      });
    }
    widget.onError?.call(err, st);
  }

  void _loadSource() {
    final gen = ++_loadGeneration;
    _error = null;
    switch (widget._kind) {
      case _MmKind.controllerOnly:
        _loading = false;
      case _MmKind.document:
        _loading = false;
        try {
          _ctrl.importDocument(widget.document!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmKind.markdown:
        _loading = false;
        try {
          _ctrl.importMarkdown(widget.markdown!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmKind.json:
        _loading = false;
        try {
          _ctrl.importJson(widget.json!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmKind.opml:
        _loading = false;
        try {
          _ctrl.importOpml(widget.opml!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmKind.freemind:
        _loading = false;
        try {
          _ctrl.importFreeMind(widget.freemind!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmKind.memory:
        _loading = false;
        try {
          _ctrl.importBytes(widget.bytes!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmKind.asset:
        _loading = true;
        unawaited(_loadAsset(gen));
      case _MmKind.file:
        _loading = true;
        unawaited(_loadFile(gen));
    }
  }

  Future<void> _loadAsset(int gen) async {
    try {
      final bundle = widget.assetBundle ?? rootBundle;
      final data = await bundle.load(widget.assetPath!);
      if (!mounted || gen != _loadGeneration) return;
      _ctrl.importBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (e, st) {
      if (!mounted || gen != _loadGeneration) return;
      _reportError(e, st);
    }
  }

  Future<void> _loadFile(int gen) async {
    try {
      final bytes = await widget.file!.readAsBytes();
      if (!mounted || gen != _loadGeneration) return;
      _ctrl.importBytes(bytes);
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (e, st) {
      if (!mounted || gen != _loadGeneration) return;
      _reportError(e, st);
    }
  }

  @override
  void dispose() {
    _loadGeneration++;
    _detachController(disposeOwned: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme ?? _ctrl.theme;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        if (_loading) {
          return widget.loadingBuilder?.call(context) ??
              const Center(child: CircularProgressIndicator());
        }
        if (_error != null) {
          return widget.errorBuilder?.call(context, _error!) ??
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Failed to load mind map: $_error'),
                ),
              );
        }
        if (!_ctrl.hasDocument) {
          return widget.emptyBuilder?.call(context) ??
              const Center(child: Text('No mind map loaded.'));
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            DiagramViewerCanvasWidget(
              diagramScene: _ctrl.viewer.diagramScene,
              viewportController: _ctrl.viewport,
              sceneController: _ctrl.scene,
              interactionController: _ctrl.interaction,
              rendererRegistry: _ctrl.rendererRegistry,
              overlayController: _ctrl.overlays,
              theme: theme.diagramTheme,
              interactive: widget.interactive,
              enableSelection: widget.enableSelection,
              labelResolver: HeadlessMindMapViewer.resolveLabel,
              foregroundPainter: widget.foregroundPainter,
              overlayBuilder: widget.overlayBuilder,
              onElementTap: (el, _, _) => widget.onElementTap?.call(el),
            ),
            if (widget.showMinimap)
              Positioned(
                left: 12,
                bottom: 12,
                child: DiagramMinimap(
                  scene: _ctrl.scene,
                  viewport: _ctrl.viewport,
                  width: 164,
                  height: 108,
                ),
              ),
            if (widget.showZoomControls)
              Positioned(
                right: 12,
                bottom: 12,
                child: Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(10),
                  color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Zoom out',
                        icon: const Icon(Icons.remove, size: 18),
                        onPressed: _ctrl.zoomOut,
                      ),
                      IconButton(
                        tooltip: 'Fit view',
                        icon: const Icon(Icons.fit_screen, size: 18),
                        onPressed: _ctrl.zoomToFit,
                      ),
                      IconButton(
                        tooltip: 'Zoom in',
                        icon: const Icon(Icons.add, size: 18),
                        onPressed: _ctrl.zoomIn,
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
