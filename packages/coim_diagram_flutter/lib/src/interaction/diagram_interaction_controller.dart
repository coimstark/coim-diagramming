import 'dart:async';
import 'dart:math' as math;

import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../rendering/diagram_interaction_painter.dart';
import 'interaction_mode.dart';

enum _GestureMode {
  none,
  pan,
  pinchPan,
  pendingSelectOrMove,
  move,
  resize,
  waypointDrag,
  connect,
  lasso,
  space,
  create,
}

final class _TrackedPointer {
  _TrackedPointer({required this.id, required this.kind, required this.pos});
  final int id;
  final PointerDeviceKind kind;
  Offset pos;
}

/// Multi-input gesture, tool, selection, and keyboard controller for
/// [DiagramCanvasWidget] supporting smartphone touch, tablet stylus, and
/// desktop mouse/trackpad workflows.
class DiagramInteractionController extends ChangeNotifier {
  DiagramInteractionController({
    required this.diagram,
    required this.scene,
    required this.viewport,
    this.readOnly = false,
    this.enableClipboardShortcuts = true,
    this.onElementTap,
    this.onElementTapWithPosition,
    this.onElementDoubleTap,
    this.onElementContextMenu,
    this.onRequestDirectEdit,
    this.onRequestSearch,
    this.onDeleteElements,
    this.onConnectElements,
    this.canConnectPredicate,
    this.onCustomKeyEvent,
    this.canResizePredicate,
    this.canMovePredicate,
  }) : hitTester = DiagramHitTester(scene: scene, viewport: viewport) {
    diagram.autoScroll.onScrollStep = _handleAutoScrollStep;
  }

  final Diagram diagram;
  final DiagramSceneController scene;
  final DiagramViewportController viewport;
  final DiagramHitTester hitTester;

  bool readOnly;
  bool enableClipboardShortcuts;
  void Function(DiagramElement element)? onElementTap;
  void Function(DiagramElement element, Offset diagramPosition)?
  onElementTapWithPosition;
  void Function(DiagramElement element)? onElementDoubleTap;
  void Function(DiagramElement element, Offset screenPosition)?
  onElementContextMenu;
  void Function(DiagramElement element)? onRequestDirectEdit;
  void Function()? onRequestSearch;
  void Function(List<DiagramElement> elements)? onDeleteElements;
  void Function(DiagramElement source, DiagramElement target)?
  onConnectElements;
  bool Function(DiagramElement source, DiagramElement target)?
  canConnectPredicate;
  KeyEventResult Function(KeyEvent event)? onCustomKeyEvent;
  bool Function(DiagramShape shape)? canResizePredicate;
  bool Function(DiagramElement element)? canMovePredicate;

  DiagramToolMode _activeTool = DiagramToolMode.select;
  DiagramToolMode get activeTool => _activeTool;

  DiagramShapeCreateFactory? _createFactory;
  DiagramShape? _createPreview;

  final Map<int, _TrackedPointer> _pointers = <int, _TrackedPointer>{};
  _GestureMode _gesture = _GestureMode.none;

  int? _primaryPointerId;
  PointerDeviceKind _primaryKind = PointerDeviceKind.mouse;
  int _primaryButtons = 0;
  Offset _downScreen = Offset.zero;
  Offset _lastScreen = Offset.zero;
  DiagramPoint _downDiagram = DiagramPoint.zero;
  bool _exceededSlop = false;
  bool _longPressFired = false;
  Timer? _longPressTimer;

  DiagramElement? _downElement;
  bool _wasSelectedOnDown = false;
  DiagramHandleHit? _downHandle;
  DiagramRect? _initialResizeBounds;
  List<DiagramPoint>? _initialWaypoints;

  DiagramElement? _pendingConnectSource;

  double _panZoomStartScale = 1.0;
  Offset _panZoomLastFocal = Offset.zero;

  double _lastPinchDist = 0;
  Offset _lastPinchFocal = Offset.zero;

  DateTime? _lastTapTime;
  String? _lastTapElementId;
  Offset _lastTapPos = Offset.zero;

  MouseCursor _cursor = SystemMouseCursors.basic;
  MouseCursor get currentCursor => _cursor;

  void setTool(DiagramToolMode mode) {
    if (readOnly &&
        mode != DiagramToolMode.select &&
        mode != DiagramToolMode.hand) {
      return;
    }
    _activeTool = mode;
    if (mode != DiagramToolMode.create) {
      _createFactory = null;
      _createPreview = null;
    }
    if (mode != DiagramToolMode.connect) {
      _pendingConnectSource = null;
    }
    scene.clearTransientState();
    _updateIdleCursor();
    notifyListeners();
  }

  void startCreate(
    DiagramShapeCreateFactory factory, {
    DiagramShape? previewShape,
  }) {
    if (readOnly) return;
    _activeTool = DiagramToolMode.create;
    _createFactory = factory;
    _createPreview =
        previewShape ?? DiagramShape(id: '_preview', width: 100, height: 80);
    scene.createPreviewShape = _createPreview;
    scene.createPreviewPos = null;
    scene.createAllowed = true;
    scene.createTarget = null;
    scene.createAttach = false;
    scene.notifyInteractionChanged();
    _updateIdleCursor();
    notifyListeners();
  }

  void startConnect(DiagramElement source) {
    if (readOnly) return;
    _activeTool = DiagramToolMode.connect;
    _pendingConnectSource = source;
    scene.connectSource = source;
    scene.connectTarget = null;
    scene.connectPreviewWaypoints = const <DiagramPoint>[];
    scene.notifyInteractionChanged();
    _updateIdleCursor();
    notifyListeners();
  }

