import 'dart:convert';
import 'dart:io';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_uml_core/coim_uml_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_uml_viewer_controller.dart';
import 'uml_theme.dart';

enum _UmlSourceKind { json, xmi, asset, memory, file, document, controllerOnly }

class CoimUmlViewer extends StatefulWidget {
  const CoimUmlViewer({
    super.key,
    required CoimUmlViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.showDiagramTabs = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onError,
  }) : _kind = _UmlSourceKind.controllerOnly,
       source = null,
       assetPath = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlViewer.json(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showDiagramTabs = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onError,
  }) : _kind = _UmlSourceKind.json,
       assetPath = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlViewer.xmi(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showDiagramTabs = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onError,
  }) : _kind = _UmlSourceKind.xmi,
       assetPath = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlViewer.asset(
    String this.assetPath, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showDiagramTabs = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onError,
  }) : _kind = _UmlSourceKind.asset,
       source = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlViewer.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showDiagramTabs = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onError,
  }) : _kind = _UmlSourceKind.memory,
       source = null,
       assetPath = null,
       file = null,
       model = null;

  const CoimUmlViewer.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showDiagramTabs = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onError,
  }) : _kind = _UmlSourceKind.file,
       source = null,
       assetPath = null,
       bytes = null,
       model = null;

  const CoimUmlViewer.document(
    UmlModel this.model, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.showDiagramTabs = true,
    this.showZoomControls = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onError,
  }) : _kind = _UmlSourceKind.document,
       source = null,
       assetPath = null,
       bytes = null,
       file = null;

  final _UmlSourceKind _kind;
  final String? source;
  final String? assetPath;
  final Uint8List? bytes;
  final File? file;
  final UmlModel? model;
  final CoimUmlViewerController? controller;
  final UmlThemeData? theme;
  final bool interactive;
  final bool showDiagramTabs;
  final bool showZoomControls;
  final List<DiagramElementRenderer> customRenderers;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(Object error)? onError;

  @override
  State<CoimUmlViewer> createState() => _CoimUmlViewerState();
}

class _CoimUmlViewerState extends State<CoimUmlViewer> {
  late CoimUmlViewerController _controller;
  bool _ownsController = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        CoimUmlViewerController(theme: widget.theme, customRenderers: widget.customRenderers);
    try {
      switch (widget._kind) {
        case _UmlSourceKind.controllerOnly:
          break;
        case _UmlSourceKind.json:
          _controller.importJson(widget.source!);
        case _UmlSourceKind.xmi:
          _controller.importXmi(widget.source!);
        case _UmlSourceKind.memory:
          _controller.importBytes(widget.bytes!);
        case _UmlSourceKind.document:
          _controller.importModel(widget.model!);
        case _UmlSourceKind.file:
          widget.file!.readAsBytes().then((b) {
            if (mounted) setState(() => _controller.importBytes(b));
          }).catchError((Object e) {
            widget.onError?.call(e);
            if (mounted) setState(() => _error = e);
          });
        case _UmlSourceKind.asset:
          rootBundle.loadString(widget.assetPath!).then((s) {
            if (mounted) setState(() => _controller.importBytes(Uint8List.fromList(utf8.encode(s))));
          }).catchError((Object e) {
            widget.onError?.call(e);
            if (mounted) setState(() => _error = e);
          });
      }
    } catch (e) {
      _error = e;
      widget.onError?.call(e);
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return Center(child: Text('Failed to load UML: $_error'));
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_controller, _controller.viewport]),
      builder: (context, _) {
        final theme = widget.theme ?? _controller.theme;
        final diagrams = _controller.model?.diagrams ?? const <UmlDiagram>[];
        return Column(
          children: <Widget>[
            if (widget.showDiagramTabs && diagrams.length > 1)
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  children: <Widget>[
                    for (final d in diagrams)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(d.name, style: const TextStyle(fontSize: 12)),
                          selected: d.id == _controller.activeDiagramId,
                          onSelected: (_) => _controller.selectDiagram(d.id),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: Stack(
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
                    labelResolver: HeadlessUmlViewer.resolveLabel,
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
                            IconButton(icon: const Icon(Icons.add, size: 18), onPressed: _controller.zoomIn),
                            IconButton(icon: const Icon(Icons.remove, size: 18), onPressed: _controller.zoomOut),
                            IconButton(icon: const Icon(Icons.fit_screen, size: 18), onPressed: _controller.zoomToFit),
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
  }
}
