import 'package:diagram_core/diagram_core.dart';

import 'model_util.dart';

const double textAnnotationPadding = 7.0;

/// Returns all `bpmn:TextAnnotation` elements connected to [element] via
/// `bpmn:Association`.
List<({DiagramShape annotation, DiagramConnection association})>
    getElementAnnotations(DiagramElement element) {
  final result =
      <({DiagramShape annotation, DiagramConnection association})>[];

  for (final conn in element.incoming) {
    final src = conn.source;
    if (isBpmn(conn, 'bpmn:Association') &&
        src is DiagramShape &&
        isBpmn(src, 'bpmn:TextAnnotation')) {
      result.add((annotation: src, association: conn));
    }
  }

  for (final conn in element.outgoing) {
    final tgt = conn.target;
    if (isBpmn(conn, 'bpmn:Association') &&
        tgt is DiagramShape &&
        isBpmn(tgt, 'bpmn:TextAnnotation')) {
      result.add((annotation: tgt, association: conn));
    }
  }

  return result;
}

/// Recursively collects deduplicated `bpmn:TextAnnotation` elements and their
/// `bpmn:Association`s connected to [elements] and any of their descendants
/// (matching `bpmn-js/lib/util/AnnotationUtil.js`).
List<({DiagramShape annotation, List<DiagramConnection> associations})>
    collectElementsAnnotations(Iterable<DiagramElement> elements) {
  final grouped = <DiagramShape, List<DiagramConnection>>{};

  for (final element in selfAndAllChildren(elements)) {
    for (final entry in getElementAnnotations(element)) {
      grouped
          .putIfAbsent(entry.annotation, () => <DiagramConnection>[])
          .add(entry.association);
    }
  }

  return grouped.entries
      .map((e) => (annotation: e.key, associations: e.value))
      .toList();
}
