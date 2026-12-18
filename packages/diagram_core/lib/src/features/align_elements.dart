import '../geometry/point.dart';
import '../model/diagram_element.dart';
import '../modeling/modeling.dart';
import '../rules/rules.dart';

/// Alignment directions matching `diagram-js/lib/features/align-elements`.
enum AlignDirection {
  left,
  center,
  right,
  top,
  middle,
  bottom,
}

/// Filters connections, labels, attachers, roots, and nested descendants whose
/// ancestors are also selected (`align` / `distribute` normalization).
List<DiagramShape> filterAlignOrDistributeShapes(
  Iterable<DiagramElement> elements,
) {
  final shapes = elements
      .whereType<DiagramShape>()
      .where((s) => !s.isRoot && !s.isLabel && s.host == null)
      .toList();
  final set = shapes.toSet();
  return shapes.where((s) {
    var anc = s.parent;
    while (anc is DiagramElement) {
      if (set.contains(anc)) return false;
      anc = (anc as DiagramElement).parent;
    }
    return true;
  }).toList();
}

double _majorityCenter(Iterable<double> coords, double fallback) {
  final counts = <double, int>{};
  for (final c in coords) {
    counts[c] = (counts[c] ?? 0) + 1;
  }
  double? bestCoord;
  var bestCount = 1;
  counts.forEach((coord, count) {
    if (count > bestCount) {
      bestCount = count;
      bestCoord = coord;
    }
  });
  return bestCoord ?? fallback;
}

/// Computes per-shape movement deltas to align [elements] along [alignment].
Map<DiagramShape, DiagramPoint> computeAlignDeltas(
  List<DiagramShape> elements,
  AlignDirection alignment,
) {
  final deltas = <DiagramShape, DiagramPoint>{};
  if (elements.length < 2) return deltas;

  var minX = elements.first.x;
  var minY = elements.first.y;
  var maxX = elements.first.bounds.right;
  var maxY = elements.first.bounds.bottom;
  for (final s in elements.skip(1)) {
    if (s.x < minX) minX = s.x;
    if (s.y < minY) minY = s.y;
    if (s.bounds.right > maxX) maxX = s.bounds.right;
    if (s.bounds.bottom > maxY) maxY = s.bounds.bottom;
  }

  final centerX = alignment == AlignDirection.center
      ? _majorityCenter(
          elements.map((s) => (s.x + s.width / 2).roundToDouble()),
          (minX + maxX) / 2,
        )
      : (minX + maxX) / 2;
  final middleY = alignment == AlignDirection.middle
      ? _majorityCenter(
          elements.map((s) => (s.y + s.height / 2).roundToDouble()),
          (minY + maxY) / 2,
        )
      : (minY + maxY) / 2;

  for (final s in elements) {
    final dx = switch (alignment) {
      AlignDirection.left => minX - s.x,
      AlignDirection.center => centerX - (s.x + s.width / 2),
      AlignDirection.right => maxX - s.bounds.right,
      _ => 0.0,
    };
    final dy = switch (alignment) {
      AlignDirection.top => minY - s.y,
      AlignDirection.middle => middleY - (s.y + s.height / 2),
      AlignDirection.bottom => maxY - s.bounds.bottom,
      _ => 0.0,
    };
    deltas[s] = DiagramPoint(dx.roundToDouble(), dy.roundToDouble());
  }
  return deltas;
}

/// Element alignment service matching `diagram-js/lib/features/align-elements`.
class AlignElements {
  AlignElements({
    required this.modeling,
    required this.rules,
  });

  final Modeling modeling;
  final Rules rules;

  void trigger(Iterable<DiagramElement> elements, AlignDirection alignment) {
    final eligible = filterAlignOrDistributeShapes(elements);
    final rawRule = rules.evaluate('elements.align', <String, Object?>{
      'elements': eligible,
      'alignment': alignment,
    });
    if (rawRule == false) return;
    final targets = rawRule is List<DiagramShape> ? rawRule : eligible;
    if (targets.length < 2) return;
    modeling.alignElements(targets, alignment);
  }
}