  void cancelTool() {
    _cancelLongPress();
    diagram.autoScroll.stopDrag();
    _gesture = _GestureMode.none;
    _pendingConnectSource = null;
    _createFactory = null;
    _createPreview = null;
    _activeTool = DiagramToolMode.select;
    scene.clearTransientState();
    _updateIdleCursor();
    notifyListeners();
  }

  // ---- Pointer handling ----

  void handlePointerDown(PointerDownEvent event) {
    final isTouch = event.kind == PointerDeviceKind.touch;
    _pointers[event.pointer] = _TrackedPointer(
      id: event.pointer,
      kind: event.kind,
      pos: event.localPosition,
    );

    // 2+ pointers -> switch immediately to pinch-zoom & 2-finger pan.
    if (_pointers.length >= 2) {
      _cancelLongPress();
      diagram.autoScroll.stopDrag();
      scene.clearTransientState();
      _gesture = _GestureMode.pinchPan;
      final pair = _pointers.values.take(2).toList();
      _lastPinchFocal = (pair[0].pos + pair[1].pos) / 2.0;
      _lastPinchDist = math.max(1.0, (pair[0].pos - pair[1].pos).distance);
      return;
    }

    _primaryPointerId = event.pointer;
    _primaryKind = event.kind;
    _primaryButtons = event.buttons;
    _downScreen = event.localPosition;
    _lastScreen = event.localPosition;
    _downDiagram = viewport.screenToDiagram(event.localPosition);
    _exceededSlop = false;
    _longPressFired = false;

    // Middle mouse button or explicit hand tool -> pan
    if ((event.buttons & kMiddleMouseButton) != 0 ||
        _activeTool == DiagramToolMode.hand) {
      _gesture = _GestureMode.pan;
      _cursor = SystemMouseCursors.grabbing;
      notifyListeners();
      return;
    }

    // Create mode
    if (_activeTool == DiagramToolMode.create && _createFactory != null) {
      _gesture = _GestureMode.create;
      diagram.autoScroll.startDrag();
      scene.createPreviewShape = _createPreview;
      _updateCreatePreview(_downDiagram);
      return;
    }

    // Lasso mode
    if (_activeTool == DiagramToolMode.lasso) {
      _gesture = _GestureMode.lasso;
      diagram.autoScroll.startDrag();
      scene.lassoRect = DiagramRect(_downDiagram.x, _downDiagram.y, 0, 0);
      scene.notifyInteractionChanged();
      return;
    }

    // Space tool mode
    if (_activeTool == DiagramToolMode.space) {
      _gesture = _GestureMode.space;
      diagram.autoScroll.startDrag();
      scene.spaceStart = _downDiagram;
      scene.spaceCurrent = _downDiagram;
      scene.spaceHorizontal = true;
      scene.notifyInteractionChanged();
      return;
    }

    // Connect mode
    if (_activeTool == DiagramToolMode.connect) {
      final hit = hitTester.hitTestElement(
        event.localPosition,
        isTouch: isTouch,
      );
      if (_pendingConnectSource == null) {
        if (hit != null && hit is! DiagramLabel && !hit.isRoot) {
          _pendingConnectSource = hit;
          _gesture = _GestureMode.connect;
          diagram.autoScroll.startDrag();
          scene.connectSource = hit;
          scene.connectCursor = _downDiagram;
          scene.connectPreviewWaypoints = <DiagramPoint>[
            hit.bounds.exactMid,
            _downDiagram,
          ];
          scene.notifyInteractionChanged();
        }
      } else {
        _gesture = _GestureMode.connect;
        diagram.autoScroll.startDrag();
        _updateConnectPreview(event.localPosition, isTouch: isTouch);
      }
      return;
    }

    // Default Select tool
    if (!readOnly && (event.buttons & kSecondaryMouseButton) == 0) {
      final handleHit = hitTester.hitTestHandle(
        event.localPosition,
        isTouch: isTouch,
        canResizePredicate: canResizePredicate,
      );
      if (handleHit != null) {
        _downHandle = handleHit;
        if (handleHit.kind == HandleHitKind.resize) {
          final shape = handleHit.element as DiagramShape;
          _initialResizeBounds = shape.bounds;
          _gesture = _GestureMode.resize;
          diagram.autoScroll.startDrag();
          scene.resizingShape = shape;
          scene.activeResizeHandle = handleHit.resizeHandle;
          scene.resizePreviewBounds = shape.bounds;
          scene.notifyInteractionChanged();
          return;
        } else {
          final conn = handleHit.element as DiagramConnection;
          final wps = List<DiagramPoint>.of(conn.waypoints);
          final wpIdx = handleHit.waypointIndex!;
          if (handleHit.kind == HandleHitKind.waypointMidpoint) {
            wps.insert(wpIdx, _downDiagram);
          }
          _initialWaypoints = wps;
          _downHandle = DiagramHandleHit(
            kind: HandleHitKind.waypoint,
            element: conn,
            screenPos: handleHit.screenPos,
            waypointIndex: wpIdx,
          );
          _gesture = _GestureMode.waypointDrag;
          diagram.autoScroll.startDrag();
          scene.editingConnection = conn;
          scene.editingWaypointIndex = wpIdx;
          scene.editingWaypointPreview = _downDiagram;
          scene.editingWaypointsPreview = List<DiagramPoint>.of(wps);
          scene.notifyInteractionChanged();
          return;
        }
      }
    }

    final hit = hitTester.hitTestElement(event.localPosition, isTouch: isTouch);
    _downElement = hit;
    _wasSelectedOnDown = hit != null && diagram.selection.isSelected(hit);
    _gesture = _GestureMode.pendingSelectOrMove;

    if (isTouch &&
        hit != null &&
        (event.buttons & kSecondaryMouseButton) == 0) {
      _longPressTimer = Timer(const Duration(milliseconds: 450), () {
        if (_exceededSlop || _pointers.length != 1) return;
        _longPressFired = true;
        diagram.selection.select(hit);
        HapticFeedback.mediumImpact();
        onElementContextMenu?.call(hit, _downScreen);
      });
    }
  }

