import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';

import 'lint_types.dart';
import 'recommended_rules.dart';

/// Native BPMN 2.0.2 linting engine modeled on `bpmnlint@12.2.0`.
///
/// Traverses [BpmnDefinitions] in a single pass, executing built-in and
/// user-registered [BpmnLintRule]s with configurable per-rule severities.
class BpmnLinter {
  BpmnLinter({
    this.config = BpmnLintConfig.recommended,
    List<BpmnLintRule> customRules = const <BpmnLintRule>[],
  }) : _rulesById = <String, BpmnLintRule>{
         for (final r in createBuiltInBpmnLintRules()) r.id: r,
         for (final r in customRules) r.id: r,
       },
       _customRuleIds = customRules.map((r) => r.id).toSet();

  final BpmnLintConfig config;
  final Map<String, BpmnLintRule> _rulesById;
  final Set<String> _customRuleIds;

  /// Runs all configured lint rules against [definitions].
  BpmnLintResult lint(BpmnDefinitions definitions) {
    final elementsById = <String, ModdleElement>{};
    final diByElementId = <String, ModdleElement>{};
    final diByElement = <ModdleElement, ModdleElement>{};

    for (final diagram in definitions.diagrams) {
      final plane = diagram.plane;
      if (plane == null) continue;
      for (final pe in plane.planeElement) {
        final bpmnEl = pe.get('bpmnElement');
        if (bpmnEl is ModdleElement) {
          diByElement[bpmnEl] = pe;
          final id = bpmnEl.get('id');
          if (id is String && id.isNotEmpty) {
            diByElementId[id] = pe;
          }
        }
      }
    }

    final issues = <BpmnLintIssue>[];
    final context = BpmnLintContext(
      definitions: definitions,
      elementsById: elementsById,
      diByElementId: diByElementId,
      diByElement: diByElement,
      ruleOptions: config.ruleOptions,
    );

    final activeRules = <({BpmnLintRule rule, _CollectingReporter reporter})>[];
    for (final entry in _rulesById.entries) {
      final severity = config.rules[entry.key] ?? BpmnLintSeverity.off;
      if (severity != BpmnLintSeverity.off) {
        activeRules.add((
          rule: entry.value,
          reporter: _CollectingReporter(
            rule: entry.value,
            severity: severity,
            elementsById: elementsById,
            issues: issues,
          ),
        ));
      }
    }

    for (final id in _customRuleIds) {
      if (!config.rules.containsKey(id)) {
        final r = _rulesById[id]!;
        if (r.defaultSeverity != BpmnLintSeverity.off) {
          activeRules.add((
            rule: r,
            reporter: _CollectingReporter(
              rule: r,
              severity: r.defaultSeverity,
              elementsById: elementsById,
              issues: issues,
            ),
          ));
        }
      }
    }

    final visited = <ModdleElement>{};

    void indexIds(ModdleElement node) {
      if (!visited.add(node)) return;
      final id = node.get('id');
      if (id is String && id.isNotEmpty) {
        elementsById[id] = node;
      }
      for (final prop in node.moddleDescriptor.properties) {
        if (prop.isVirtual ||
            prop.isReference ||
            !node.hasProperty(prop.name)) {
          continue;
        }
        final val = node.get(prop.name);
        if (val is ModdleElement) {
          indexIds(val);
        } else if (val is List) {
          for (final item in val) {
            if (item is ModdleElement) indexIds(item);
          }
        }
      }
    }

    indexIds(definitions);
    visited.clear();

    void traverse(ModdleElement node) {
      if (!visited.add(node)) return;

      for (final active in activeRules) {
        active.rule.enter(node, active.reporter, context);
      }

      for (final prop in node.moddleDescriptor.properties) {
        if (prop.isVirtual ||
            prop.isReference ||
            !node.hasProperty(prop.name)) {
          continue;
        }
        final val = node.get(prop.name);
        if (val is ModdleElement) {
          traverse(val);
        } else if (val is List) {
          for (final item in val) {
            if (item is ModdleElement) traverse(item);
          }
        }
      }

      for (final active in activeRules) {
        active.rule.leave(node, active.reporter, context);
      }
    }

    traverse(definitions);
    return BpmnLintResult(List<BpmnLintIssue>.unmodifiable(issues));
  }

  /// Parses [xml] and lints its root `bpmn:Definitions`.
  BpmnLintResult lintXml(String xml, {BpmnModdle? moddle}) {
    final engine = moddle ?? BpmnModdle();
    final defs = engine.fromXmlSync(xml).rootElement;
    if (defs is! BpmnDefinitions) {
      throw StateError(
        'Expected bpmn:Definitions root, got ${defs.moddleType}',
      );
    }
    return lint(defs);
  }
}

final class _CollectingReporter implements BpmnLintReporter {
  _CollectingReporter({
    required this.rule,
    required this.severity,
    required this.elementsById,
    required this.issues,
  });

  final BpmnLintRule rule;
  final BpmnLintSeverity severity;
  final Map<String, ModdleElement> elementsById;
  final List<BpmnLintIssue> issues;

  @override
  void report(
    String? elementId,
    String message, {
    String? property,
    String? elementType,
    String? suggestedResolution,
  }) {
    issues.add(
      BpmnLintIssue(
        ruleId: rule.id,
        severity: severity,
        category: rule.category,
        message: message,
        elementId: elementId,
        elementType:
            elementType ??
            (elementId != null ? elementsById[elementId]?.moddleType : null),
        property: property,
        suggestedResolution: suggestedResolution,
        documentationUrl: rule.documentationUrl,
      ),
    );
  }
}
