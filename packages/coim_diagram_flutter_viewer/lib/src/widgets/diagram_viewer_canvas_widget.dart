import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/widgets.dart';

import '../interaction/diagram_viewer_interaction_controller.dart';
import '../rendering/diagram_element_renderer.dart';
import '../rendering/diagram_painters.dart';
import '../rendering/diagram_theme.dart';
import '../scene/diagram_scene.dart';
import '../scene/diagram_viewport.dart';
import 'diagram_overlay.dart';
import 'diagram_semantics.dart';

/// Builder for injecting optional overlay widgets (such as collaboration
/// comment pins) on top of the diagram canvas without coupling viewer packages
/// to collaboration dependencies.
typedef DiagramOverlayLayerBuilder = Widget Function(
  BuildContext context,
  DiagramViewportController viewport,
  DiagramSceneController scene,
);

/// Lightweight native Flutter read-only diagram canvas rendering any
/// [DiagramScene] via layered `CustomPainter`s with optional interactivity,
/// overlays, accessibility semantics, and extension slots.
class DiagramViewerCanvasWidget extends StatefulWidget {
  const DiagramViewerCanvasWidget({
    super.key,
    required this.diagramScene,
    this.viewportController,
    this.sceneController,
    this.interactionController,
    this.rendererRegistry,
    this.overlayController,
    this.theme,
    this.interactive = true,
    this.enableSelection = true,
    this.enableSemantics = true,
    this.focusNode,
    this.labelResolver,
    this.onElementTap,
    this.onElementDoubleTap,
    this.onElementLongPress,
    this.onRequestSearch,
    this.foregroundPainter,
    this.overlayBuilder,
  });

  final DiagramScene diagramScene;
  final DiagramViewportController? viewportController;
  final DiagramSceneController? sceneController;
  final DiagramViewerInteractionController? interactionController;
  final DiagramRendererRegistry? rendererRegistry;
  final DiagramOverlayController? overlayController;
  final DiagramThemeData? theme;
  final bool interactive;
  final bool enableSelection;
  final bool enableSemantics;
  final FocusNode? focusNode;
  final DiagramSemanticsLabelResolver? labelResolver;
  final void Function(
    DiagramElement element,
    Offset screenPos,
    DiagramPoint diagramPos,
  )?
  onElementTap;
  final void Function(DiagramElement element)? onElementDoubleTap;
  final void Function(DiagramElement element, Offset screenPos)?
  onElementLongPress;
  final VoidCallback? onRequestSearch;
  final CustomPainter? foregroundPainter;
  final DiagramOverlayLayerBuilder? overlayBuilder;

  @override
  State<DiagramViewerCanvasWidget> createState() =>
      _DiagramViewerCanvasWidgetState();
}

class _DiagramViewerCanvasWidgetState extends State<DiagramViewerCanvasWidget> {
  late DiagramViewportController _viewport;
  late DiagramSceneController _scene;
  late DiagramViewerInteractionController _interaction;
  late DiagramRendererRegistry _registry;
  late DiagramOverlayController _overlays;
  late FocusNode _focusNode;

  bool _ownsViewport = false;
  bool _ownsScene = false;
  bool _ownsInteraction = false;
  bool _ownsOverlays = false;
  bool _ownsFocusNode = false;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  void _initControllers() {
    _ownsFocusNode = widget.focusNode == null;
    _focusNode = widget.focusNode ?? FocusNode();

    _ownsViewport = widget.viewportController == null;
    _viewport =
        widget.viewportController ??
        DiagramViewportController(
          canvas: widget.diagramScene.canvas,
          eventBus: widget.diagramScene.eventBus,
        );

    _ownsScene = widget.sceneController == null;
    _scene =
        widget.sceneController ?? DiagramSceneController(widget.diagramScene);

    _registry = widget.rendererRegistry ?? DiagramRendererRegistry();

    _ownsOverlays = widget.overlayController == null;
    _overlays = widget.overlayController ?? DiagramOverlayController();

    _ownsInteraction = widget.interactionController == null;
    _interaction =
        widget.interactionController ??
        DiagramViewerInteractionController(
          diagramScene: widget.diagramScene,
          scene: _scene,
          viewport: _viewport,
          interactive: widget.interactive,
          enableSelection: widget.enableSelection,
        );

    _bindCallbacks();
  }

  void _bindCallbacks() {
    _interaction.interactive = widget.interactive;
    _interaction.enableSelection = widget.enableSelection;
    _interaction.onElementTap = widget.onElementTap;
    _interaction.onElementDoubleTap = widget.onElementDoubleTap;
    _interaction.onElementLongPress = widget.onElementLongPress;
    _interaction.onRequestSearch = widget.onRequestSearch;
  }