  void handlePointerMove(PointerMoveEvent event) {
    final tracked = _pointers[event.pointer];
    if (tracked != null) {
      tracked.pos = event.localPosition;
    }

    if (_gesture == _GestureMode.pinchPan && _pointers.length >= 2) {
      final pair = _pointers.values.take(2).toList();
      final focal = (pair[0].pos + pair[1].pos) / 2.0;
      final dist = math.max(1.0, (pair[0].pos - pair[1].pos).distance);

      final panDelta = focal - _lastPinchFocal;
      viewport.panBy(panDelta);
      final ratio = dist / _lastPinchDist;
      if ((ratio - 1.0).abs() > 0.002) {
        viewport.zoomByFactor(ratio, focal);
      }

      _lastPinchFocal = focal;
      _lastPinchDist = dist;
      return;
    }

    if (event.pointer != _primaryPointerId) return;

    final isTouch = _primaryKind == PointerDeviceKind.touch;
    final slop = isTouch ? 8.0 : 4.0;
    if (!_exceededSlop &&
        (event.localPosition - _downScreen).distance >= slop) {
      _exceededSlop = true;
      _cancelLongPress();

      if (_gesture == _GestureMode.pendingSelectOrMove) {
        final target = _downElement;
        final canDragTarget =
            !readOnly &&
            target != null &&
            !target.isRoot &&
            target is! DiagramConnection &&
            (canMovePredicate?.call(target) ?? true) &&
            (!isTouch || _wasSelectedOnDown);

        if (canDragTarget) {
          if (!diagram.selection.isSelected(target)) {
            diagram.selection.select(target);
          }
          final movable = diagram.selection.selectedElements
              .where((e) => !e.isRoot && (canMovePredicate?.call(e) ?? true))
              .toList();
          if (movable.isNotEmpty) {
            _gesture = _GestureMode.move;
            diagram.autoScroll.startDrag();
            scene.draggingElements = movable;
            scene.dragDelta = DiagramPoint.zero;
          } else {
            _gesture = _GestureMode.pan;
          }
        } else {
          _gesture = _GestureMode.pan;
          _cursor = SystemMouseCursors.grabbing;
          notifyListeners();
        }
      }
    }

    final currDiagram = viewport.screenToDiagram(event.localPosition);

    switch (_gesture) {
      case _GestureMode.pan:
        viewport.panBy(event.localPosition - _lastScreen);
      case _GestureMode.move:
        _updateMoveDrag(currDiagram);
      case _GestureMode.resize:
        _updateResizeDrag(currDiagram);
      case _GestureMode.waypointDrag:
        _updateWaypointDrag(
          currDiagram,
          screenPos: event.localPosition,
          isTouch: isTouch,
        );
      case _GestureMode.lasso:
        scene.lassoRect = DiagramRect.fromPoints(_downDiagram, currDiagram);
        scene.notifyInteractionChanged();
      case _GestureMode.connect:
        _updateConnectPreview(event.localPosition, isTouch: isTouch);
      case _GestureMode.space:
        final dx = (currDiagram.x - _downDiagram.x).abs();
        final dy = (currDiagram.y - _downDiagram.y).abs();
        scene.spaceCurrent = currDiagram;
        scene.spaceHorizontal = dx >= dy;
        scene.notifyInteractionChanged();
      case _GestureMode.create:
        _updateCreatePreview(currDiagram);
      case _GestureMode.pendingSelectOrMove:
      case _GestureMode.pinchPan:
      case _GestureMode.none:
        break;
    }

    if (_isAutoScrollDragMode(_gesture)) {
      final vpSize = viewport.viewportSize;
      diagram.autoScroll.updatePointer(
        DiagramPoint(event.localPosition.dx, event.localPosition.dy),
        vpSize.width,
        vpSize.height,
      );
    }

    _lastScreen = event.localPosition;
  }

