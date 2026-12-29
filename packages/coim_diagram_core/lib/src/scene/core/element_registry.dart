import '../geometry/point.dart';
import '../geometry/rect.dart';
import '../geometry/spatial_index.dart';
import '../model/diagram_element.dart';
import 'event_bus.dart';

/// Tracks all active [DiagramElement]s by ID and indexes their bounds in a
/// [SpatialIndex] for O(log N) viewport culling and hit testing.
final class ElementRegistry {
  ElementRegistry(this._eventBus);

  final EventBus _eventBus;
  final Map<String, DiagramElement> _elements = <String, DiagramElement>{};
  final SpatialIndex<DiagramElement> _spatialIndex =
      SpatialIndex<DiagramElement>();

  int get length => _elements.length;

  /// Registers [element] and indexes its spatial bounds.
  void add(DiagramElement element) {
    if (_elements.containsKey(element.id)) {
      throw StateError('Element with id <${element.id}> already registered.');
    }
    _elements[element.id] = element;
    if (!element.isRoot) {
      _spatialIndex.insert(element, element.bounds);
    }
  }

  /// Unregisters [elementOrId] from registry and spatial index.
  void remove(Object elementOrId) {
    final element = elementOrId is DiagramElement
        ? elementOrId
        : _elements[elementOrId.toString()];
    if (element == null) return;
    _elements.remove(element.id);
    _spatialIndex.remove(element);
  }

  /// Updates the ID of [element] to [newId] cleanly.
  void updateId(DiagramElement element, String newId) {
    if (element.id == newId) return;
    if (_elements.containsKey(newId)) {
      throw StateError('Element with id <$newId> already exists.');
    }
    final oldId = element.id;
    _elements.remove(oldId);
    element.id = newId;
    _elements[newId] = element;
    _eventBus.fire('element.updateId', <String, Object?>{
      'element': element,
      'oldId': oldId,
      'newId': newId,
    });
  }

  /// Re-indexes the bounds of [element] after movement, resize, or waypoint edit.
  void updateBounds(DiagramElement element) {
    if (!_elements.containsKey(element.id) || element.isRoot) return;
    _spatialIndex.update(element, element.bounds);
  }

  /// Looks up an element by [id].
  DiagramElement? get(String id) => _elements[id];

  bool contains(String id) => _elements.containsKey(id);

  /// Snapshot of all registered elements.
  List<DiagramElement> getAll() =>
      List<DiagramElement>.unmodifiable(_elements.values);

  List<DiagramElement> filter(bool Function(DiagramElement element) predicate) {
    return _elements.values.where(predicate).toList();
  }

  DiagramElement? find(bool Function(DiagramElement element) predicate) {
    for (final el in _elements.values) {
      if (predicate(el)) return el;
    }
    return null;
  }

  void forEach(void Function(DiagramElement element) fn) {
    for (final el in _elements.values.toList()) {
      fn(el);
    }
  }

  /// Queries all non-root elements intersecting [viewport].
  List<DiagramElement> queryRect(DiagramRect viewport) =>
      _spatialIndex.queryRect(viewport);

  /// Queries all non-root elements within [tolerance] of [point].
  List<DiagramElement> queryPoint(DiagramPoint point, {double tolerance = 0}) =>
      _spatialIndex.queryPoint(point, tolerance: tolerance);

  void clear() {
    _elements.clear();
    _spatialIndex.clear();
  }
}