  @override
  void didUpdateWidget(covariant DiagramViewerCanvasWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.diagramScene != widget.diagramScene) {
      _disposeOwnedControllers();
      _initControllers();
    } else {
      if (widget.rendererRegistry != null &&
          widget.rendererRegistry != _registry) {
        _registry = widget.rendererRegistry!;
      }
      _bindCallbacks();
    }
  }

  void _disposeOwnedControllers() {
    if (_ownsInteraction) _interaction.dispose();
    if (_ownsScene) _scene.dispose();
    if (_ownsViewport) _viewport.dispose();
    if (_ownsOverlays) _overlays.dispose();
    if (_ownsFocusNode) _focusNode.dispose();
  }

  @override
  void dispose() {
    _disposeOwnedControllers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme ?? DiagramThemeData.light();

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        _viewport.setViewportSize(size);

        final canvasStack = ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              RepaintBoundary(
                child: CustomPaint(
                  painter: DiagramBackgroundPainter(
                    viewport: _viewport,
                    theme: theme,
                  ),
                  isComplex: false,
                  willChange: false,
                ),
              ),
              RepaintBoundary(
                child: CustomPaint(
                  painter: DiagramScenePainter(
                    scene: _scene,
                    viewport: _viewport,
                    rendererRegistry: _registry,
                    theme: theme,
                  ),
                  isComplex: true,
                  willChange: false,
                ),
              ),
              if (widget.interactive && widget.enableSelection)
                CustomPaint(
                  painter: DiagramViewerSelectionPainter(
                    scene: _scene,
                    viewport: _viewport,
                    theme: theme,
                  ),
                ),
              if (widget.foregroundPainter != null)
                CustomPaint(painter: widget.foregroundPainter),
              if (widget.enableSemantics)
                AnimatedBuilder(
                  animation: Listenable.merge(<Listenable>[
                    _scene.sceneRevision,
                    _scene.interactionRevision,
                    _viewport,
                  ]),
                  builder: (context, _) => DiagramSemanticsLayer(
                    scene: _scene,
                    viewport: _viewport,
                    labelResolver: widget.labelResolver,
                    onTapElement: widget.interactive
                        ? (el) {
                            if (widget.enableSelection) {
                              widget.diagramScene.selection.select(el);
                            }
                            final mid = el.bounds.exactMid;
                            widget.onElementTap?.call(
                              el,
                              _viewport.diagramToScreen(mid),
                              mid,
                            );
                          }
                        : null,
                    onLongPressElement:
                        widget.interactive && widget.onElementLongPress != null
                        ? (el) {
                            if (widget.enableSelection) {
                              widget.diagramScene.selection.select(el);
                            }
                            widget.onElementLongPress!(
                              el,
                              _viewport.diagramToScreen(el.bounds.exactMid),
                            );
                          }
                        : null,
                  ),
                ),
              AnimatedBuilder(
                animation: Listenable.merge(<Listenable>[
                  _overlays,
                  _viewport,
                  _scene.sceneRevision,
                ]),
                builder: (context, _) => _buildOverlaysLayer(size),
              ),
              if (widget.overlayBuilder != null)
                widget.overlayBuilder!(context, _viewport, _scene),
            ],
          ),
        );

        if (!widget.interactive) {
          return canvasStack;
        }

        return Focus(
          focusNode: _focusNode,
          onKeyEvent: _interaction.handleKeyEvent,
          child: AnimatedBuilder(
            animation: _interaction,
            builder: (context, _) => MouseRegion(
              cursor: _interaction.currentCursor,
              onHover: _interaction.handlePointerHover,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) {
                  if (!_focusNode.hasFocus) {
                    _focusNode.requestFocus();
                  }
                  _interaction.handlePointerDown(event);
                },
                onPointerMove: _interaction.handlePointerMove,
                onPointerUp: _interaction.handlePointerUp,
                onPointerCancel: _interaction.handlePointerCancel,
                onPointerSignal: _interaction.handlePointerSignal,
                onPointerPanZoomStart: _interaction.handlePanZoomStart,
                onPointerPanZoomUpdate: _interaction.handlePanZoomUpdate,
                child: canvasStack,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverlaysLayer(Size viewportSize) {
    final entries = _overlays.entries;
    if (entries.isEmpty) return const SizedBox.shrink();

    final children = <Widget>[];
    for (final entry in entries) {
      final el = widget.diagramScene.elementRegistry.get(entry.elementId);
      if (el == null || el.hidden) continue;
      final screenRect = _viewport.diagramRectToScreen(el.bounds);
      final anchorX =
          screenRect.left +
          screenRect.width * ((entry.alignment.x + 1) / 2) +
          entry.offset.dx;
      final anchorY =
          screenRect.top +
          screenRect.height * ((entry.alignment.y + 1) / 2) +
          entry.offset.dy;

      Widget content = entry.builder(context, entry.elementId);
      if (entry.scaleWithZoom) {
        content = Transform.scale(
          scale: math.max(0.25, _viewport.zoom),
          alignment: Alignment.topLeft,
          child: content,
        );
      }

      children.add(Positioned(left: anchorX, top: anchorY, child: content));
    }

    return Stack(children: children);
  }
}
