import 'dart:math' as math;

import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:flutter/widgets.dart';

import '../interaction/diagram_interaction_controller.dart';
import '../rendering/diagram_interaction_painter.dart';
import 'direct_editing_overlay.dart';

/// Native Flutter diagram canvas widget rendering [Diagram] via layered
/// [CustomPainter]s with multi-input touch/stylus/mouse/keyboard interaction.
class DiagramCanvasWidget extends StatefulWidget {
  const DiagramCanvasWidget({
    super.key,
    required this.diagram,
    this.viewportController,
    this.sceneController,
    this.interactionController,
    this.rendererRegistry,
    this.overlayController,
    this.theme,
    this.readOnly = false,
    this.enableSemantics = true,
    this.enableClipboardShortcuts = true,
    this.focusNode,
    this.labelResolver,
    this.directEditInitialText,
    this.onCommitDirectEdit,
    this.onElementTap,
    this.onElementTapWithPosition,
    this.onElementDoubleTap,
    this.onElementContextMenu,
    this.onRequestSearch,
    this.onDeleteElements,
    this.onConnectElements,
    this.canConnectPredicate,
    this.onCustomKeyEvent,
    this.canResizePredicate,
    this.canMovePredicate,
    this.foregroundPainter,
    this.overlayBuilder,
  });

  final Diagram diagram;
  final DiagramViewportController? viewportController;
  final DiagramSceneController? sceneController;
  final DiagramInteractionController? interactionController;
  final DiagramRendererRegistry? rendererRegistry;
  final DiagramOverlayController? overlayController;
  final DiagramThemeData? theme;
  final bool readOnly;
  final bool enableSemantics;
  final bool enableClipboardShortcuts;
  final FocusNode? focusNode;
  final DiagramSemanticsLabelResolver? labelResolver;
  final String Function(DiagramElement element)? directEditInitialText;
  final void Function(DiagramElement element, String nextValue)?
  onCommitDirectEdit;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(DiagramElement element, Offset diagramPosition)?
  onElementTapWithPosition;
  final void Function(DiagramElement element)? onElementDoubleTap;
  final void Function(DiagramElement element, Offset screenPosition)?
  onElementContextMenu;
  final VoidCallback? onRequestSearch;
  final void Function(List<DiagramElement> elements)? onDeleteElements;
  final void Function(DiagramElement source, DiagramElement target)?
  onConnectElements;
  final bool Function(DiagramElement source, DiagramElement target)?
  canConnectPredicate;
  final KeyEventResult Function(KeyEvent event)? onCustomKeyEvent;
  final bool Function(DiagramShape shape)? canResizePredicate;
  final bool Function(DiagramElement element)? canMovePredicate;
  final CustomPainter? foregroundPainter;
  final DiagramOverlayLayerBuilder? overlayBuilder;

  @override
  State<DiagramCanvasWidget> createState() => _DiagramCanvasWidgetState();
}

class _DiagramCanvasWidgetState extends State<DiagramCanvasWidget> {
  late DiagramViewportController _viewport;
  late DiagramSceneController _scene;
  late DiagramInteractionController _interaction;
  late DiagramRendererRegistry _registry;
  late DiagramOverlayController _overlays;
  late FocusNode _focusNode;

  bool _ownsViewport = false;
  bool _ownsScene = false;
  bool _ownsInteraction = false;
  bool _ownsOverlays = false;
  bool _ownsFocusNode = false;

