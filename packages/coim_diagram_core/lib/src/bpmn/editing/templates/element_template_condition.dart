import 'element_template.dart';

/// Evaluates whether [condition] holds given current property [values] keyed by
/// property `id` and the currently active property set [activeIds].
bool evaluateTemplateCondition(
  ElementTemplateCondition condition,
  Map<String, Object?> values,
  Set<String> activeIds,
) {
  final compound = condition.allMatch;
  if (compound != null) {
    for (final child in compound) {
      if (!evaluateTemplateCondition(child, values, activeIds)) {
        return false;
      }
    }
    return true;
  }

  final propId = condition.property;
  if (propId == null || propId.isEmpty) return true;

  if (condition.isActive != null) {
    final targetActive = activeIds.contains(propId);
    if (targetActive != condition.isActive) return false;
  }

  final currentVal = values[propId];
  if (condition.hasEquals) {
    if (!_valuesEqual(currentVal, condition.equals)) return false;
  }

  final oneOf = condition.oneOf;
  if (oneOf != null) {
    if (!oneOf.any((candidate) => _valuesEqual(currentVal, candidate))) {
      return false;
    }
  }

  return true;
}

bool _valuesEqual(Object? a, Object? b) {
  if (a == b) return true;
  if (a is bool && b is String) {
    return a.toString() == b;
  }
  if (a is String && b is bool) {
    return a == b.toString();
  }
  if ((a == null || a == '') && (b == null || b == '')) {
    return true;
  }
  return a != null && b != null && '$a' == '$b';
}

/// Computes the active property keys (`prop.effectiveKey(index)`) for [template]
/// using fixed-point iteration to support chained `isActive` conditions.
Set<String> computeActiveTemplateProperties(
  ElementTemplate template,
  Map<String, Object?> values,
) {
  var active = <String>{
    for (var i = 0; i < template.properties.length; i++)
      template.properties[i].effectiveKey(i),
  };

  for (var pass = 0; pass < 4; pass++) {
    final next = <String>{};
    for (var i = 0; i < template.properties.length; i++) {
      final prop = template.properties[i];
      final cond = prop.condition;
      if (cond == null || evaluateTemplateCondition(cond, values, active)) {
        next.add(prop.effectiveKey(i));
      }
    }
    if (next.length == active.length && next.containsAll(active)) {
      return next;
    }
    active = next;
  }
  return active;
}