  void handlePointerUp(PointerUpEvent event) {
    _cancelLongPress();
    _pointers.remove(event.pointer);

    if (_gesture == _GestureMode.pinchPan) {
      if (_pointers.isEmpty) {
        _gesture = _GestureMode.none;
        _updateIdleCursor();
      }
      return;
    }

    if (event.pointer != _primaryPointerId) return;

    diagram.autoScroll.stopDrag();
    final isTouch = _primaryKind == PointerDeviceKind.touch;
    final currDiagram = viewport.screenToDiagram(event.localPosition);

    switch (_gesture) {
      case _GestureMode.create:
        final factory = _createFactory;
        if (factory != null && !readOnly && scene.createAllowed) {
          final pos =
              scene.createPreviewPos ??
              diagram.snapping.snapPointToGrid(currDiagram);
          final target = scene.createTarget;
          final attach = scene.createAttach;
          final DiagramContainer? parent;
          final DiagramShape? host;
          final Map<String, Object?>? hints;
          if (attach && target is DiagramShape) {
            final p = target.parent;
            parent = p is DiagramContainer ? p : diagram.canvas.rootElement;
            host = target;
            hints = const <String, Object?>{'attach': 'attach'};
          } else {
            parent = target is DiagramContainer
                ? target as DiagramContainer
                : diagram.canvas.rootElement;
            host = null;
            hints = null;
          }
          final shape = factory(pos);
          final created = diagram.modeling.createShape(
            shape,
            pos,
            parent,
            host: host,
            hints: hints,
          );
          diagram.selection.select(created);
          if (isTouch) HapticFeedback.selectionClick();
        }
        cancelTool();

      case _GestureMode.lasso:
        final lasso = scene.lassoRect;
        if (lasso != null && (lasso.width > 4 || lasso.height > 4)) {
          final matches = scene.orderedElements
              .where(
                (el) =>
                    !el.isRoot &&
                    el is! DiagramLabel &&
                    el.bounds.intersects(lasso),
              )
              .toList();
          diagram.selection.select(matches);
        }
        cancelTool();

      case _GestureMode.connect:
        final src = scene.connectSource;
        final tgt = scene.connectTarget;
        if (src != null && tgt != null && scene.connectAllowed && !readOnly) {
          if (onConnectElements != null) {
            onConnectElements!(src, tgt);
          } else {
            diagram.modeling.connect(src, tgt);
          }
          if (isTouch) HapticFeedback.selectionClick();
          cancelTool();
        } else if (!_exceededSlop &&
            src != null &&
            _pendingConnectSource == src) {
          // Keep source selected for tap-source-then-tap-target workflow.
          _gesture = _GestureMode.none;
        } else {
          cancelTool();
        }

      case _GestureMode.space:
        if (!readOnly &&
            scene.spaceStart != null &&
            scene.spaceCurrent != null &&
            scene.spaceHorizontal != null) {
          final horiz = scene.spaceHorizontal!;
          final startCoord = horiz ? scene.spaceStart!.x : scene.spaceStart!.y;
          final deltaVal = horiz
              ? (scene.spaceCurrent!.x - scene.spaceStart!.x)
              : (scene.spaceCurrent!.y - scene.spaceStart!.y);
          if (deltaVal.abs() >= 4.0) {
            final dir = horiz
                ? (deltaVal >= 0 ? SpaceDirection.east : SpaceDirection.west)
                : (deltaVal >= 0 ? SpaceDirection.south : SpaceDirection.north);
            final shapes = scene.orderedElements.whereType<DiagramShape>();
            final adj = calculateSpaceAdjustments(shapes, dir, startCoord);
            final delta = horiz
                ? DiagramPoint(deltaVal, 0)
                : DiagramPoint(0, deltaVal);
            diagram.modeling.createSpace(
              adj.movingShapes,
              adj.resizingShapes,
              delta,
              dir,
              startCoord,
            );
          }
        }
        cancelTool();

      case _GestureMode.move:
        final d = scene.dragDelta;
        final target = scene.dragTarget;
        final attach = scene.dragAttach;
        if (scene.draggingElements.isNotEmpty &&
            scene.dragAllowed &&
            (d.x.abs() > 0.5 || d.y.abs() > 0.5)) {
          final moving = List<DiagramElement>.of(scene.draggingElements);
          DiagramContainer? newParent;
          DiagramShape? newHost;
          Map<String, Object?>? hints;
          if (attach && target is DiagramShape) {
            newHost = target;
            final p = target.parent;
            newParent = p is DiagramContainer ? p : diagram.canvas.rootElement;
            hints = const <String, Object?>{'attach': 'attach'};
          } else if (target is DiagramContainer &&
              moving.any((e) => !identical(e.parent, target))) {
            newParent = target as DiagramContainer;
            if (moving.length == 1 &&
                moving.first is DiagramShape &&
                (moving.first as DiagramShape).host != null) {
              hints = const <String, Object?>{'attach': false};
            }
          }
          scene.clearTransientState();
          diagram.modeling.moveElements(
            moving,
            d,
            newParent: newParent,
            newHost: newHost,
            hints: hints,
          );
          if (isTouch) HapticFeedback.selectionClick();
        } else {
          scene.clearTransientState();
        }

      case _GestureMode.resize:
        final shape = scene.resizingShape;
        final nextBounds = scene.resizePreviewBounds;
        if (shape != null && nextBounds != null && nextBounds != shape.bounds) {
          scene.clearTransientState();
          diagram.modeling.resizeShape(shape, nextBounds);
        } else {
          scene.clearTransientState();
        }

      case _GestureMode.waypointDrag:
        final conn = scene.editingConnection;
        final wps = scene.editingWaypointsPreview ?? _initialWaypoints;
        final idx = scene.editingWaypointIndex;
        final pt = scene.editingWaypointPreview;
        final reconnectTgt = scene.reconnectTarget;
        final reconnectOk = scene.reconnectAllowed;
        if (conn != null && wps != null && idx != null && pt != null) {
          final snapped = diagram.snapping.snapPointToGrid(pt);
          scene.clearTransientState();
          if (reconnectTgt != null && reconnectOk) {
            if (idx == 0) {
              diagram.modeling.reconnectStart(
                conn,
                reconnectTgt,
                dockingOrWaypoints: <DiagramPoint>[snapped],
              );
            } else {
              diagram.modeling.reconnectEnd(
                conn,
                reconnectTgt,
                dockingOrWaypoints: <DiagramPoint>[snapped],
              );
            }
          } else {
            final nextWps = List<DiagramPoint>.of(wps);
            nextWps[idx] = snapped;
            diagram.modeling.updateWaypoints(conn, nextWps);
          }
        } else {
          scene.clearTransientState();
        }

      case _GestureMode.pendingSelectOrMove:
        if (!_longPressFired && !_exceededSlop) {
          _handleTap(event.localPosition, isTouch: isTouch);
        }

      case _GestureMode.pan:
      case _GestureMode.pinchPan:
      case _GestureMode.none:
        break;
    }

    _gesture = _GestureMode.none;
    _primaryPointerId = null;
    _downElement = null;
    _downHandle = null;
    _initialResizeBounds = null;
    _initialWaypoints = null;
    _updateIdleCursor();
    notifyListeners();
  }

