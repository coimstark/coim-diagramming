import 'dart:io';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_workflow_viewer_controller.dart';
import 'workflow_theme.dart';

class CoimWorkflowViewer extends StatefulWidget {
  const CoimWorkflowViewer({
    super.key,
    required CoimWorkflowViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : document = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       catalog = null;

  const CoimWorkflowViewer.controller({
    super.key,
    required CoimWorkflowViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : document = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       catalog = null;

  const CoimWorkflowViewer.document(
    WorkflowDocument this.document, {
    super.key,
    this.controller,
    this.catalog,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimWorkflowViewer.json(
    String this.json, {
    super.key,
    this.controller,
    this.catalog,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : document = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimWorkflowViewer.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.catalog,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : document = null,
       json = null,
       bytes = null,
       file = null;

  const CoimWorkflowViewer.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.catalog,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : document = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       file = null;

  const CoimWorkflowViewer.file(
    File this.file, {
    super.key,
    this.controller,
    this.catalog,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.showZoomControls = false,
    this.showMinimap = false,
    this.customRenderers,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.foregroundPainter,
    this.overlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : document = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null;

  final CoimWorkflowViewerController? controller;
  final WorkflowDocument? document;
  final String? json;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final WorkflowNodeCatalog? catalog;
  final WorkflowThemeData? theme;
  final bool interactive;
  final bool enableSelection;
  final bool showZoomControls;
  final bool showMinimap;
  final List<DiagramElementRenderer>? customRenderers;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;
  final CustomPainter? foregroundPainter;
  final DiagramOverlayLayerBuilder? overlayBuilder;
  final void Function(DiagramElement element, Offset screenPos, DiagramPoint diagramPos)?
  onElementTap;
  final void Function(List<DiagramElement> selection)? onSelectionChanged;
  final void Function(Object error, StackTrace stackTrace)? onError;

  @override
  State<CoimWorkflowViewer> createState() => _CoimWorkflowViewerState();
}

class _CoimWorkflowViewerState extends State<CoimWorkflowViewer> {
  late CoimWorkflowViewerController _ctrl;
  bool _owns = false;
  bool _loading = false;
  Object? _error;
  int _loadGen = 0;
  List<DiagramElementRenderer> _registeredCustom = const [];
  List<String> _lastSelectionIds = const [];
  void Function()? _selSub;

  @override
  void initState() {
    super.initState();
    _attachController();
    _syncCustomRenderers(widget.customRenderers);
    _loadSource(initial: true);
  }

  void _attachController() {
    _owns = widget.controller == null;
    _ctrl =
        widget.controller ??
        CoimWorkflowViewerController(
          theme: widget.theme,
          catalog: widget.catalog,
          interactive: widget.interactive,
        );
    if (widget.theme != null && _ctrl.theme != widget.theme) {
      _ctrl.updateTheme(widget.theme!);
    }
    _ctrl.interaction.interactive = widget.interactive;
    _ctrl.interaction.enableSelection = widget.enableSelection;
    _lastSelectionIds = _ctrl.viewer.selection.selectedElements
        .map((e) => e.id)
        .toList(growable: false);
    _selSub = _ctrl.viewer.eventBus.on('selection.changed', (_) {
      final selected = _ctrl.viewer.selection.selectedElements;
      final ids = selected.map((e) => e.id).toList(growable: false);
      if (listEquals(ids, _lastSelectionIds)) return null;
      _lastSelectionIds = ids;
      widget.onSelectionChanged?.call(selected);
      return null;
    });
    _ctrl.addListener(_onControllerChanged);
  }

  void _detachController() {
    _ctrl.removeListener(_onControllerChanged);
    _selSub?.call();
    _selSub = null;
    _clearCustomRenderers();
    if (_owns) _ctrl.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _clearCustomRenderers() {
    for (final r in _registeredCustom) {
      _ctrl.rendererRegistry.unregister(r);
    }
    _registeredCustom = const [];
  }

  void _syncCustomRenderers(List<DiagramElementRenderer>? next) {
    _clearCustomRenderers();
    if (next == null || next.isEmpty) return;
    for (final r in next) {
      _ctrl.rendererRegistry.register(r);
    }
    _registeredCustom = List<DiagramElementRenderer>.of(next);
  }

  bool _hasSource(CoimWorkflowViewer w) =>
      w.document != null ||
      w.json != null ||
      w.assetPath != null ||
      w.bytes != null ||
      w.file != null;

  bool _sourceChanged(CoimWorkflowViewer a, CoimWorkflowViewer b) =>
      a.document != b.document ||
      a.json != b.json ||
      a.assetPath != b.assetPath ||
      a.assetBundle != b.assetBundle ||
      !identical(a.bytes, b.bytes) ||
      a.file?.path != b.file?.path;

  void _loadSource({bool initial = false}) {
    final gen = ++_loadGen;
    _error = null;

    if (widget.document != null) {
      _loading = false;
      try {
        _ctrl.importDocument(widget.document!);
      } catch (e, st) {
        _handleError(e, st, initial: initial);
      }
      return;
    }
    if (widget.json != null) {
      _loading = false;
      try {
        _ctrl.importJson(widget.json!);
      } catch (e, st) {
        _handleError(e, st, initial: initial);
      }
      return;
    }
    if (widget.bytes != null) {
      _loading = false;
      try {
        _ctrl.importBytes(widget.bytes!);
      } catch (e, st) {
        _handleError(e, st, initial: initial);
      }
      return;
    }
    if (widget.assetPath != null) {
      _loading = true;
      final bundle = widget.assetBundle ?? rootBundle;
      bundle
          .loadString(widget.assetPath!)
          .then((src) {
            if (!mounted || gen != _loadGen) return;
            _ctrl.importJson(src);
            if (!mounted || gen != _loadGen) return;
            setState(() {
              _loading = false;
              _error = null;
            });
          })
          .catchError((Object e, StackTrace st) {
            if (!mounted || gen != _loadGen) return;
            _handleError(e, st, initial: false);
          });
      return;
    }
    if (widget.file != null) {
      _loading = true;
      _ctrl
          .importFile(widget.file!)
          .then((_) {
            if (!mounted || gen != _loadGen) return;
            setState(() {
              _loading = false;
              _error = null;
            });
          })
          .catchError((Object e, StackTrace st) {
            if (!mounted || gen != _loadGen) return;
            _handleError(e, st, initial: false);
          });
      return;
    }
    _loading = false;
  }

  void _handleError(Object e, StackTrace st, {required bool initial}) {
    _error = e;
    _loading = false;
    widget.onError?.call(e, st);
    if (!initial && mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant CoimWorkflowViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _detachController();
      _attachController();
      _syncCustomRenderers(widget.customRenderers);
      if (_hasSource(widget)) {
        _loadSource();
      } else {
        setState(() {
          _loading = false;
          _error = null;
        });
      }
      return;
    }
    if (widget.theme != null && oldWidget.theme != widget.theme) {
      _ctrl.updateTheme(widget.theme!);
    }
    if (oldWidget.interactive != widget.interactive) {
      _ctrl.interaction.interactive = widget.interactive;
    }
    if (oldWidget.enableSelection != widget.enableSelection) {
      _ctrl.interaction.enableSelection = widget.enableSelection;
    }
    if (oldWidget.customRenderers != widget.customRenderers) {
      _syncCustomRenderers(widget.customRenderers);
      _ctrl.scene.renderCache.clear();
      _ctrl.scene.rebuildScene();
    }
    if (_sourceChanged(oldWidget, widget)) {
      _loadSource();
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _loadGen++;
    _detachController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return widget.errorBuilder?.call(context, _error!) ??
          Center(child: Text('Failed to load workflow: $_error'));
    }
    if (!_ctrl.hasDocument) {
      return widget.emptyBuilder?.call(context) ??
          const Center(child: Text('No workflow loaded.'));
    }

    final theme = widget.theme ?? _ctrl.theme;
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
          labelResolver: HeadlessWorkflowViewer.resolveLabel,
          onElementTap: widget.onElementTap,
          foregroundPainter: widget.foregroundPainter,
          overlayBuilder: widget.overlayBuilder,
        ),
        if (widget.showZoomControls)
          Positioned(
            right: 12,
            bottom: 12,
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(10),
              color: theme.cardFill.withValues(alpha: 0.94),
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
        if (widget.showMinimap)
          Positioned(
            left: 12,
            bottom: 12,
            child: DiagramMinimap(
              scene: _ctrl.scene,
              viewport: _ctrl.viewport,
            ),
          ),
      ],
    );
  }
}
