import 'dart:convert';
import 'dart:io';

import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';

Object? _normalizeValue(Object? val, bool isRef) {
  if (val == null) return null;
  if (val is List<Object?>) {
    return val.map((e) => _normalizeValue(e, isRef)).toList();
  }
  if (isRef && val is ModdleElement) {
    final idProp = val.moddleDescriptor.idProperty;
    return idProp != null ? val.get(idProp.name) : null;
  }
  if (val is ModdleElement) {
    return _normalizeElement(val);
  }
  if (val is double) {
    if (val.isFinite && val == val.truncateToDouble()) {
      return val.toInt();
    }
    return val;
  }
  return val;
}

Map<String, Object?> _normalizeElement(ModdleElement el) {
  final desc = el.moddleDescriptor;
  if (desc.isGeneric && el is ModdleAnyElement) {
    final attrs = <String, Object?>{};
    final keys = el.extensionAttrs.keys.toList()..sort();
    for (final k in keys) {
      final v = el.extensionAttrs[k];
      if (v != null) attrs[k] = v;
    }
    final out = <String, Object?>{r'$type': el.moddleType, 'attrs': attrs};
    if (el.bodyText != null) {
      out['body'] = el.bodyText;
    }
    if (el.genericChildren.isNotEmpty) {
      out['children'] = el.genericChildren
          .map((c) => _normalizeElement(c))
          .toList();
    }
    return out;
  }

  final attrs = <String, Object?>{};
  final attrKeys = el.extensionAttrs.keys.toList()..sort();
  for (final k in attrKeys) {
    final v = el.extensionAttrs[k];
    if (v != null) attrs[k] = v;
  }

  final props = <String, Object?>{};
  for (final p in desc.properties) {
    if (p.isVirtual) continue;
    if (!el.hasProperty(p.name)) continue;
    final raw = el.get(p.name);
    if (raw == null) continue;
    if (p.isMany && raw is List<Object?> && raw.isEmpty) continue;
    props[p.name] = _normalizeValue(raw, p.isReference);
  }

  final sortedProps = <String, Object?>{};
  for (final k in props.keys.toList()..sort()) {
    sortedProps[k] = props[k];
  }

  return <String, Object?>{
    r'$type': el.moddleType,
    'attrs': attrs,
    'props': sortedProps,
  };
}

Map<String, Object?> _runFile(
  String path,
  String mode, {
  String rootType = 'bpmn:Definitions',
}) {
  final xml = File(path).readAsStringSync();
  final moddle = switch (mode) {
    'camunda' => BpmnModdle.withCamunda(),
    'zeebe' => BpmnModdle.withZeebe(),
    'all' => BpmnModdle(
      additionalPackages: <ModdlePackageDescriptor>[
        camundaPackageDescriptor,
        zeebePackageDescriptor,
      ],
    ),
    _ => BpmnModdle(),
  };

  try {
    final parsed1 = moddle.fromXmlSync(xml, rootType: rootType);
    final serialized = moddle.toXmlSync(parsed1.rootElement, format: true);
    final parsed2 = moddle.fromXmlSync(serialized.xml, rootType: rootType);
    return <String, Object?>{
      'ok': true,
      'initial': _normalizeElement(parsed1.rootElement),
      'roundTrip': _normalizeElement(parsed2.rootElement),
      'initialWarningCount': parsed1.warnings.length,
      'roundTripWarningCount': parsed2.warnings.length,
    };
  } catch (err) {
    final warningsCount = err is BpmnXmlParseException
        ? err.warnings.length
        : 0;
    return <String, Object?>{
      'ok': false,
      'error': err.toString(),
      'warningCount': warningsCount,
    };
  }
}

void main() {
  final rawInput = stdin.readLineSync();
  final input = rawInput != null
      ? jsonDecode(rawInput) as Map<String, dynamic>
      : jsonDecode(File.fromUri(Uri.parse('stdin')).readAsStringSync())
            as Map<String, dynamic>;
  final items = (input['items'] as List<dynamic>).cast<Map<String, dynamic>>();
  final results = <String, Object?>{};
  for (final item in items) {
    results[item['id'] as String] = _runFile(
      item['path'] as String,
      item['mode'] as String,
      rootType: item['rootType'] as String? ?? 'bpmn:Definitions',
    );
  }
  stdout.writeln(jsonEncode(<String, Object?>{'results': results}));
}
