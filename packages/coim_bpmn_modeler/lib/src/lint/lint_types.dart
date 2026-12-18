import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';

/// Diagnostic severity for BPMN linting rules (`bpmnlint`).
enum BpmnLintSeverity { off, warning, error }

/// Separation of BPMN linting concerns (structural correctness vs modeling
/// restrictions vs engine validation vs organizational conventions).
enum BpmnLintCategory { structural, modeling, engine, organizational }

/// Single BPMN lint diagnostic produced by [BpmnLinter].
final class BpmnLintIssue {
  const BpmnLintIssue({
    required this.ruleId,
    required this.severity,
    required this.category,
    required this.message,
    this.elementId,
    this.elementType,
    this.property,
    this.suggestedResolution,
    this.documentationUrl,
  });

  final String ruleId;
  final BpmnLintSeverity severity;
  final BpmnLintCategory category;
  final String message;
  final String? elementId;
  final String? elementType;
  final String? property;
  final String? suggestedResolution;
  final String? documentationUrl;

  @override
  String toString() =>
      '[${severity.name}:$ruleId] ${elementId ?? '<root>'}: $message';
}

/// Contextual index built once per [BpmnLinter.lint] invocation.
final class BpmnLintContext {
  BpmnLintContext({
    required this.definitions,
    required this.elementsById,
    required this.diByElementId,
    required this.diByElement,
    this.ruleOptions = const <String, Object?>{},
  });

  final BpmnDefinitions definitions;
  final Map<String, ModdleElement> elementsById;
  final Map<String, ModdleElement> diByElementId;
  final Map<ModdleElement, ModdleElement> diByElement;
  final Map<String, Object?> ruleOptions;
  final Map<String, Object?> ruleState = <String, Object?>{};

  Object? optionsFor(String ruleId) => ruleOptions[ruleId];
}

/// Reporter passed to [BpmnLintRule.check] / [BpmnLintRule.enter] / [leave].
abstract interface class BpmnLintReporter {
  void report(
    String? elementId,
    String message, {
    String? property,
    String? elementType,
    String? suggestedResolution,
  });
}

/// Abstract contract for built-in and user-supplied BPMN validation rules.
abstract class BpmnLintRule {
  const BpmnLintRule();

  String get id;
  BpmnLintCategory get category;
  BpmnLintSeverity get defaultSeverity;
  String? get documentationUrl => null;

  /// Invoked when entering [node] during pre-order traversal of `definitions`.
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext context,
  ) {}

  /// Invoked when leaving [node] during post-order traversal of `definitions`.
  void leave(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext context,
  ) {}
}

/// Configures active lint rules, severity overrides, and optional per-rule
/// configuration payloads (such as custom size maps for `standard-size`).
final class BpmnLintConfig {
  const BpmnLintConfig({
    this.rules = recommendedSeverities,
    this.ruleOptions = const <String, Object?>{},
  });

  final Map<String, BpmnLintSeverity> rules;
  final Map<String, Object?> ruleOptions;

  /// Matches `bpmnlint/config/recommended.js` (27 active recommended rules).
  static const Map<String, BpmnLintSeverity> recommendedSeverities =
      <String, BpmnLintSeverity>{
        'ad-hoc-sub-process': BpmnLintSeverity.error,
        'conditional-flows': BpmnLintSeverity.error,
        'end-event-required': BpmnLintSeverity.error,
        'event-based-gateway': BpmnLintSeverity.error,
        'event-sub-process-typed-start-event': BpmnLintSeverity.error,
        'fake-join': BpmnLintSeverity.warning,
        'global': BpmnLintSeverity.warning,
        'label-required': BpmnLintSeverity.error,
        'link-event': BpmnLintSeverity.error,
        'no-bpmndi': BpmnLintSeverity.error,
        'no-complex-gateway': BpmnLintSeverity.error,
        'no-disconnected': BpmnLintSeverity.error,
        'no-duplicate-sequence-flows': BpmnLintSeverity.error,
        'no-gateway-join-fork': BpmnLintSeverity.error,
        'no-implicit-split': BpmnLintSeverity.error,
        'no-implicit-end': BpmnLintSeverity.error,
        'no-implicit-start': BpmnLintSeverity.error,
        'no-inclusive-gateway': BpmnLintSeverity.warning,
        'no-multi-instance-termination': BpmnLintSeverity.warning,
        'no-overlapping-elements': BpmnLintSeverity.warning,
        'single-blank-start-event': BpmnLintSeverity.error,
        'single-event-definition': BpmnLintSeverity.error,
        'start-event-required': BpmnLintSeverity.error,
        'sub-process-blank-start-event': BpmnLintSeverity.error,
        'superfluous-gateway': BpmnLintSeverity.warning,
        'superfluous-label': BpmnLintSeverity.warning,
        'superfluous-termination': BpmnLintSeverity.warning,
      };

  static const BpmnLintConfig recommended = BpmnLintConfig();

  /// Returns a derived config with rule severities and/or options overridden.
  BpmnLintConfig withOverrides(
    Map<String, BpmnLintSeverity> overrides, {
    Map<String, Object?>? optionOverrides,
  }) {
    return BpmnLintConfig(
      rules: <String, BpmnLintSeverity>{...rules, ...overrides},
      ruleOptions: optionOverrides == null
          ? ruleOptions
          : <String, Object?>{...ruleOptions, ...optionOverrides},
    );
  }
}

/// Aggregated result of linting a BPMN model.
final class BpmnLintResult {
  BpmnLintResult(this.issues);

  final List<BpmnLintIssue> issues;

  bool get isValid => issues.every((i) => i.severity != BpmnLintSeverity.error);

  List<BpmnLintIssue> get errors =>
      issues.where((i) => i.severity == BpmnLintSeverity.error).toList();

  List<BpmnLintIssue> get warnings =>
      issues.where((i) => i.severity == BpmnLintSeverity.warning).toList();

  Map<String, List<BpmnLintIssue>> get issuesByElement {
    final map = <String, List<BpmnLintIssue>>{};
    for (final issue in issues) {
      final key = issue.elementId;
      if (key == null) continue;
      map.putIfAbsent(key, () => <BpmnLintIssue>[]).add(issue);
    }
    return map;
  }

  Map<String, List<BpmnLintIssue>> get issuesByRule {
    final map = <String, List<BpmnLintIssue>>{};
    for (final issue in issues) {
      map.putIfAbsent(issue.ruleId, () => <BpmnLintIssue>[]).add(issue);
    }
    return map;
  }
}
