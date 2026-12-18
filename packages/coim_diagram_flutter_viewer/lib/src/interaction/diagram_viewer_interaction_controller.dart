import 'dart:async';
import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../scene/diagram_scene.dart';
import '../scene/diagram_viewport.dart';
import 'hit_tester.dart';

final class _ViewerTrackedPointer {
  _ViewerTrackedPointer({required this.id, required this.pos});
  final int id;
  Offset pos;
}

/// Lightweight read-only pan, pinch-zoom, trackpad/wheel zoom, hover, search,
/// and tap/double-tap/long-press controller for [DiagramViewerCanvasWidget].
///
/// Contains zero editing, drag-move, resize, connect, lasso, or command-stack
/// dependencies.
class DiagramViewerInteractionController extends ChangeNotifier {
  DiagramViewerInteractionController({
    required this.diagramScene,
    required this.scene,
    required this.viewport,
    this.interactive = true,
    this.enableSelection = true,
    this.onElementTap,
    this.onElementDoubleTap,
    this.onElementLongPress,
    this.onRequestSearch,
  }) : hitTester = DiagramHitTester(scene: scene, viewport: viewport);

  final DiagramScene diagramScene;
  final DiagramSceneController scene;
  final DiagramViewportController viewport;
  final DiagramHitTester hitTester;

  bool interactive;
  bool enableSelection;
  void Function(
    DiagramElement element,
    Offset screenPos,
    DiagramPoint diagramPos,
  )?
  onElementTap;
  void Function(DiagramElement element)? onElementDoubleTap;
  void Function(DiagramElement element, Offset screenPos)? onElementLongPress;
  VoidCallback? onRequestSearch;

  final Map<int, _ViewerTrackedPointer> _pointers =
      <int, _ViewerTrackedPointer>{};
  int? _primaryPointerId;
  PointerDeviceKind _primaryKind = PointerDeviceKind.mouse;
  Offset _downScreen = Offset.zero;
  Offset _lastScreen = Offset.zero;
  bool _exceededSlop = false;
  bool _longPressFired = false;
  Timer? _longPressTimer;

  double _lastPinchDist = 1.0;
  Offset _lastPinchFocal = Offset.zero;
  double _panZoomStartScale = 1.0;
  Offset _panZoomLastFocal = Offset.zero;

  DateTime? _lastTapTime;
  String? _lastTapElementId;
  Offset _lastTapPos = Offset.zero;

  MouseCursor _cursor = SystemMouseCursors.basic;
  MouseCursor get currentCursor => _cursor;

  void handlePointerHover(PointerHoverEvent event) {
    if (!interactive) return;
    final hit = hitTester.hitTestElement(event.localPosition, isTouch: false);
    final nextId = hit?.id;
    if (nextId != scene.hoveredElementId) {
      scene.hoveredElementId = nextId;
      scene.notifyInteractionChanged();
    }
    final nextCursor = hit != null
        ? SystemMouseCursors.click
        : SystemMouseCursors.grab;
    if (nextCursor != _cursor) {
      _cursor = nextCursor;
      notifyListeners();
    }
  }

  void handlePointerDown(PointerDownEvent event) {
    if (!interactive) return;
    _pointers[event.pointer] = _ViewerTrackedPointer(
      id: event.pointer,
      pos: event.localPosition,
    );

    if (_pointers.length >= 2) {
      _cancelLongPress();
      final pair = _pointers.values.take(2).toList();
      _lastPinchFocal = (pair[0].pos + pair[1].pos) / 2.0;
      _lastPinchDist = math.max(1.0, (pair[0].pos - pair[1].pos).distance);
      return;
    }

    _primaryPointerId = event.pointer;
    _primaryKind = event.kind;
    _downScreen = event.localPosition;
    _lastScreen = event.localPosition;
    _exceededSlop = false;
    _longPressFired = false;

    if ((event.buttons & kSecondaryMouseButton) != 0) {
      final hit = hitTester.hitTestElement(event.localPosition, isTouch: false);
      if (hit != null) {
        if (enableSelection) diagramScene.selection.select(hit);
        onElementLongPress?.call(hit, event.localPosition);
      }
      return;
    }

    _cursor = SystemMouseCursors.grabbing;
    notifyListeners();

    if (event.kind == PointerDeviceKind.touch && onElementLongPress != null) {
      _cancelLongPress();
      _longPressTimer = Timer(const Duration(milliseconds: 500), () {
        if (_exceededSlop || _pointers.length != 1) return;
        final hit = hitTester.hitTestElement(_downScreen, isTouch: true);
        if (hit != null) {
          _longPressFired = true;
          if (enableSelection) diagramScene.selection.select(hit);
          onElementLongPress?.call(hit, _downScreen);
        }
      });
    }
  }

