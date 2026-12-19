import 'dart:convert';
import 'dart:io';

import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controller/coim_bpmn_viewer_controller.dart';
import '../l10n/bpmn_localizations.dart';
import '../rendering/bpmn_theme.dart';
import 'coim_bpmn_search_overlay.dart';

enum _BpmnSourceKind { xml, asset, memory, file, document, controllerOnly }

/// Lightweight native Flutter BPMN 2.0.2 viewer supporting `.xml`, `.asset`,
/// `.memory`, `.document`, and `.controller` constructors, interactive or
/// noninteractive preview modes, multi-viewer coexistence, and optional
/// collaboration overlay/foreground extension slots.
class CoimBpmnViewer extends StatefulWidget {
  const CoimBpmnViewer.xml(
    String this.xml, {
    super.key,
    this.diagramId,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onElementDoubleTap,
    this.onElementLongPress,
    this.onSelectionChanged,
    this.onImportComplete,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _BpmnSourceKind.xml,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimBpmnViewer.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.diagramId,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onElementDoubleTap,
    this.onElementLongPress,
    this.onSelectionChanged,
    this.onImportComplete,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _BpmnSourceKind.asset,
       xml = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimBpmnViewer.memory(
    Uint8List this.bytes, {
    super.key,
    this.diagramId,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onElementDoubleTap,
    this.onElementLongPress,
    this.onSelectionChanged,
    this.onImportComplete,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _BpmnSourceKind.memory,
       xml = null,
       assetPath = null,
       assetBundle = null,
       file = null,
       definitions = null;

  const CoimBpmnViewer.file(
    File this.file, {
    super.key,
    this.diagramId,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onElementDoubleTap,
    this.onElementLongPress,
    this.onSelectionChanged,
    this.onImportComplete,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _BpmnSourceKind.file,
       xml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       definitions = null;

  const CoimBpmnViewer.document(
    BpmnDefinitions this.definitions, {
    super.key,
    this.diagramId,
    this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onElementDoubleTap,
    this.onElementLongPress,
    this.onSelectionChanged,
    this.onImportComplete,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _BpmnSourceKind.document,
       xml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimBpmnViewer.controller({
    super.key,
    required CoimBpmnViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.onElementTap,
    this.onElementDoubleTap,
    this.onElementLongPress,
    this.onSelectionChanged,
    this.onImportComplete,
    this.onError,
    this.foregroundPainter,
    this.overlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _BpmnSourceKind.controllerOnly,
       xml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null,
       diagramId = null;

  final _BpmnSourceKind _kind;
  final String? xml;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final BpmnDefinitions? definitions;
  final String? diagramId;

  final CoimBpmnViewerController? controller;
  final BpmnThemeData? theme;
  final bool interactive;
  final bool enableSelection;
  final bool showMinimap;
  final bool showZoomControls;
  final bool showSearch;
  final List<DiagramElementRenderer> customRenderers;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(DiagramElement element)? onElementDoubleTap;
  final void Function(DiagramElement element, Offset screenPos)?
  onElementLongPress;
  final void Function(List<DiagramElement> selected)? onSelectionChanged;
  final void Function(BpmnImportResult result)? onImportComplete;
  final void Function(Object error)? onError;
  final CustomPainter? foregroundPainter;
  final DiagramOverlayLayerBuilder? overlayBuilder;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  @override
  State<CoimBpmnViewer> createState() => _CoimBpmnViewerState();
}

class _CoimBpmnViewerState extends State<CoimBpmnViewer> {
  late CoimBpmnViewerController _controller;
  bool _ownsController = false;
  bool _searchVisible = false;
  bool _isLoading = false;
  Object? _importError;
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
        CoimBpmnViewerController(
          theme: widget.theme,
          interactive: widget.interactive,
          enableSelection: widget.enableSelection,
          customRenderers: widget.customRenderers,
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
      widget.onSelectionChanged?.call(_controller.selectedElements);
      return null;
    });
  }

  void _loadSource() {
    final token = ++_loadToken;
    switch (widget._kind) {
      case _BpmnSourceKind.controllerOnly:
        _isLoading = false;
        _importError = null;
      case _BpmnSourceKind.xml:
        _isLoading = false;
        _tryImportSync(
          () => _controller.importXmlSync(
            widget.xml!,
            diagramId: widget.diagramId,
          ),
        );
      case _BpmnSourceKind.memory:
        _isLoading = false;
        _tryImportSync(() {
          final decoded = utf8.decode(widget.bytes!);
          return _controller.importXmlSync(
            decoded,
            diagramId: widget.diagramId,
          );
        });
      case _BpmnSourceKind.document:
        _isLoading = false;
        _tryImportSync(() {
          final defs = widget.definitions!;
          BpmndiBpmnDiagram? targetDiagram;
          if (widget.diagramId != null) {
            targetDiagram = defs.diagrams.cast<BpmndiBpmnDiagram?>().firstWhere(
              (d) => d?.id == widget.diagramId,
              orElse: () => null,
            );
          }
          return _controller.importDefinitions(defs, diagram: targetDiagram);
        });
      case _BpmnSourceKind.file:
        _isLoading = true;
        _importError = null;
        widget.file!
            .readAsBytes()
            .then((content) {
              if (!mounted || token != _loadToken) return;
              setState(() {
                _isLoading = false;
                _tryImportSync(
                  () => _controller.importXmlSync(
                    utf8.decode(content),
                    diagramId: widget.diagramId,
                  ),
                );
              });
            })
            .catchError((Object err) {
              if (!mounted || token != _loadToken) return;
              setState(() {
                _isLoading = false;
                _importError = err;
              });
              widget.onError?.call(err);
            });
      case _BpmnSourceKind.asset:
        _isLoading = true;
        _importError = null;
        final bundle = widget.assetBundle ?? rootBundle;
        bundle
            .loadString(widget.assetPath!)
            .then((content) {
              if (!mounted || token != _loadToken) return;
              setState(() {
                _isLoading = false;
                _tryImportSync(
                  () => _controller.importXmlSync(
                    content,
                    diagramId: widget.diagramId,
                  ),
                );
              });
            })
            .catchError((Object err) {
              if (!mounted || token != _loadToken) return;
              setState(() {
                _isLoading = false;
                _importError = err;
              });
              widget.onError?.call(err);
            });
    }
  }

  void _tryImportSync(BpmnImportResult Function() action) {
    try {
      final result = action();
      _importError = null;
      widget.onImportComplete?.call(result);
    } catch (err) {
      _importError = err;
      widget.onError?.call(err);
    }
  }

  @override
  void didUpdateWidget(covariant CoimBpmnViewer oldWidget) {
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

    final sourceChanged =
        oldWidget._kind != widget._kind ||
        oldWidget.xml != widget.xml ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.bytes != widget.bytes ||
        oldWidget.file?.path != widget.file?.path ||
        !identical(oldWidget.definitions, widget.definitions) ||
        oldWidget.diagramId != widget.diagramId;
    if (sourceChanged) {
      _loadSource();
    }
  }

  @override
  void dispose() {
    _loadToken++;
    _selUnsub?.call();
    _selUnsub = null;
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator.adaptive());
    }
    if (_importError != null) {
      return widget.errorBuilder?.call(context, _importError!) ??
          Center(
            child: Text(
              'Failed to import BPMN diagram: $_importError',
              textAlign: TextAlign.center,
            ),
          );
    }

    final effectiveTheme = widget.theme ?? _controller.theme;
    final l10n = BpmnLocalizations.of(context);
    final showControls = widget.interactive && widget.showZoomControls;
    final showSearchButton = widget.interactive && widget.showSearch;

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
              labelResolver: getLabel,
              foregroundPainter: widget.foregroundPainter,
              overlayBuilder: widget.overlayBuilder,
              onElementTap: widget.onElementTap != null
                  ? (el, _, _) => widget.onElementTap!(el)
                  : null,
              onElementDoubleTap: (el) {
                if (el is DiagramShape && _controller.canDrillInto(el)) {
                  _controller.drillInto(el);
                }
                widget.onElementDoubleTap?.call(el);
              },
              onElementLongPress: widget.onElementLongPress,
              onRequestSearch: showSearchButton
                  ? () => setState(() => _searchVisible = !_searchVisible)
                  : null,
            ),
            if (_controller.breadcrumbs.length > 1)
              Positioned(
                left: 12,
                top: 12,
                child: _BreadcrumbBar(controller: _controller),
              ),
            if (showSearchButton && _searchVisible)
              Positioned(
                top: 12,
                right: 12,
                child: CoimBpmnSearchOverlay(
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
                      if (showSearchButton)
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

class _BreadcrumbBar extends StatelessWidget {
  const _BreadcrumbBar({required this.controller});

  final CoimBpmnViewerController controller;

  @override
  Widget build(BuildContext context) {
    final crumbs = controller.breadcrumbs;
    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(8),
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < crumbs.length; i++) ...<Widget>[
              if (i > 0) const Icon(Icons.chevron_right, size: 16),
              TextButton(
                onPressed: i == crumbs.length - 1
                    ? null
                    : () => controller.drillToRoot(crumbs[i]),
                child: Text(
                  getLabel(crumbs[i]).isNotEmpty
                      ? getLabel(crumbs[i])
                      : crumbs[i].id,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
