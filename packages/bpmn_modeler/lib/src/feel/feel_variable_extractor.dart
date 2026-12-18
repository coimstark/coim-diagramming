import 'package:bpmn_moddle/bpmn_moddle.dart';

/// Process variable metadata surfaced to FEEL autocomplete and diagnostics,
/// ported from upstream `@bpmn-io/extract-process-variables`.
final class FeelVariableInfo {
  const FeelVariableInfo({
    required this.name,
    this.type = 'Any',
    this.detail,
    this.originElementId,
    this.children = const <FeelVariableInfo>[],
  });

  final String name;
  final String type;
  final String? detail;
  final String? originElementId;
  final List<FeelVariableInfo> children;
}

/// Extracts declared process variables from Zeebe (`zeebe:*`) and Camunda 7
/// (`camunda:*`) BPMN 2.0 extension elements for context-aware FEEL editing.
final class FeelProcessVariableExtractor {
  const FeelProcessVariableExtractor._();

  static List<FeelVariableInfo> extract(
    BpmnDefinitions? definitions, {
    ModdleElement? scopeElement,
  }) {
    if (definitions == null) return const <FeelVariableInfo>[];

    final byName = <String, FeelVariableInfo>{};
    void record(
      String? rawName, {
      String type = 'Any',
      String? detail,
      String? originId,
    }) {
      final clean = (rawName ?? '').trim();
      if (clean.isEmpty) return;
      byName.putIfAbsent(
        clean,
        () => FeelVariableInfo(
          name: clean,
          type: type,
          detail: detail,
          originElementId: originId,
        ),
      );
    }

    final visited = <ModdleElement>{};
    void walk(ModdleElement el) {
      if (!visited.add(el)) return;
      final elId = el.get('id') as String?;

      if (el.instanceOf('zeebe:Output')) {
        record(
          el.get('target') as String?,
          detail: 'zeebe:output (${el.get('source') ?? ''})',
          originId: elId,
        );
      } else if (el.instanceOf('zeebe:Input')) {
        // Local inputs are in scope if attached directly to scopeElement or nested in it.
        if (scopeElement == null || identical(el, scopeElement)) {
          record(
            el.get('target') as String?,
            detail: 'zeebe:input',
            originId: elId,
          );
        }
      } else if (el.instanceOf('zeebe:LoopCharacteristics')) {
        record(
          el.get('inputElement') as String?,
          detail: 'Multi-instance element',
          originId: elId,
        );
        record(
          el.get('outputCollection') as String?,
          type: 'List',
          detail: 'Multi-instance output collection',
          originId: elId,
        );
      } else if (el.instanceOf('zeebe:CalledDecision') ||
          el.instanceOf('zeebe:Script')) {
        record(
          el.get('resultVariable') as String?,
          detail: '${el.moddleType} result',
          originId: elId,
        );
      } else if (el.instanceOf('zeebe:AdHoc')) {
        record(
          el.get('outputCollection') as String?,
          type: 'List',
          detail: 'zeebe:adHoc output collection',
          originId: elId,
        );
      } else if (el.instanceOf('camunda:OutputParameter')) {
        record(
          el.get('name') as String?,
          detail: 'camunda:outputParameter',
          originId: elId,
        );
      } else if (el.instanceOf('camunda:Out')) {
        record(
          el.get('target') as String?,
          detail: 'camunda:out',
          originId: elId,
        );
      } else if (el.instanceOf('camunda:FormField')) {
        record(
          el.get('id') as String?,
          type: el.get('type') as String? ?? 'String',
          detail: 'camunda:formField',
          originId: elId,
        );
      }

      // Direct extension attributes on activities / events (e.g. camunda:resultVariable).
      final camundaResult = el.get('camunda:resultVariable') as String?;
      if (camundaResult != null) {
        record(camundaResult, detail: 'camunda:resultVariable', originId: elId);
      }
      final errCodeVar = el.get('camunda:errorCodeVariable') as String?;
      if (errCodeVar != null) {
        record(errCodeVar, type: 'String', detail: 'camunda:errorCodeVariable', originId: elId);
      }
      final errMsgVar = el.get('camunda:errorMessageVariable') as String?;
      if (errMsgVar != null) {
        record(errMsgVar, type: 'String', detail: 'camunda:errorMessageVariable', originId: elId);
      }
      final escVar = el.get('camunda:escalationCodeVariable') as String?;
      if (escVar != null) {
        record(escVar, type: 'String', detail: 'camunda:escalationCodeVariable', originId: elId);
      }

      // If inspecting scopeElement directly, extract its local zeebe:input targets too.
      if (scopeElement != null && identical(el, scopeElement)) {
        final ext = el.get('extensionElements');
        if (ext is ModdleElement) {
          final vals = ext.get('values');
          if (vals is List) {
            for (final v in vals.whereType<ModdleElement>()) {
              if (v.instanceOf('zeebe:IoMapping')) {
                final inputs = v.get('inputParameters');
                if (inputs is List) {
                  for (final inp in inputs.whereType<ModdleElement>()) {
                    record(
                      inp.get('target') as String?,
                      detail: 'zeebe:input (local)',
                      originId: elId,
                    );
                  }
                }
              }
            }
          }
        }
      }

      for (final prop in el.moddleDescriptor.properties) {
        if (prop.isVirtual || prop.isReference || !el.hasProperty(prop.name)) {
          continue;
        }
        final val = el.get(prop.name);
        if (val is ModdleElement) {
          walk(val);
        } else if (val is List<Object?>) {
          for (final item in val) {
            if (item is ModdleElement) walk(item);
          }
        }
      }

      final rawExt = el.get('extensionElements');
      if (rawExt is ModdleElement) {
        walk(rawExt);
      }
    }

    walk(definitions);
    return byName.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }
}
