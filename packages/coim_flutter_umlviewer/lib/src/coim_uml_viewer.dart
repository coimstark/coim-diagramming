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
    this.enableSelection = true,
    this.showDiagramTabs = true,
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
  }) : _kind = _UmlSourceKind.controllerOnly,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlViewer.controller({
    super.key,
    required CoimUmlViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showDiagramTabs = true,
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
  }) : _kind = _UmlSourceKind.controllerOnly,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlViewer.json(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showDiagramTabs = true,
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
  }) : _kind = _UmlSourceKind.json,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlViewer.xmi(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showDiagramTabs = true,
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
  }) : _kind = _UmlSourceKind.xmi,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlViewer.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showDiagramTabs = true,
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
    this.enableSelection = true,
    this.showDiagramTabs = true,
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
  }) : _kind = _UmlSourceKind.memory,
       source = null,
       assetPath = null,
       assetBundle = null,
       file = null,
       model = null;

  const CoimUmlViewer.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showDiagramTabs = true,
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
  }) : _kind = _UmlSourceKind.file,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       model = null;

  const CoimUmlViewer.document(
    UmlModel this.model, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showDiagramTabs = true,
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
  }) : _kind = _UmlSourceKind.document,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  final _UmlSourceKind _kind;
  final String? source;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final UmlModel? model;
  final CoimUmlViewerController? controller;
  final UmlThemeData? theme;
  final bool interactive;
  final bool enableSelection;
  final bool showDiagramTabs;
  final bool showZoomControls;
  final bool showMinimap;
  final List<DiagramElementRenderer> customRenderers;
  final CustomPainter? foregroundPainter;
  final DiagramOverlayLayerBuilder? overlayBuilder;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> elements)? onSelectionChanged;
  final void Function(Object error)? onError;

  @override
  State<CoimUmlViewer> createState() => _CoimUmlViewerState();
}

class _CoimUmlViewerState extends State<CoimUmlViewer> {
  late CoimUmlViewerController _controller;
  bool _ownsController = false;
  bool _loading = false;
  Object? _error;
  int _loadEpoch = 0;
  List<String> _lastSelectionIds = const <String>[];
  VoidCallback? _selectionUnsub;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        CoimUmlViewerController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          interactive: widget.interactive,
          enableSelection: widget.enableSelection,
        );
    if (widget.controller != null && widget.theme != null) {
      _controller.updateTheme(widget.theme!);
    }
    _attachSelectionListener();
    _loadSource(inInitState: true);
  }

  void _attachSelectionListener() {
    _selectionUnsub?.call();
    _lastSelectionIds = _controller.selectedElements.map((e) => e.id).toList(growable: false);
    _selectionUnsub = _controller.viewer.eventBus.on('selection.changed', (_) {
      final sel = _controller.selectedElements;
      final ids = sel.map((e) => e.id).toList(growable: false);
      if (!_stringListsEqual(ids, _lastSelectionIds)) {
        _lastSelectionIds = ids;
        widget.onSelectionChanged?.call(sel);
      }
      return null;
    });
  }

  static bool _stringListsEqual(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _loadSource({required bool inInitState}) {
    final epoch = ++_loadEpoch;
    _error = null;
    _loading = false;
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
          _loading = true;
          widget.file!.readAsBytes().then((b) {
            if (!mounted || epoch != _loadEpoch) return;
            setState(() {
              _loading = false;
              try {
                _controller.importBytes(b);
              } catch (e) {
                _error = e;
                widget.onError?.call(e);
              }
            });
          }).catchError((Object e) {
            if (!mounted || epoch != _loadEpoch) return;
            widget.onError?.call(e);
            setState(() {
              _loading = false;
              _error = e;
            });
          });
        case _UmlSourceKind.asset:
          _loading = true;
          final bundle = widget.assetBundle ?? rootBundle;
          bundle.loadString(widget.assetPath!).then((s) {
            if (!mounted || epoch != _loadEpoch) return;
            setState(() {
              _loading = false;
              try {
                _controller.importBytes(Uint8List.fromList(utf8.encode(s)));
              } catch (e) {
                _error = e;
                widget.onError?.call(e);
              }
            });
          }).catchError((Object e) {
            if (!mounted || epoch != _loadEpoch) return;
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
    if (!inInitState && mounted) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant CoimUmlViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerChanged = widget.controller != oldWidget.controller;
    if (controllerChanged) {
      _selectionUnsub?.call();
      _selectionUnsub = null;
      if (_ownsController) _controller.dispose();
      _ownsController = widget.controller == null;
      _controller = widget.controller ??
          CoimUmlViewerController(
            theme: widget.theme,
            customRenderers: widget.customRenderers,
            interactive: widget.interactive,
            enableSelection: widget.enableSelection,
          );
      _attachSelectionListener();
    }

    if (widget.theme != oldWidget.theme && widget.theme != null) {
      _controller.updateTheme(widget.theme!);
    }

    final sourceChanged =
        widget._kind != oldWidget._kind ||
        widget.source != oldWidget.source ||
        widget.assetPath != oldWidget.assetPath ||
        widget.assetBundle != oldWidget.assetBundle ||
        widget.bytes != oldWidget.bytes ||
        widget.file != oldWidget.file ||
        widget.model != oldWidget.model;
    if (sourceChanged || (controllerChanged && widget._kind != _UmlSourceKind.controllerOnly)) {
      _loadSource(inInitState: false);
    }
  }

  @override
  void dispose() {
    _loadEpoch++;
    _selectionUnsub?.call();
    _selectionUnsub = null;
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return widget.errorBuilder?.call(context, _error!) ??
          Center(child: Text('Failed to load UML: $_error'));
    }
    if (_loading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator());
    }
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_controller, _controller.viewport]),
      builder: (context, _) {
        if (!_controller.hasDocument) {
          return widget.emptyBuilder?.call(context) ??
              const Center(child: Text('No UML diagram loaded'));
        }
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
                    enableSelection: widget.enableSelection,
                    labelResolver: HeadlessUmlViewer.resolveLabel,
                    foregroundPainter: widget.foregroundPainter,
                    overlayBuilder: widget.overlayBuilder,
                    onElementTap: (el, _, _) => widget.onElementTap?.call(el),
                  ),
                  if (widget.showMinimap)
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: DiagramMinimap(
                        scene: _controller.scene,
                        viewport: _controller.viewport,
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
