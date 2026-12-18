import 'dart:collection';

import 'diagram_element.dart';

/// Walks [elements] recursively in depth-first pre-order, invoking [fn] with
/// `(element, depth)`. Returning `false` from [fn] skips descending into that
/// element's children.
void eachElement(
  Iterable<DiagramElement> elements,
  bool? Function(DiagramElement element, int depth) fn, [
  int depth = 0,
]) {
  for (final element in elements) {
    final recurse = fn(element, depth);
    if (recurse != false && element is DiagramContainer) {
      final container = element as DiagramContainer;
      if (container.children.isNotEmpty) {
        eachElement(
          List<DiagramElement>.of(container.children),
          fn,
          depth + 1,
        );
      }
    }
  }
}

/// Collects [elements] and all nested descendants, optionally deduplicated.
List<DiagramElement> selfAndAllChildren(
  Iterable<DiagramElement> elements, {
  bool unique = true,
}) {
  final result = <DiagramElement>[];
  final seen = <DiagramElement>{};
  eachElement(elements, (el, _) {
    if (!unique || seen.add(el)) {
      result.add(el);
    }
    return true;
  });
  return result;
}

/// Collects [elements] and their direct children (no deeper recursion).
List<DiagramElement> selfAndDirectChildren(
  Iterable<DiagramElement> elements, {
  bool unique = true,
}) {
  final result = <DiagramElement>[];
  final seen = <DiagramElement>{};
  for (final el in elements) {
    if (!unique || seen.add(el)) result.add(el);
    if (el is DiagramContainer) {
      for (final child in (el as DiagramContainer).children) {
        if (!unique || seen.add(child)) result.add(child);
      }
    }
  }
  return result;
}

/// Collects all ancestor elements of [element] from immediate parent to root.
List<DiagramElement> getParents(DiagramElement element) {
  final parents = <DiagramElement>[];
  var current = element.parent;
  while (current != null) {
    if (current is DiagramElement) {
      parents.add(current as DiagramElement);
      current = (current as DiagramElement).parent;
    } else {
      break;
    }
  }
  return parents;
}

/// Computes the closure of elements affected when moving/copying/deleting
/// [elements], including enclosed children, labels, attachers, and
/// connections between enclosed elements (matching `diagram-js/lib/util/Elements#getClosure`).
({
  Set<DiagramElement> allShapes,
  Set<DiagramConnection> allConnections,
  Set<DiagramElement> topLevel,
  Set<DiagramConnection> enclosedConnections,
  Set<DiagramElement> enclosedElements,
}) getClosure(Iterable<DiagramElement> elements) {
  final allShapes = <DiagramElement>{};
  final allConnections = <DiagramConnection>{};
  final topLevel = <DiagramElement>{};
  final enclosedConnections = <DiagramConnection>{};
  final enclosedElements = <DiagramElement>{};

  final inputSet = elements.toSet();

  bool hasSelectedAncestor(DiagramElement el) {
    var current = el.parent;
    while (current != null) {
      if (current is DiagramElement) {
        final anc = current as DiagramElement;
        if (inputSet.contains(anc)) return true;
        current = anc.parent;
      } else {
        break;
      }
    }
    return false;
  }

  void addTopLevel(DiagramElement e) {
    if (e is DiagramConnection) {
      allConnections.add(e);
    } else {
      allShapes.add(e);
    }
    if (!hasSelectedAncestor(e)) {
      topLevel.add(e);
    }
    enclosedElements.add(e);
  }

  for (final el in inputSet) {
    addTopLevel(el);
  }

  // Expand children, attachers, and labels recursively
  final queue = Queue<DiagramElement>.from(inputSet);
  while (queue.isNotEmpty) {
    final current = queue.removeFirst();

    if (current is DiagramContainer) {
      for (final child in (current as DiagramContainer).children) {
        if (enclosedElements.add(child)) {
          if (child is DiagramConnection) {
            allConnections.add(child);
            enclosedConnections.add(child);
          } else {
            allShapes.add(child);
          }
          queue.add(child);
        }
      }
    }

    if (current is DiagramShape) {
      for (final attacher in current.attachers) {
        if (enclosedElements.add(attacher)) {
          allShapes.add(attacher);
          queue.add(attacher);
        }
      }
    }

    for (final label in current.labels) {
      if (enclosedElements.add(label)) {
        allShapes.add(label);
        queue.add(label);
      }
    }
  }

  // Include connections touching enclosed elements, and include labels on
  // newly discovered enclosed connections.
  void addConnectionLabels(DiagramConnection conn) {
    for (final label in conn.labels) {
      if (enclosedElements.add(label)) {
        allShapes.add(label);
      }
    }
  }

  for (final conn in enclosedConnections.toList()) {
    addConnectionLabels(conn);
  }

  for (final el in enclosedElements.toList()) {
    for (final conn in el.incoming) {
      allConnections.add(conn);
      if (enclosedElements.contains(conn.source) &&
          enclosedElements.contains(conn.target)) {
        if (enclosedConnections.add(conn)) {
          addConnectionLabels(conn);
        }
      }
    }
    for (final conn in el.outgoing) {
      allConnections.add(conn);
      if (enclosedElements.contains(conn.source) &&
          enclosedElements.contains(conn.target)) {
        if (enclosedConnections.add(conn)) {
          addConnectionLabels(conn);
        }
      }
    }
  }

  return (
    allShapes: allShapes,
    allConnections: allConnections,
    topLevel: topLevel,
    enclosedConnections: enclosedConnections,
    enclosedElements: enclosedElements,
  );
}

/// Breadth-first graph traversal over outgoing connections starting at [start].
List<DiagramElement> bfsOutgoing(
  DiagramElement start, {
  bool Function(DiagramConnection connection)? traverseFilter,
}) {
  final visited = <DiagramElement>{start};
  final queue = Queue<DiagramElement>()..add(start);
  final order = <DiagramElement>[];

  while (queue.isNotEmpty) {
    final current = queue.removeFirst();
    order.add(current);
    for (final conn in current.outgoing) {
      if (traverseFilter != null && !traverseFilter(conn)) continue;
      final next = conn.target;
      if (next != null && visited.add(next)) {
        queue.add(next);
      }
    }
  }
  return order;
}

/// Depth-first graph traversal over outgoing connections starting at [start].
List<DiagramElement> dfsOutgoing(
  DiagramElement start, {
  bool Function(DiagramConnection connection)? traverseFilter,
}) {
  final visited = <DiagramElement>{};
  final order = <DiagramElement>[];

  void visit(DiagramElement el) {
    if (!visited.add(el)) return;
    order.add(el);
    for (final conn in el.outgoing) {
      if (traverseFilter != null && !traverseFilter(conn)) continue;
      final next = conn.target;
      if (next != null) visit(next);
    }
  }

  visit(start);
  return order;
}
