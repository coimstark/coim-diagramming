import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

final class _BpmnOrderEntry {
  const _BpmnOrderEntry({
    required this.type,
    required this.level,
    this.containers,
  });

  final String type;
  final int level;
  final List<String>? containers;
}

/// BPMN-specific z-order and semantic parent container resolver during
/// element creation and movement (matching
/// `bpmn-js/lib/features/ordering/BpmnOrderingProvider.js`).
class BpmnOrderingProvider extends CommandInterceptor {
  BpmnOrderingProvider({required EventBus eventBus, required this.canvas})
    : super(eventBus) {
    preExecute(const <String>['shape.create', 'connection.create'], (
      cmd,
      context,
      _,
    ) {
      final element =
          (context['shape'] ?? context['connection']) as DiagramElement?;
      final parent = context['parent'] as DiagramContainer?;
      if (element == null || parent == null) return;
      if (context.containsKey('parentIndex') &&
          context['parentIndex'] != null) {
        return;
      }

      final ordering = getOrdering(element, parent);
      if (ordering != null) {
        if (ordering.parent != null) {
          context['parent'] = ordering.parent;
        }
        if (ordering.index != null) {
          context['parentIndex'] = ordering.index;
        }
      }
    });

    preExecute(const <String>['shape.move', 'connection.move'], (
      cmd,
      context,
      _,
    ) {
      final element =
          (context['shape'] ?? context['connection']) as DiagramElement?;
      if (element == null) return;
      if (context.containsKey('newParentIndex') &&
          context['newParentIndex'] != null) {
        return;
      }
      final parent =
          (context['newParent'] as DiagramContainer?) ?? element.parent;
      if (parent == null) return;

      final ordering = getOrdering(element, parent);
      if (ordering != null) {
        if (ordering.parent != null) {
          context['newParent'] = ordering.parent;
        }
        if (ordering.index != null) {
          context['newParentIndex'] = ordering.index;
        }
      }
    });
  }

  final DiagramCanvas canvas;

  static const List<_BpmnOrderEntry> _orders = <_BpmnOrderEntry>[
    _BpmnOrderEntry(type: 'bpmn:SubProcess', level: 6),
    _BpmnOrderEntry(
      type: 'bpmn:SequenceFlow',
      level: 9,
      containers: <String>['bpmn:Participant', 'bpmn:FlowElementsContainer'],
    ),
    _BpmnOrderEntry(
      type: 'bpmn:DataAssociation',
      level: 9,
      containers: <String>['bpmn:Collaboration', 'bpmn:FlowElementsContainer'],
    ),
    _BpmnOrderEntry(type: 'bpmn:TextAnnotation', level: 9),
    _BpmnOrderEntry(
      type: 'bpmn:MessageFlow',
      level: 9,
      containers: <String>['bpmn:Collaboration'],
    ),
    _BpmnOrderEntry(
      type: 'bpmn:Association',
      level: 6,
      containers: <String>[
        'bpmn:Participant',
        'bpmn:FlowElementsContainer',
        'bpmn:Collaboration',
      ],
    ),
    _BpmnOrderEntry(type: 'bpmn:BoundaryEvent', level: 8),
    _BpmnOrderEntry(
      type: 'bpmn:Group',
      level: 10,
      containers: <String>['bpmn:Collaboration', 'bpmn:FlowElementsContainer'],
    ),
    _BpmnOrderEntry(type: 'bpmn:FlowElement', level: 5),
    _BpmnOrderEntry(type: 'bpmn:Participant', level: -2),
    _BpmnOrderEntry(type: 'bpmn:Lane', level: -1),
  ];

  static _BpmnOrderEntry _getOrder(DiagramElement element) {
    if (element.isLabel) {
      return const _BpmnOrderEntry(type: 'label', level: 10);
    }
    for (final entry in _orders) {
      if (isBpmn(element, entry.type)) {
        return entry;
      }
    }
    return const _BpmnOrderEntry(type: 'unknown', level: 1);
  }

  static DiagramContainer? _findActualParent(
    DiagramContainer? newParent,
    List<String> containers,
  ) {
    var current = newParent;
    while (current != null) {
      if (isAnyBpmn(current, containers)) {
        return current;
      }
      final next = current is DiagramElement
          ? (current as DiagramElement).parent
          : null;
      current = next;
    }
    return null;
  }

  /// Computes target `(parent, index)` (`null` index means append at end).
  ({DiagramContainer? parent, int? index})? getOrdering(
    DiagramElement element,
    DiagramContainer? newParent,
  ) {
    if (newParent == null) return null;

    if (element.isLabel || isBpmn(element, 'bpmn:TextAnnotation')) {
      final rootParent =
          (newParent is DiagramElement
              ? canvas.findRoot(newParent as DiagramElement)
              : null) ??
          canvas.rootElement;
      return (parent: rootParent, index: null);
    }

    final order = _getOrder(element);
    var resolvedParent = newParent;
    if (order.containers != null) {
      final actual = _findActualParent(newParent, order.containers!);
      if (actual == null) {
        return null;
      }
      resolvedParent = actual;
    }

    final children = resolvedParent.children;
    final currentIndex = children.indexOf(element);
    var insertIndex = -1;
    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      if (!element.isLabel && child.isLabel) {
        continue;
      }
      if (order.level < _getOrder(child).level) {
        insertIndex = i;
        break;
      }
    }

    if (insertIndex != -1 && currentIndex != -1 && currentIndex < insertIndex) {
      insertIndex -= 1;
    }

    return (
      parent: resolvedParent,
      index: insertIndex == -1 ? null : insertIndex,
    );
  }
}
