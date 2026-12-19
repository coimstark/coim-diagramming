import 'dart:convert';
import 'dart:io';

import 'package:coim_cmmn_core/coim_cmmn_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cmmn_theme.dart';
import 'coim_cmmn_viewer_controller.dart';

enum _CmmnSourceKind { xml, asset, memory, file, document, controllerOnly }

/// Lightweight native Flutter CMMN 1.1 read-only viewer.
class CoimCmmnViewer extends StatefulWidget {
  const CoimCmmnViewer.xml(
    String this.xml, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.xml,
       assetPath = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnViewer.asset(
    String this.assetPath, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.asset,
       xml = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnViewer.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.memory,
       xml = null,
       assetPath = null,
       file = null,
       definitions = null;

  const CoimCmmnViewer.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.file,
       xml = null,
       assetPath = null,
       bytes = null,
       definitions = null;

  const CoimCmmnViewer.document(
    CmmnDefinitions this.definitions, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.document,
       xml = null,
       assetPath = null,
       bytes = null,
       file = null;

  const CoimCmmnViewer({
    super.key,
    required CoimCmmnViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnSourceKind.controllerOnly,
       xml = null,
       assetPath = null,
       bytes = null,
       file = null,
       definitions = null;

  final _CmmnSourceKind _kind;
  final String? xml;
  final String? assetPath;
  final Uint8List? bytes;
  final File? file;
  final CmmnDefinitions? definitions;
  final CoimCmmnViewerController? controller;
  final CmmnThemeData? theme;
  final bool interactive;
  final bool showZoomControls;
  final List<DiagramElementRenderer> customRenderers;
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

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        CoimCmmnViewerController(theme: widget.theme, customRenderers: widget.customRenderers);
    _controller.addListener(_onChanged);
    _load();
  }

  void _onChanged() {
    widget.onSelectionChanged?.call(_controller.selectedElements);
  }

  void _load() {
    final t = ++_token;
    _error = null;
    try {
      switch (widget._kind) {
        case _CmmnSourceKind.controllerOnly:
          break;
        case _CmmnSourceKind.xml:
          _controller.importXml(widget.xml!);
        case _CmmnSourceKind.memory:
          _controller.importBytes(widget.bytes!);
        case _CmmnSourceKind.document:
          _controller.importDefinitions(widget.definitions!);
        case _CmmnSourceKind.file:
          _loading = true;
          widget.file!.readAsBytes().then((raw) {
            if (!mounted || t != _token) return;
            setState(() {
              _loading = false;
              _controller.importBytes(raw);
            });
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
          rootBundle.loadString(widget.assetPath!).then((txt) {
            if (!mounted || t != _token) return;
            setState(() {
              _loading = false;
              _controller.importBytes(Uint8List.fromList(utf8.encode(txt)));
            });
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
              enableSelection: true,
              labelResolver: HeadlessCmmnViewer.resolveLabel,
              onElementTap: (el, _, _) => widget.onElementTap?.call(el),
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
