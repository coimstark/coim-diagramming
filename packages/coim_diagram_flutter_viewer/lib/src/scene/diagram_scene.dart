import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/foundation.dart';

import 'render_caches.dart';

/// Eight cardinal/diagonal resize handle anchors on a selected shape.
enum ResizeHandle {
  topLeft,
  top,
  topRight,
  right,
  bottomRight,
  bottom,
  bottomLeft,
  left,
}

/// Retained diagram scene model synchronizing [DiagramScene] graph mutations
/// with a QuadTree [SpatialIndex] and layered `CustomPainter` revision signals.
///
/// Structural mutations bump [sceneRevision]; ephemeral pointer feedback
/// (hover, drag ghosts, resize previews, connection previews, lasso box) bumps
/// only [interactionRevision] so scene `RepaintBoundary` layers stay cached.
class DiagramSceneController extends ChangeNotifier {
  DiagramSceneController(this.diagramScene, {DiagramRenderCache? renderCache})
    : renderCache = renderCache ?? DiagramRenderCache() {
    _subscriptions.add(
      diagramScene.eventBus.on('import.render.start', (_) {
        _suppressSceneRebuild = true;
        return null;
      }),
    );
    _subscriptions.add(
      diagramScene.eventBus.onMany(
        const <String>['import.render.complete', 'import.done'],
        (_) {
          if (_suppressSceneRebuild) {
            _suppressSceneRebuild = false;
            rebuildScene();
          }
          return null;
        },
      ),
    );
    _subscriptions.add(
      diagramScene.eventBus.onMany(
        const <String>[
          'root.set',
          'shape.added',
          'shape.removed',
          'shape.changed',
          'connection.added',
          'connection.removed',
          'connection.changed',
          'elements.changed',
          'element.marker.update',
          'diagram.clear',
        ],
        (event) {
          if (event.type == 'diagram.clear') {
            _suppressSceneRebuild = false;
            this.renderCache.clear();
            clearTransientState(notify: false);
            rebuildScene();
            return null;
          }
          final el = event['element'];
          if (el is DiagramElement) {
            this.renderCache.evictByPrefix('${el.id}::');
          }
          if (_suppressSceneRebuild) return null;
          rebuildScene();
          return null;
        },
      ),
    );
    _subscriptions.add(
      diagramScene.eventBus.on('selection.changed', (_) {
        notifyInteractionChanged();
        return null;
      }),
    );
    rebuildScene();
  }

  final DiagramScene diagramScene;
  DiagramScene get diagram => diagramScene;
  final DiagramRenderCache renderCache;
  final SpatialIndex<DiagramElement> spatialIndex =
      SpatialIndex<DiagramElement>();

  final List<VoidCallback> _subscriptions = <VoidCallback>[];
  final List<DiagramElement> _orderedElements = <DiagramElement>[];
  final Map<DiagramElement, int> _zIndex = Map<DiagramElement, int>.identity();

  final ValueNotifier<int> sceneRevision = ValueNotifier<int>(0);
  final ValueNotifier<int> interactionRevision = ValueNotifier<int>(0);
  bool _suppressSceneRebuild = false;

  List<DiagramElement> get orderedElements =>
      List<DiagramElement>.unmodifiable(_orderedElements);

  // ---- Transient interaction state ----
  String? hoveredElementId;
  List<DiagramElement> draggingElements = const <DiagramElement>[];
  DiagramPoint dragDelta = DiagramPoint.zero;
  bool dragAllowed = true;
  DiagramElement? dragTarget;
  bool dragAttach = false;

  DiagramShape? resizingShape;
  DiagramRect? resizePreviewBounds;
  ResizeHandle? activeResizeHandle;

  DiagramElement? connectSource;
  DiagramElement? connectTarget;
  DiagramPoint? connectCursor;
  List<DiagramPoint> connectPreviewWaypoints = const <DiagramPoint>[];
  bool connectAllowed = false;

  DiagramConnection? editingConnection;
  int? editingWaypointIndex;
  DiagramPoint? editingWaypointPreview;
  List<DiagramPoint>? editingWaypointsPreview;
  DiagramElement? reconnectTarget;
  bool reconnectAllowed = false;

  DiagramRect? lassoRect;

  DiagramPoint? spaceStart;
  DiagramPoint? spaceCurrent;
  bool? spaceHorizontal;

  List<Object> snapGuides = const <Object>[];

  DiagramShape? createPreviewShape;
  DiagramPoint? createPreviewPos;
  bool createAllowed = true;
  DiagramElement? createTarget;
  bool createAttach = false;

  void rebuildScene() {
    _orderedElements.clear();
    _zIndex.clear();
    spatialIndex.clear();

    final root = diagram.canvas.rootElement;
    if (root != null) {
      final seen = Set<DiagramElement>.identity();
      void visit(DiagramElement el) {
        if (el.hidden || !seen.add(el)) return;
        if (!identical(el, root)) {
          _zIndex[el] = _orderedElements.length;
          _orderedElements.add(el);
          final b = el.bounds;
          if (b.width > 0 || b.height > 0 || el is DiagramConnection) {
            spatialIndex.insert(el, b.expand(6));
          }
        }
        if (el is DiagramShape && el.collapsed && el.children.isNotEmpty) {
          for (final lbl in el.labels) {
            visit(lbl);
          }
          return;
        }
        if (el is DiagramContainer) {
          for (final child in (el as DiagramContainer).children) {
            visit(child);
          }
        }
        for (final lbl in el.labels) {
          visit(lbl);
        }
      }

      visit(root);
    }

    sceneRevision.value++;
    notifyListeners();
  }

  /// Queries [spatialIndex] for elements intersecting [rect], returned in
  /// stable paint z-order.
  List<DiagramElement> queryVisible(DiagramRect rect) {
    final hits = spatialIndex.queryRect(rect);
    hits.sort((a, b) => (_zIndex[a] ?? 0).compareTo(_zIndex[b] ?? 0));
    return hits;
  }

  void notifyInteractionChanged() {
    interactionRevision.value++;
    notifyListeners();
  }

  void clearTransientState({bool notify = true}) {
    draggingElements = const <DiagramElement>[];
    dragDelta = DiagramPoint.zero;
    dragAllowed = true;
    dragTarget = null;
    dragAttach = false;
    resizingShape = null;
    resizePreviewBounds = null;
    activeResizeHandle = null;
    connectSource = null;
    connectTarget = null;
    connectCursor = null;
    connectPreviewWaypoints = const <DiagramPoint>[];
    connectAllowed = false;
    editingConnection = null;
    editingWaypointIndex = null;
    editingWaypointPreview = null;
    editingWaypointsPreview = null;
    reconnectTarget = null;
    reconnectAllowed = false;
    lassoRect = null;
    spaceStart = null;
    spaceCurrent = null;
    spaceHorizontal = null;
    snapGuides = const <Object>[];
    createPreviewShape = null;
    createPreviewPos = null;
    createAllowed = true;
    createTarget = null;
    createAttach = false;
    if (notify) {
      notifyInteractionChanged();
    }
  }

  @override
  void dispose() {
    for (final cancel in _subscriptions) {
      cancel();
    }
    _subscriptions.clear();
    renderCache.clear();
    sceneRevision.dispose();
    interactionRevision.dispose();
    super.dispose();
  }
}