  DiagramElement? _directEditingTarget;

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
          canvas: widget.diagram.canvas,
          eventBus: widget.diagram.eventBus,
        );

    _ownsScene = widget.sceneController == null;
    _scene = widget.sceneController ?? DiagramSceneController(widget.diagram);

    _registry = widget.rendererRegistry ?? DiagramRendererRegistry();

    _ownsOverlays = widget.overlayController == null;
    _overlays = widget.overlayController ?? DiagramOverlayController();

    _ownsInteraction = widget.interactionController == null;
    _interaction =
        widget.interactionController ??
        DiagramInteractionController(
          diagram: widget.diagram,
          scene: _scene,
          viewport: _viewport,
          readOnly: widget.readOnly,
          canResizePredicate: widget.canResizePredicate,
          canMovePredicate: widget.canMovePredicate,
        );

    _bindCallbacks();
  }

  void _bindCallbacks() {
    _interaction.readOnly = widget.readOnly;
    _interaction.enableClipboardShortcuts = widget.enableClipboardShortcuts;
    _interaction.onElementTap = widget.onElementTap;
    _interaction.onElementTapWithPosition = widget.onElementTapWithPosition;
    _interaction.onElementDoubleTap = widget.onElementDoubleTap;
    _interaction.onElementContextMenu = widget.onElementContextMenu;
    _interaction.onRequestSearch = widget.onRequestSearch;
    _interaction.onDeleteElements = widget.onDeleteElements;
    _interaction.onConnectElements = widget.onConnectElements;
    _interaction.canConnectPredicate = widget.canConnectPredicate;
    _interaction.onCustomKeyEvent = widget.onCustomKeyEvent;
    if (_ownsInteraction || widget.canResizePredicate != null) {
      _interaction.canResizePredicate = widget.canResizePredicate;
    }
    if (_ownsInteraction || widget.canMovePredicate != null) {
      _interaction.canMovePredicate = widget.canMovePredicate;
    }
    _interaction.onRequestDirectEdit = (el) {
      if (widget.readOnly || widget.onCommitDirectEdit == null) return;
      setState(() => _directEditingTarget = el);
    };
  }

  @override
  void didUpdateWidget(covariant DiagramCanvasWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.diagram != widget.diagram) {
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

        return Focus(
          focusNode: _focusNode,
          onKeyEvent: _interaction.handleKeyEvent,
          child: AnimatedBuilder(
            animation: _interaction,
            builder: (context, _) {
              return MouseRegion(
                cursor: _interaction.currentCursor,
                onHover: _interaction.handlePointerHover,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) {
                    if (!_focusNode.hasFocus) {
                      _focusNode.requestFocus();
                    }
                    if (_directEditingTarget != null) {
                      setState(() => _directEditingTarget = null);
                    }
                    _interaction.handlePointerDown(event);
                  },
                  onPointerMove: _interaction.handlePointerMove,
                  onPointerUp: _interaction.handlePointerUp,
                  onPointerCancel: _interaction.handlePointerCancel,
                  onPointerSignal: _interaction.handlePointerSignal,
                  onPointerPanZoomStart: _interaction.handlePanZoomStart,
                  onPointerPanZoomUpdate: _interaction.handlePanZoomUpdate,
                  child: ClipRect(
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
                        CustomPaint(
                          painter: DiagramInteractionPainter(
                            scene: _scene,
                            viewport: _viewport,
                            theme: theme,
                            readOnly: widget.readOnly,
                            canResizePredicate:
                                widget.canResizePredicate ??
                                _interaction.canResizePredicate,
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
                              onTapElement: (el) {
                                widget.diagram.selection.select(el);
                                widget.onElementTap?.call(el);
                              },
                              onLongPressElement:
                                  widget.onElementContextMenu != null
                                  ? (el) {
                                      widget.diagram.selection.select(el);
                                      widget.onElementContextMenu!(
                                        el,
                                        _viewport.diagramToScreen(
                                          el.bounds.exactMid,
                                        ),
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
                        if (_directEditingTarget != null)
                          _buildDirectEditor(size, theme),
                      ],
                    ),
                  ),
                ),
              );
            },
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
      final el = widget.diagram.elementRegistry.get(entry.elementId);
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

  Widget _buildDirectEditor(Size viewportSize, DiagramThemeData theme) {
    final target = _directEditingTarget!;
    final labelTarget = target is DiagramLabel
        ? target.labelTarget ?? target
        : target;
    final screenBounds = _viewport.diagramRectToScreen(target.bounds);
    final initial =
        widget.directEditInitialText?.call(labelTarget) ??
        labelTarget.metadata['label'] as String? ??
        labelTarget.metadata['name'] as String? ??
        '';

    return DiagramDirectEditor(
      target: labelTarget,
      initialText: initial,
      screenBounds: screenBounds,
      viewportSize: viewportSize,
      textStyle: theme.labelStyle,
      backgroundColor: theme.defaultFillColor,
      borderColor: theme.selectionColor,
      textColor: theme.labelStyle.color ?? theme.defaultStrokeColor,
      onSubmit: (value) {
        setState(() => _directEditingTarget = null);
        widget.onCommitDirectEdit?.call(labelTarget, value);
      },
      onCancel: () {
        setState(() => _directEditingTarget = null);
      },
    );
  }
}
