import 'package:bpmn_moddle/bpmn_moddle.dart';

import '../headless_bpmn_modeler.dart' show BpmnModdleProfile;

/// Target execution dialect for an Element Template.
enum ElementTemplateDialect {
  camunda7,
  zeebe,
}

/// Visual input control type for a template property.
enum ElementTemplatePropertyType {
  string,
  text,
  boolean,
  dropdown,
  hidden,
}

/// FEEL expression mode declared by an element template property.
enum ElementTemplateFeelMode {
  none,
  optional,
  requiredMode,
  staticMode,
}

/// Category grouping shown in the element template chooser.
final class ElementTemplateCategory {
  const ElementTemplateCategory({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

/// Custom SVG data URI / icon metadata declared on a template.
final class ElementTemplateIcon {
  const ElementTemplateIcon({required this.contents});

  final String contents;
}

/// Target BPMN element type to morph to when applying a template.
final class ElementTemplateElementType {
  const ElementTemplateElementType({
    required this.value,
    this.eventDefinition,
  });

  final String value;
  final String? eventDefinition;
}

/// Deprecation notice metadata on a template.
final class ElementTemplateDeprecation {
  const ElementTemplateDeprecation({
    this.message,
    this.documentationRef,
  });

  final String? message;
  final String? documentationRef;
}

/// Visual group declared by a template for organizing properties.
final class ElementTemplateGroup {
  const ElementTemplateGroup({
    required this.id,
    required this.label,
    this.openByDefault = true,
    this.tooltip,
  });

  final String id;
  final String label;
  final bool openByDefault;
  final String? tooltip;
}

/// Selectable dropdown option for an `ElementTemplatePropertyType.dropdown` field.
final class ElementTemplateChoice {
  const ElementTemplateChoice({
    required this.name,
    required this.value,
  });

  final String name;
  final String value;
}

/// Regular expression constraint declared on a template property.
final class ElementTemplatePatternConstraint {
  const ElementTemplatePatternConstraint({
    required this.value,
    this.message,
  });

  final String value;
  final String? message;
}

/// Validation constraints declared on a template property.
final class ElementTemplateConstraints {
  const ElementTemplateConstraints({
    this.notEmpty = false,
    this.minLength,
    this.maxLength,
    this.pattern,
  });

  final bool notEmpty;
  final int? minLength;
  final int? maxLength;
  final ElementTemplatePatternConstraint? pattern;

  /// Validates [value] against configured constraints, returning a human-readable
  /// error message or `null` when valid.
  String? validate(Object? value) {
    final text = value == null ? '' : '$value';
    if (notEmpty && text.trim().isEmpty) {
      return 'Must not be empty.';
    }
    if (minLength != null && text.isNotEmpty && text.length < minLength!) {
      return 'Must be at least $minLength characters.';
    }
    if (maxLength != null && text.length > maxLength!) {
      return 'Must be at most $maxLength characters.';
    }
    final pat = pattern;
    if (pat != null && text.isNotEmpty) {
      try {
        final re = RegExp(pat.value);
        if (!re.hasMatch(text)) {
          return pat.message ?? 'Does not match required pattern (${pat.value}).';
        }
      } on FormatException {
        return pat.message ?? 'Invalid validation pattern.';
      }
    }
    return null;
  }
}

/// Conditional visibility specification attached to a template property.
final class ElementTemplateCondition {
  const ElementTemplateCondition({
    this.property,
    this.equals,
    this.hasEquals = false,
    this.oneOf,
    this.isActive,
    this.allMatch,
  });

  final String? property;
  final Object? equals;
  final bool hasEquals;
  final List<Object?>? oneOf;
  final bool? isActive;
  final List<ElementTemplateCondition>? allMatch;
}

/// Binding mapping a template property to BPMN / Camunda / Zeebe model state.
final class ElementTemplateBinding {
  const ElementTemplateBinding({
    required this.type,
    this.name,
    this.property,
    this.source,
    this.sourceExpression,
    this.target,
    this.variables,
    this.expression,
    this.scriptFormat,
    this.event,
    this.implementationType,
    this.key,
    this.errorRef,
  });

  final String type;
  final String? name;
  final String? property;
  final String? source;
  final String? sourceExpression;
  final String? target;
  final String? variables;
  final String? expression;
  final String? scriptFormat;
  final String? event;
  final String? implementationType;
  final String? key;
  final String? errorRef;

  /// Canonical key identifying what BPMN/extension location this binding writes.
  String get canonicalKey => <String?>[
        type,
        name,
        property,
        key,
        source,
        sourceExpression,
        target,
        variables,
        event,
        implementationType,
        errorRef,
      ].where((s) => s != null && s.isNotEmpty).join('|');
}

/// Single property definition inside an [ElementTemplate].
final class ElementTemplateProperty {
  const ElementTemplateProperty({
    this.id,
    this.label,
    this.description,
    required this.type,
    this.value,
    this.optional = false,
    this.editable = true,
    this.feel = ElementTemplateFeelMode.none,
    this.language,
    this.group,
    this.choices = const <ElementTemplateChoice>[],
    this.constraints,
    this.condition,
    required this.binding,
  });

  final String? id;
  final String? label;
  final String? description;
  final ElementTemplatePropertyType type;
  final Object? value;
  final bool optional;
  final bool editable;
  final ElementTemplateFeelMode feel;
  final String? language;
  final String? group;
  final List<ElementTemplateChoice> choices;
  final ElementTemplateConstraints? constraints;
  final ElementTemplateCondition? condition;
  final ElementTemplateBinding binding;

  String effectiveKey(int index) => id ?? '__idx_$index';
}

/// Parsed Camunda 7 or Camunda 8 / Zeebe JSON Element Template.
final class ElementTemplate {
  const ElementTemplate({
    required this.id,
    required this.name,
    this.version,
    this.schema,
    required this.dialect,
    this.description,
    this.documentationRef,
    this.category,
    this.icon,
    required this.appliesTo,
    this.elementType,
    this.engines = const <String, String>{},
    this.deprecated,
    this.groups = const <ElementTemplateGroup>[],
    this.properties = const <ElementTemplateProperty>[],
    this.rawJson = const <String, Object?>{},
  });

  final String id;
  final String name;
  final int? version;
  final String? schema;
  final ElementTemplateDialect dialect;
  final String? description;
  final String? documentationRef;
  final ElementTemplateCategory? category;
  final ElementTemplateIcon? icon;
  final List<String> appliesTo;
  final ElementTemplateElementType? elementType;
  final Map<String, String> engines;
  final ElementTemplateDeprecation? deprecated;
  final List<ElementTemplateGroup> groups;
  final List<ElementTemplateProperty> properties;
  final Map<String, Object?> rawJson;

  String get versionKey => '$id::${version ?? -1}';

  /// Whether this template may be applied to [bo] according to `appliesTo`.
  bool appliesToElement(ModdleElement bo) {
    for (final type in appliesTo) {
      if (bo.instanceOf(type)) return true;
    }
    return false;
  }

  /// Whether this template matches [profile] (`standard` allows both dialects).
  bool isCompatibleWithProfile(BpmnModdleProfile profile) {
    return switch (profile) {
      BpmnModdleProfile.standard => true,
      BpmnModdleProfile.camunda7 => dialect == ElementTemplateDialect.camunda7,
      BpmnModdleProfile.zeebe => dialect == ElementTemplateDialect.zeebe,
    };
  }
}

/// Validation issue emitted while loading JSON element templates.
final class ElementTemplateValidationIssue {
  const ElementTemplateValidationIssue({
    required this.path,
    required this.message,
    this.severity = 'error',
  });

  final String path;
  final String message;
  final String severity;

  bool get isError => severity == 'error';

  @override
  String toString() => '[$severity] $path: $message';
}

/// Result of parsing and validating one or more JSON Element Templates.
final class ElementTemplateLoadResult {
  const ElementTemplateLoadResult({
    required this.templates,
    required this.issues,
  });

  final List<ElementTemplate> templates;
  final List<ElementTemplateValidationIssue> issues;

  bool get hasErrors => issues.any((i) => i.isError);
}
