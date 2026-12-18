import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../modeling/modeling.dart';
import '../rules/rules.dart';
import 'align_elements.dart';

/// Distribution axis matching `diagram-js/lib/features/distribute-elements`.
enum DistributeAxis { horizontal, vertical }

/// Group of overlapping/grouped shapes treated as one unit during distribution.
final class DistributeGroup {
  const DistributeGroup({
    required this.elements,
    required this.min,
    required this.max,
  });

  final List<DiagramShape> elements;
  final double min;
  final double max;

  double get span => max - min;
}

/// Margin tolerance matching upstream `DistributeElements.js#THRESHOLD`.
const double distributeGroupThreshold = 5.0;

/// Groups [elements] by overlapping projections on [axis] (mirroring
/// `DistributeElements.js`).
List<DistributeGroup> createDistributeGroups(
  List<DiagramShape> elements,
  DistributeAxis axis, {
  double threshold = distributeGroupThreshold,
}) {
  if (elements.isEmpty) return const <DistributeGroup>[];
  final sorted = List<DiagramShape>.of(elements)
    ..sort((a, b) {
      final aStart = axis == DistributeAxis.horizontal ? a.x : a.y;
      final bStart = axis == DistributeAxis.horizontal ? b.x : b.y;
      return aStart.compareTo(bStart);
    });

  final groups = <DistributeGroup>[];
  var currentElements = <DiagramShape>[sorted.first];
  var currentMin = axis == DistributeAxis.horizontal
      ? sorted.first.x
      : sorted.first.y;
  var currentMax = axis == DistributeAxis.horizontal
      ? sorted.first.bounds.right
      : sorted.first.bounds.bottom;

  for (final s in sorted.skip(1)) {
    final sMin = axis == DistributeAxis.horizontal ? s.x : s.y;
    final sMax = axis == DistributeAxis.horizontal
        ? s.bounds.right
        : s.bounds.bottom;
    if (sMin < currentMax + threshold) {
      currentElements.add(s);
      if (sMax > currentMax) currentMax = sMax;
    } else {
      groups.add(
        DistributeGroup(
          elements: currentElements,
          min: currentMin,
          max: currentMax,
        ),
      );
      currentElements = <DiagramShape>[s];
      currentMin = sMin;
      currentMax = sMax;
    }
  }
  groups.add(
    DistributeGroup(
      elements: currentElements,
      min: currentMin,
      max: currentMax,
    ),
  );
  return groups;
}

/// Computes per-shape movement deltas to evenly space [groups] on [axis].
Map<DiagramShape, DiagramPoint> computeDistributeDeltas(
  List<DistributeGroup> groups,
  DistributeAxis axis,
) {
  final deltas = <DiagramShape, DiagramPoint>{};
  if (groups.length < 3) return deltas;

  final totalMin = groups.first.min;
  final totalMax = groups.last.max;
  var occupiedSpan = 0.0;
  for (final g in groups) {
    occupiedSpan += g.span;
  }

  final gap = (totalMax - totalMin - occupiedSpan) / (groups.length - 1);
  var cursor = totalMin;

  for (final g in groups) {
    final shift = (cursor - g.min).roundToDouble();
    for (final el in g.elements) {
      deltas[el] = axis == DistributeAxis.horizontal
          ? DiagramPoint(shift, 0)
          : DiagramPoint(0, shift);
    }
    cursor += g.span + gap;
  }
  return deltas;
}

/// Element distribution service matching `diagram-js/lib/features/distribute-elements`.
class DistributeElements {
  DistributeElements({required this.modeling, required this.rules});

  final Modeling modeling;
  final Rules rules;

  final List<List<DiagramShape> Function(List<DiagramShape>)> _filters =
      <List<DiagramShape> Function(List<DiagramShape>)>[];

  void registerFilter(List<DiagramShape> Function(List<DiagramShape>) filter) {
    _filters.add(filter);
  }

  void trigger(Iterable<DiagramElement> elements, DistributeAxis axis) {
    var eligible = filterAlignOrDistributeShapes(elements);
    for (final f in _filters) {
      eligible = f(eligible);
    }
    final rawRule = rules.evaluate('elements.distribute', <String, Object?>{
      'elements': eligible,
      'axis': axis,
    });
    if (rawRule == false) return;
    final targets = rawRule is List<DiagramShape> ? rawRule : eligible;
    final groups = createDistributeGroups(targets, axis);
    if (groups.length < 3) return;
    modeling.distributeElements(groups, axis);
  }
}