  void handlePointerMove(PointerMoveEvent event) {
    if (!interactive) return;
    final tracked = _pointers[event.pointer];
    if (tracked != null) {
      tracked.pos = event.localPosition;
    }

    if (_pointers.length >= 2) {
      final pair = _pointers.values.take(2).toList();
      final focal = (pair[0].pos + pair[1].pos) / 2.0;
      final dist = math.max(1.0, (pair[0].pos - pair[1].pos).distance);
      viewport.panBy(focal - _lastPinchFocal);
      final ratio = dist / _lastPinchDist;
      if ((ratio - 1.0).abs() > 0.005) {
        viewport.zoomByFactor(ratio, focal);
      }
      _lastPinchFocal = focal;
      _lastPinchDist = dist;
      return;
    }

    if (event.pointer != _primaryPointerId) return;
    final delta = event.localPosition - _lastScreen;
    _lastScreen = event.localPosition;
    final slop = _primaryKind == PointerDeviceKind.touch ? 10.0 : 5.0;
    if (!_exceededSlop &&
        (event.localPosition - _downScreen).distance >= slop) {
      _exceededSlop = true;
      _cancelLongPress();
    }
    if (_exceededSlop) {
      viewport.panBy(delta);
    }
  }

  void handlePointerUp(PointerUpEvent event) {
    _cancelLongPress();
    _pointers.remove(event.pointer);
    if (!interactive) return;

    if (event.pointer == _primaryPointerId) {
      _primaryPointerId = null;
      _cursor = SystemMouseCursors.grab;
      notifyListeners();

      if (!_exceededSlop && !_longPressFired) {
        final isTouch = _primaryKind == PointerDeviceKind.touch;
        final hit = hitTester.hitTestElement(
          event.localPosition,
          isTouch: isTouch,
        );
        if (hit != null) {
          final diagramPt = viewport.screenToDiagram(event.localPosition);
          if (enableSelection) {
            diagramScene.selection.select(hit);
          }
          final now = DateTime.now();
          final isDoubleTap =
              _lastTapElementId == hit.id &&
              _lastTapTime != null &&
              now.difference(_lastTapTime!).inMilliseconds < 350 &&
              (event.localPosition - _lastTapPos).distance < 24;
          _lastTapTime = now;
          _lastTapElementId = hit.id;
          _lastTapPos = event.localPosition;

          if (isDoubleTap && onElementDoubleTap != null) {
            onElementDoubleTap!(hit);
          } else {
            onElementTap?.call(hit, event.localPosition, diagramPt);
          }
        } else {
          if (enableSelection) {
            diagramScene.selection.clear();
          }
          _lastTapElementId = null;
        }
      }
    }
  }

  void handlePointerCancel(PointerCancelEvent event) {
    _cancelLongPress();
    _pointers.remove(event.pointer);
    if (event.pointer == _primaryPointerId) {
      _primaryPointerId = null;
    }
  }

  void handlePointerSignal(PointerSignalEvent event) {
    if (!interactive) return;
    if (event is PointerScrollEvent) {
      final isCtrlOrMeta =
          HardwareKeyboard.instance.isControlPressed ||
          HardwareKeyboard.instance.isMetaPressed;
      if (isCtrlOrMeta || event.kind == PointerDeviceKind.mouse) {
        final factor = event.scrollDelta.dy > 0 ? 1 / 1.12 : 1.12;
        viewport.zoomByFactor(factor, event.localPosition);
      } else {
        viewport.panBy(-event.scrollDelta);
      }
    }
  }

  void handlePanZoomStart(PointerPanZoomStartEvent event) {
    if (!interactive) return;
    _panZoomStartScale = viewport.zoom;
    _panZoomLastFocal = event.localPosition;
  }

  void handlePanZoomUpdate(PointerPanZoomUpdateEvent event) {
    if (!interactive) return;
    if ((event.scale - 1.0).abs() > 0.005) {
      viewport.zoomAt(_panZoomStartScale * event.scale, event.localPosition);
    }
    final panDelta = event.localPosition - _panZoomLastFocal + event.panDelta;
    _panZoomLastFocal = event.localPosition;
    if (panDelta != Offset.zero) {
      viewport.panBy(panDelta);
    }
  }

  KeyEventResult handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!interactive || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final isMod =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    final key = event.logicalKey;
    if (isMod && key == LogicalKeyboardKey.keyF && onRequestSearch != null) {
      onRequestSearch!();
      return KeyEventResult.handled;
    }
    if (isMod &&
        (key == LogicalKeyboardKey.equal || key == LogicalKeyboardKey.add)) {
      viewport.zoomByFactor(1.2);
      return KeyEventResult.handled;
    }
    if (isMod &&
        (key == LogicalKeyboardKey.minus ||
            key == LogicalKeyboardKey.numpadSubtract)) {
      viewport.zoomByFactor(1 / 1.2);
      return KeyEventResult.handled;
    }
    if (isMod && key == LogicalKeyboardKey.digit0) {
      viewport.zoomToFit();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape && enableSelection) {
      diagramScene.selection.clear();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _cancelLongPress() {
    _longPressTimer?.cancel();
    _longPressTimer = null;
  }

  @override
  void dispose() {
    _cancelLongPress();
    _pointers.clear();
    super.dispose();
  }
}
