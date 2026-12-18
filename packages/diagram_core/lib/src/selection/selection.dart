import '../core/event_bus.dart';
import '../model/diagram_element.dart';

/// Selection state manager matching `diagram-js/lib/features/selection`.
final class Selection {
  Selection(this._eventBus) {
    _eventBus.onMany(
      const <String>['shape.removed', 'connection.removed', 'diagram.clear'],
      (event) {
        if (event.type == 'diagram.clear') {
          clear();
          return null;
        }
        final el = event['element'];
        if (el is DiagramElement) {
          deselect(el);
        }
        return null;
      },
    );
  }

  final EventBus _eventBus;
  final List<DiagramElement> _selected = <DiagramElement>[];

  List<DiagramElement> get selectedElements =>
      List<DiagramElement>.unmodifiable(_selected);

  bool isSelected(DiagramElement element) => _selected.contains(element);

  void select(
    Object? elementsOrElement, {
    bool add = false,
  }) {
    final oldSelection = List<DiagramElement>.of(_selected);
    final next = <DiagramElement>[];
    if (add) {
      next.addAll(_selected);
    }

    if (elementsOrElement is DiagramElement) {
      if (!next.contains(elementsOrElement)) {
        next.add(elementsOrElement);
      }
    } else if (elementsOrElement is Iterable<DiagramElement>) {
      for (final el in elementsOrElement) {
        if (!next.contains(el)) {
          next.add(el);
        }
      }
    }

    if (_listEquals(oldSelection, next)) return;
    _selected
      ..clear()
      ..addAll(next);

    _eventBus.fire('selection.changed', <String, Object?>{
      'oldSelection': oldSelection,
      'newSelection': selectedElements,
    });
  }

  void deselect(DiagramElement element) {
    if (!_selected.contains(element)) return;
    final oldSelection = List<DiagramElement>.of(_selected);
    _selected.remove(element);
    _eventBus.fire('selection.changed', <String, Object?>{
      'oldSelection': oldSelection,
      'newSelection': selectedElements,
    });
  }

  void clear() {
    if (_selected.isEmpty) return;
    final oldSelection = List<DiagramElement>.of(_selected);
    _selected.clear();
    _eventBus.fire('selection.changed', <String, Object?>{
      'oldSelection': oldSelection,
      'newSelection': const <DiagramElement>[],
    });
  }

  static bool _listEquals(List<DiagramElement> a, List<DiagramElement> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }
}