  void handlePointerCancel(PointerCancelEvent event) {
    _cancelLongPress();
    diagram.autoScroll.stopDrag();
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty) {
      _gesture = _GestureMode.none;
      _primaryPointerId = null;
      _downElement = null;
      _downHandle = null;
      scene.clearTransientState();
      _updateIdleCursor();
      notifyListeners();
    }
  }

  void handlePointerHover(PointerHoverEvent event) {
    if (_activeTool == DiagramToolMode.create && _createPreview != null) {
      _updateCreatePreview(viewport.screenToDiagram(event.localPosition));
      return;
    }
    if (_activeTool == DiagramToolMode.connect && scene.connectSource != null) {
      _updateConnectPreview(event.localPosition, isTouch: false);
      return;
    }

    final hit = hitTester.hitTestElement(event.localPosition, isTouch: false);
    final nextHoverId = hit?.id;
    if (nextHoverId != scene.hoveredElementId) {
      scene.hoveredElementId = nextHoverId;
      scene.notifyInteractionChanged();
    }
    _updateIdleCursor(hoverPos: event.localPosition);
  }

  void handlePointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final zoomFactor = math.exp(-event.scrollDelta.dy * 0.002);
      viewport.zoomByFactor(zoomFactor, event.localPosition);
    }
  }

  void handlePanZoomStart(PointerPanZoomStartEvent event) {
    _panZoomStartScale = viewport.zoom;
    _panZoomLastFocal = event.localPosition;
  }

  void handlePanZoomUpdate(PointerPanZoomUpdateEvent event) {
    if (event.scale != 1.0) {
      viewport.zoomAt(_panZoomStartScale * event.scale, event.localPosition);
    } else if (event.localPanDelta != Offset.zero) {
      viewport.panBy(event.localPanDelta);
    } else {
      final delta = event.localPosition - _panZoomLastFocal;
      if (delta != Offset.zero) viewport.panBy(delta);
    }
    _panZoomLastFocal = event.localPosition;
  }

  // ---- Keyboard handling ----

  KeyEventResult handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final keyboard = HardwareKeyboard.instance;
    final ctrlOrCmd = keyboard.isControlPressed || keyboard.isMetaPressed;
    final shift = keyboard.isShiftPressed;
    final key = event.logicalKey;

    if (onCustomKeyEvent != null) {
      final customRes = onCustomKeyEvent!(event);
      if (customRes == KeyEventResult.handled) {
        return customRes;
      }
    }

    if (ctrlOrCmd && key == LogicalKeyboardKey.keyZ) {
      if (!readOnly) {
        if (shift) {
          diagram.commandStack.redo();
        } else {
          diagram.commandStack.undo();
        }
        return KeyEventResult.handled;
      }
    }
    if (ctrlOrCmd && key == LogicalKeyboardKey.keyY && !readOnly) {
      diagram.commandStack.redo();
      return KeyEventResult.handled;
    }
    if (ctrlOrCmd && key == LogicalKeyboardKey.keyA) {
      final all = scene.orderedElements
          .where((e) => !e.isRoot && e is DiagramShape && e is! DiagramLabel)
          .toList();
      diagram.selection.select(all);
      return KeyEventResult.handled;
    }
    if (enableClipboardShortcuts &&
        ctrlOrCmd &&
        key == LogicalKeyboardKey.keyC &&
        !readOnly) {
      final sel = diagram.selection.selectedElements;
      if (sel.isNotEmpty) {
        diagram.copyPaste.copy(sel);
      }
      return KeyEventResult.handled;
    }
    if (enableClipboardShortcuts &&
        ctrlOrCmd &&
        key == LogicalKeyboardKey.keyV &&
        !readOnly) {
      if (diagram.copyPaste.hasClipboard &&
          diagram.canvas.rootElement != null) {
        final targetParent = _resolvePasteParent(
          diagram.selection.selectedElements,
        );
        final clip = diagram.copyPaste.clipboard;
        var sumX = 0.0;
        var sumY = 0.0;
        var count = 0;
        for (final d in clip) {
          if (d.kind == 'shape') {
            sumX += d.x + d.width / 2;
            sumY += d.y + d.height / 2;
            count++;
          }
        }
        final center = count > 0
            ? DiagramPoint(sumX / count + 30, sumY / count + 30)
            : viewport.visibleDiagramRect.exactMid;
        final pasted = diagram.copyPaste.paste(
          parent: targetParent,
          position: center,
        );
        diagram.selection.select(pasted);
      }
      return KeyEventResult.handled;
    }
    if (ctrlOrCmd && key == LogicalKeyboardKey.keyF) {
      onRequestSearch?.call();
      return KeyEventResult.handled;
    }
    if (enableClipboardShortcuts &&
        ctrlOrCmd &&
        key == LogicalKeyboardKey.keyD &&
        !readOnly) {
      final sel = diagram.selection.selectedElements;
      if (sel.isNotEmpty && diagram.canvas.rootElement != null) {
        final targetParent = _resolvePasteParent(sel);
        diagram.copyPaste.copy(sel);
        final clip = diagram.copyPaste.clipboard;
        var sumX = 0.0;
        var sumY = 0.0;
        var count = 0;
        for (final d in clip) {
          if (d.kind == 'shape') {
            sumX += d.x + d.width / 2;
            sumY += d.y + d.height / 2;
            count++;
          }
        }
        final center = count > 0
            ? DiagramPoint(sumX / count + 30, sumY / count + 30)
            : viewport.visibleDiagramRect.exactMid;
        final pasted = diagram.copyPaste.paste(
          parent: targetParent,
          position: center,
        );
        diagram.selection.select(pasted);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.f2 && !readOnly) {
      final sel = diagram.selection.selectedElements;
      if (sel.length == 1) {
        onRequestDirectEdit?.call(sel.first);
        return KeyEventResult.handled;
      }
    }

    if (key == LogicalKeyboardKey.tab && !ctrlOrCmd) {
      final candidates = scene.orderedElements
          .where((e) => !e.isRoot && e is! DiagramLabel && !e.hidden)
          .toList();
      if (candidates.isNotEmpty) {
        final sel = diagram.selection.selectedElements;
        final curIdx = sel.isEmpty
            ? -1
            : candidates.indexWhere((e) => identical(e, sel.first));
        final nextIdx = shift
            ? (curIdx <= 0 ? candidates.length - 1 : curIdx - 1)
            : (curIdx < 0 || curIdx >= candidates.length - 1 ? 0 : curIdx + 1);
        final next = candidates[nextIdx];
        diagram.selection.select(next);
        diagram.canvas.scrollToElement(next);
        return KeyEventResult.handled;
      }
    }

    if ((key == LogicalKeyboardKey.delete ||
            key == LogicalKeyboardKey.backspace) &&
        !readOnly) {
      final sel = diagram.selection.selectedElements;
      if (sel.isNotEmpty) {
        final copy = List<DiagramElement>.of(sel);
        if (onDeleteElements != null) {
          onDeleteElements!(copy);
        } else {
          diagram.modeling.removeElements(copy);
        }
        return KeyEventResult.handled;
      }
    }

    if (key == LogicalKeyboardKey.escape) {
      if (_activeTool != DiagramToolMode.select) {
        cancelTool();
      } else {
        diagram.selection.clear();
      }
      return KeyEventResult.handled;
    }

    if (!ctrlOrCmd && !readOnly) {
      final nudge = shift ? 10.0 : 1.0;
      DiagramPoint? delta;
      if (key == LogicalKeyboardKey.arrowLeft) {
        delta = DiagramPoint(-nudge, 0);
      } else if (key == LogicalKeyboardKey.arrowRight) {
        delta = DiagramPoint(nudge, 0);
      } else if (key == LogicalKeyboardKey.arrowUp) {
        delta = DiagramPoint(0, -nudge);
      } else if (key == LogicalKeyboardKey.arrowDown) {
        delta = DiagramPoint(0, nudge);
      }
      if (delta != null) {
        final sel = diagram.selection.selectedElements
            .where((e) => !e.isRoot && (canMovePredicate?.call(e) ?? true))
            .toList();
        if (sel.isNotEmpty) {
          diagram.modeling.moveElements(sel, delta);
          return KeyEventResult.handled;
        }
      }
    }

    if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.numpadAdd) {
      viewport.zoomByFactor(1.2);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract) {
      viewport.zoomByFactor(1 / 1.2);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit0) {
      viewport.zoomToFit();
      return KeyEventResult.handled;
    }

    if (!ctrlOrCmd) {
      if (key == LogicalKeyboardKey.keyH) {
        setTool(DiagramToolMode.hand);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyL && !readOnly) {
        setTool(DiagramToolMode.lasso);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyS && !readOnly) {
        setTool(DiagramToolMode.space);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyC && !readOnly) {
        setTool(DiagramToolMode.connect);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  // ---- Internal helpers ----

  DiagramContainer _resolvePasteParent(List<DiagramElement> reference) {
    for (final el in reference) {
      final rawParent = el.parent;
      if (rawParent != null &&
          rawParent is DiagramElement &&
          diagram.elementRegistry.get((rawParent as DiagramElement).id) !=
              null) {
        return rawParent;
      }
    }
    return diagram.canvas.rootElement!;
  }

  void _handleTap(Offset screenPos, {required bool isTouch}) {
    final hit =
        _downElement ?? hitTester.hitTestElement(screenPos, isTouch: isTouch);

    if ((_primaryButtons & kSecondaryMouseButton) != 0) {
      if (hit != null) {
        if (!diagram.selection.isSelected(hit)) {
          diagram.selection.select(hit);
        }
        onElementContextMenu?.call(hit, screenPos);
      }
      return;
    }

    if (hit == null) {
      diagram.selection.clear();
      _lastTapElementId = null;
      return;
    }

    final kb = HardwareKeyboard.instance;
    final additive =
        kb.isShiftPressed || kb.isControlPressed || kb.isMetaPressed;
    if (additive) {
      if (diagram.selection.isSelected(hit)) {
        diagram.selection.deselect(hit);
      } else {
        diagram.selection.select(hit, add: true);
      }
    } else {
      diagram.selection.select(hit);
    }

    final now = DateTime.now();
    final isDoubleTap =
        _lastTapTime != null &&
        _lastTapElementId == hit.id &&
        now.difference(_lastTapTime!).inMilliseconds < 320 &&
        (screenPos - _lastTapPos).distance < 24.0;

    if (isDoubleTap) {
      _lastTapTime = null;
      _lastTapElementId = null;
      onElementDoubleTap?.call(hit);
      if (!readOnly) {
        onRequestDirectEdit?.call(hit);
      }
    } else {
      _lastTapTime = now;
      _lastTapElementId = hit.id;
      _lastTapPos = screenPos;
      onElementTap?.call(hit);
      if (onElementTapWithPosition != null) {
        final dp = viewport.screenToDiagram(screenPos);
        onElementTapWithPosition!(hit, Offset(dp.x, dp.y));
      }
    }
  }

  static bool _isAutoScrollDragMode(_GestureMode mode) {
    return mode == _GestureMode.move ||
        mode == _GestureMode.resize ||
        mode == _GestureMode.waypointDrag ||
        mode == _GestureMode.connect ||
        mode == _GestureMode.lasso ||
        mode == _GestureMode.space ||
        mode == _GestureMode.create;
  }

  void _handleAutoScrollStep(double dx, double dy) {
    viewport.panBy(Offset(dx, dy));
    final currDiagram = viewport.screenToDiagram(_lastScreen);
    final isTouch = _primaryKind == PointerDeviceKind.touch;
    switch (_gesture) {
      case _GestureMode.move:
        _updateMoveDrag(currDiagram);
      case _GestureMode.resize:
        _updateResizeDrag(currDiagram);
      case _GestureMode.waypointDrag:
        _updateWaypointDrag(
          currDiagram,
          screenPos: _lastScreen,
          isTouch: isTouch,
        );
      case _GestureMode.connect:
        _updateConnectPreview(_lastScreen, isTouch: isTouch);
      case _GestureMode.lasso:
        scene.lassoRect = DiagramRect.fromPoints(_downDiagram, currDiagram);
        scene.notifyInteractionChanged();
      case _GestureMode.space:
        final adx = (currDiagram.x - _downDiagram.x).abs();
        final ady = (currDiagram.y - _downDiagram.y).abs();
        scene.spaceCurrent = currDiagram;
        scene.spaceHorizontal = adx >= ady;
        scene.notifyInteractionChanged();
      case _GestureMode.create:
        _updateCreatePreview(currDiagram);
      case _GestureMode.none:
      case _GestureMode.pan:
      case _GestureMode.pinchPan:
      case _GestureMode.pendingSelectOrMove:
        break;
    }
  }

  DiagramElement? _resolveDropTarget(
    DiagramPoint diagramPt, {
    Set<String> excludeIds = const <String>{},
  }) {
    final candidates = scene.queryVisible(
      DiagramRect(diagramPt.x - 1, diagramPt.y - 1, 2, 2),
    );
    for (var i = candidates.length - 1; i >= 0; i--) {
      final el = candidates[i];
      if (el is! DiagramShape || el.isRoot || el is DiagramLabel) continue;
      if (excludeIds.contains(el.id)) continue;
      if (el.bounds.containsPoint(diagramPt)) {
        return el;
      }
    }
    return diagram.canvas.rootElement;
  }

  void _updateCreatePreview(DiagramPoint currDiagram) {
    final pos = diagram.snapping.snapPointToGrid(currDiagram);
    final target = _resolveDropTarget(pos);
    final ruleRes = _createPreview == null
        ? true
        : diagram.rules.evaluate('shape.create', <String, Object?>{
            'shape': _createPreview,
            'target': target,
            'position': pos,
          });
    scene.createPreviewPos = pos;
    scene.createTarget = target;
    scene.createAttach = ruleRes == 'attach';
    scene.createAllowed = ruleRes != false;
    scene.notifyInteractionChanged();
  }

  void _updateMoveDrag(DiagramPoint currDiagram) {
    final rawDelta = currDiagram - _downDiagram;
    final first = scene.draggingElements.firstWhere(
      (e) => e is DiagramShape && e is! DiagramLabel,
      orElse: () => scene.draggingElements.first,
    );

    final movingClosure = selfAndAllChildren(scene.draggingElements);
    final movingIds = movingClosure.map((e) => e.id).toSet();

    if (first is DiagramShape) {
      final candidateOrigin = DiagramPoint(
        first.x + rawDelta.x,
        first.y + rawDelta.y,
      );
      final peers = scene.orderedElements.whereType<DiagramShape>().where(
        (s) => !movingIds.contains(s.id),
      );
      final snapped = diagram.snapping.snapShapeOrigin(
        candidateOrigin,
        DiagramPoint(first.width, first.height),
        peers,
      );
      scene.dragDelta = DiagramPoint(
        snapped.point.x - first.x,
        snapped.point.y - first.y,
      );
      scene.snapGuides = snapped.guides;
    } else {
      scene.dragDelta = rawDelta;
    }

    final target = _resolveDropTarget(currDiagram, excludeIds: movingIds);
    final ruleRes = diagram.rules.evaluate('elements.move', <String, Object?>{
      'shapes': scene.draggingElements,
      'delta': scene.dragDelta,
      'target': target,
      'position': currDiagram,
    });
    scene.dragTarget = target;
    scene.dragAttach = ruleRes == 'attach';
    scene.dragAllowed = ruleRes != false;
    scene.notifyInteractionChanged();
  }

  void _updateResizeDrag(DiagramPoint currDiagram) {
    final initial = _initialResizeBounds;
    final handle = _downHandle?.resizeHandle;
    if (initial == null || handle == null) return;
    final snappedDelta = diagram.snapping.snapPointToGrid(
      currDiagram - _downDiagram,
    );
    scene.resizePreviewBounds = applyResizeHandleDelta(
      initialBounds: initial,
      handle: handle,
      delta: snappedDelta,
    );
    scene.notifyInteractionChanged();
  }

  void _updateWaypointDrag(
    DiagramPoint currDiagram, {
    Offset? screenPos,
    bool isTouch = false,
  }) {
    final conn = scene.editingConnection;
    final wps = _initialWaypoints;
    final idx = scene.editingWaypointIndex;
    if (conn == null ||
        wps == null ||
        idx == null ||
        idx < 0 ||
        idx >= wps.length) {
      return;
    }
    final snapped = diagram.snapping.snapPointToGrid(currDiagram);
    scene.editingWaypointPreview = snapped;
    final preview = List<DiagramPoint>.of(wps);
    preview[idx] = snapped;
    scene.editingWaypointsPreview = preview;

    if (idx == 0 || idx == wps.length - 1) {
      final sPos = screenPos ?? viewport.diagramToScreen(currDiagram);
      final hit = hitTester.hitTestElement(
        sPos,
        isTouch: isTouch,
        excludeIds: <String>{conn.id},
      );
      if (hit is DiagramShape && !hit.isRoot && hit is! DiagramLabel) {
        final isStart = idx == 0;
        if ((isStart && !identical(hit, conn.source)) ||
            (!isStart && !identical(hit, conn.target))) {
          final allowed =
              diagram.rules.allowed('connection.reconnect', <String, Object?>{
                'connection': conn,
                'source': isStart ? hit : conn.source,
                'target': isStart ? conn.target : hit,
                'hover': hit,
              }) !=
              false;
          scene.reconnectTarget = hit;
          scene.reconnectAllowed = allowed;
          scene.notifyInteractionChanged();
          return;
        }
      }
    }
    scene.reconnectTarget = null;
    scene.reconnectAllowed = false;
    scene.notifyInteractionChanged();
  }

  void _updateConnectPreview(Offset screenPos, {required bool isTouch}) {
    final src = scene.connectSource;
    if (src == null) return;
    final cursor = viewport.screenToDiagram(screenPos);
    final hit = hitTester.hitTestElement(
      screenPos,
      isTouch: isTouch,
      excludeIds: <String>{src.id},
    );
    final target = (hit != null && hit is! DiagramLabel && !hit.isRoot)
        ? hit
        : null;
    scene.connectTarget = target;
    scene.connectCursor = cursor;
    scene.connectAllowed =
        target != null &&
        (canConnectPredicate != null
            ? canConnectPredicate!(src, target)
            : diagram.rules.allowed('connection.create', <String, Object?>{
                    'source': src,
                    'target': target,
                  }) !=
                  false);
    final startPt = src.bounds.exactMid;
    final endPt = target?.bounds.exactMid ?? cursor;
    scene.connectPreviewWaypoints = <DiagramPoint>[
      startPt,
      DiagramPoint(endPt.x, startPt.y),
      endPt,
    ];
    scene.notifyInteractionChanged();
  }

  void _updateIdleCursor({Offset? hoverPos}) {
    MouseCursor next = SystemMouseCursors.basic;
    if (_activeTool == DiagramToolMode.hand) {
      next = SystemMouseCursors.grab;
    } else if (_activeTool == DiagramToolMode.connect ||
        _activeTool == DiagramToolMode.lasso ||
        _activeTool == DiagramToolMode.space ||
        _activeTool == DiagramToolMode.create) {
      next = SystemMouseCursors.precise;
    } else if (hoverPos != null && !readOnly) {
      final h = hitTester.hitTestHandle(
        hoverPos,
        isTouch: false,
        canResizePredicate: canResizePredicate,
      );
      if (h?.kind == HandleHitKind.resize) {
        next = switch (h!.resizeHandle!) {
          ResizeHandle.topLeft ||
          ResizeHandle.bottomRight => SystemMouseCursors.resizeUpLeftDownRight,
          ResizeHandle.topRight ||
          ResizeHandle.bottomLeft => SystemMouseCursors.resizeUpRightDownLeft,
          ResizeHandle.left ||
          ResizeHandle.right => SystemMouseCursors.resizeLeftRight,
          ResizeHandle.top ||
          ResizeHandle.bottom => SystemMouseCursors.resizeUpDown,
        };
      } else if (scene.hoveredElementId != null) {
        next = SystemMouseCursors.move;
      }
    }
    if (next != _cursor) {
      _cursor = next;
      notifyListeners();
    }
  }

  void _cancelLongPress() {
    _longPressTimer?.cancel();
    _longPressTimer = null;
  }

  @override
  void dispose() {
    _cancelLongPress();
    diagram.autoScroll.stopDrag();
    if (identical(diagram.autoScroll.onScrollStep, _handleAutoScrollStep)) {
      diagram.autoScroll.onScrollStep = null;
    }
    super.dispose();
  }
}
