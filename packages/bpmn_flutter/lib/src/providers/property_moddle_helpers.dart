import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:bpmn_modeler/bpmn_modeler.dart';
import 'package:diagram_core/diagram_core.dart';

import '../controller/bpmn_extension_contracts.dart';
import '../controller/bpmn_modeler_controller.dart';
import '../widgets/bpmn_feel_editor.dart';

/// Transactional Moddle mutation & field builder helpers shared by BPMN,
/// Camunda 7, and Zeebe properties providers.
final class PropertyModdleHelper {
  PropertyModdleHelper({
    required this.controller,
    required this.element,
    required this.bo,
  });

  final BpmnModelerController controller;
  final DiagramElement element;
  final ModdleElement bo;

  BpmnFactory get factory => controller.modeler.bpmnFactory;
  BpmnModeling get modeling => controller.modeling;
  bool get readOnly => controller.readOnly;

  T tx<T>(T Function() fn) =>
      controller.modeler.commandStack.runTransaction(fn);

  ModdleElement? findExt(String type, {ModdleElement? onBo}) {
    final target = onBo ?? bo;
    final ext = target.get('extensionElements') as ModdleElement?;
    final values = ext?.get('values') as List<Object?>? ?? const [];
    for (final v in values) {
      if (v is ModdleElement && v.instanceOf(type)) return v;
    }
    return null;
  }

  List<ModdleElement> findExts(String type, {ModdleElement? onBo}) {
    final target = onBo ?? bo;
    final ext = target.get('extensionElements') as ModdleElement?;
    final values = ext?.get('values') as List<Object?>? ?? const [];
    return values
        .whereType<ModdleElement>()
        .where((v) => v.instanceOf(type))
        .toList();
  }

  ModdleElement ensureExtElements({ModdleElement? onBo}) {
    final target = onBo ?? bo;
    final existing = target.get('extensionElements') as ModdleElement?;
    if (existing != null) return existing;
    final created = factory.create<ModdleElement>('bpmn:ExtensionElements')
      ..moddleParent = target;
    modeling.updateModdleProperties(
      element,
      target,
      <String, Object?>{'extensionElements': created},
    );
    return created;
  }

  ModdleElement ensureExt(String type, {ModdleElement? onBo}) {
    final existing = findExt(type, onBo: onBo);
    if (existing != null) return existing;
    final created = factory.create<ModdleElement>(type);
    addExt(created, onBo: onBo);
    return created;
  }

  void addExt(ModdleElement item, {ModdleElement? onBo}) {
    tx(() {
      final ext = ensureExtElements(onBo: onBo);
      item.moddleParent = ext;
      final next = <Object?>[
        ...(ext.get('values') as List<Object?>? ?? const []),
        item,
      ];
      modeling.updateModdleProperties(
        element,
        ext,
        <String, Object?>{'values': next},
      );
    });
  }

  void removeExt(ModdleElement item, {ModdleElement? onBo}) {
    final target = onBo ?? bo;
    final ext = target.get('extensionElements') as ModdleElement?;
    if (ext == null) return;
    final next = List<Object?>.of(
      ext.get('values') as List<Object?>? ?? const [],
    )..remove(item);
    modeling.updateModdleProperties(
      element,
      ext,
      <String, Object?>{'values': next},
    );
  }

  void removeExtsOfType(String type, {ModdleElement? onBo}) {
    final target = onBo ?? bo;
    final ext = target.get('extensionElements') as ModdleElement?;
    if (ext == null) return;
    final existing = ext.get('values') as List<Object?>? ?? const [];
    final next = existing
        .where((v) => v is! ModdleElement || !v.instanceOf(type))
        .toList();
    if (next.length != existing.length) {
      modeling.updateModdleProperties(
        element,
        ext,
        <String, Object?>{'values': next},
      );
    }
  }

  void upsertExtAttr(
    String type,
    String attr,
    Object? rawVal, {
    ModdleElement? onBo,
  }) {
    tx(() {
      final cleaned = rawVal is String
          ? (rawVal.trim().isEmpty ? null : rawVal.trim())
          : rawVal;
      if (cleaned == null) {
        final existing = findExt(type, onBo: onBo);
        if (existing != null) {
          modeling.updateModdleProperties(
            element,
            existing,
            <String, Object?>{attr: null},
          );
        }
        return;
      }
      final target = ensureExt(type, onBo: onBo);
      modeling.updateModdleProperties(
        element,
        target,
        <String, Object?>{attr: cleaned},
      );
    });
  }

  ModdleElement ensureChild(
    ModdleElement parent,
    String prop,
    String type,
  ) {
    final existing = parent.get(prop) as ModdleElement?;
    if (existing != null) return existing;
    final created = factory.create<ModdleElement>(type)..moddleParent = parent;
    modeling.updateModdleProperties(
      element,
      parent,
      <String, Object?>{prop: created},
    );
    return created;
  }

  void addToList(
    ModdleElement container,
    String prop,
    ModdleElement item,
  ) {
    tx(() {
      item.moddleParent = container;
      final next = <Object?>[
        ...(container.get(prop) as List<Object?>? ?? const []),
        item,
      ];
      modeling.updateModdleProperties(
        element,
        container,
        <String, Object?>{prop: next},
      );
    });
  }

  void removeFromList(
    ModdleElement container,
    String prop,
    ModdleElement item,
  ) {
    tx(() {
      final next = List<Object?>.of(
        container.get(prop) as List<Object?>? ?? const [],
      )..remove(item);
      modeling.updateModdleProperties(
        element,
        container,
        <String, Object?>{prop: next},
      );
    });
  }

  /// Creates a text or FEEL field bound directly to [prop] on [targetBo] (or [bo]).
  BpmnPropertyField textAttr(
    String prop,
    String label, {
    ModdleElement? targetBo,
    String? helperText,
    bool multiline = false,
    bool feel = false,
    BpmnFeelMode feelMode = BpmnFeelMode.optional,
    String? idPrefix,
  }) {
    final owner = targetBo ?? bo;
    final value = owner.get(prop) as String? ?? '';
    return BpmnPropertyField(
      id: idPrefix == null ? prop : '$idPrefix.$prop',
      label: label,
      kind: feel
          ? BpmnPropertyFieldKind.feel
          : (multiline
              ? BpmnPropertyFieldKind.multiline
              : BpmnPropertyFieldKind.text),
      feelMode: feelMode,
      helperText: helperText,
      value: value,
      readOnly: readOnly,
      onChanged: (next) {
        final v = (next as String? ?? '').trim();
        modeling.updateModdleProperties(
          element,
          owner,
          <String, Object?>{prop: v.isEmpty ? null : v},
        );
      },
    );
  }

  BpmnPropertyField boolAttr(
    String prop,
    String label, {
    ModdleElement? targetBo,
    bool defaultValue = false,
    String? helperText,
    String? idPrefix,
  }) {
    final owner = targetBo ?? bo;
    final raw = owner.get(prop);
    final current = raw is bool ? raw : defaultValue;
    return BpmnPropertyField(
      id: idPrefix == null ? prop : '$idPrefix.$prop',
      label: label,
      kind: BpmnPropertyFieldKind.checkbox,
      helperText: helperText,
      value: current,
      readOnly: readOnly,
      onChanged: (next) => modeling.updateModdleProperties(
        element,
        owner,
        <String, Object?>{prop: next == true},
      ),
    );
  }

  static Map<String, String> readHeaderMap(ModdleElement? headersEl) {
    final map = <String, String>{};
    final rawHeaders = headersEl?.get('values') as List<Object?>? ?? const [];
    for (final h in rawHeaders) {
      if (h is ModdleElement) {
        final k = h.get('key') as String?;
        if (k != null && k.isNotEmpty) {
          map[k] = h.get('value') as String? ?? '';
        }
      }
    }
    return map;
  }

  void writeZeebeHeaders(
    ModdleElement owner,
    String prop,
    Map<String, String> nextMap, {
    bool isExtensionList = false,
  }) {
    tx(() {
      final ModdleElement headersTarget = isExtensionList
          ? ensureExt('zeebe:TaskHeaders', onBo: owner)
          : ensureChild(owner, prop, 'zeebe:TaskHeaders');
      final items = <ModdleElement>[
        for (final e in nextMap.entries)
          factory.create<ModdleElement>(
            'zeebe:Header',
            <String, Object?>{'key': e.key, 'value': e.value},
          )..moddleParent = headersTarget,
      ];
      modeling.updateModdleProperties(
        element,
        headersTarget,
        <String, Object?>{'values': items},
      );
    });
  }

  static bool hasPrefixExtension(ModdleElement bo, String prefix) {
    if (bo.extensionAttrs.keys.any((k) => k.startsWith(prefix))) {
      return true;
    }
    if (bo.moddleDescriptor.properties
        .any((p) => p.name.startsWith(prefix) && bo.hasProperty(p.name))) {
      return true;
    }
    final ext = bo.get('extensionElements') as ModdleElement?;
    final values = ext?.get('values') as List<Object?>? ?? const [];
    return values
        .whereType<ModdleElement>()
        .any((v) => v.moddleType.startsWith(prefix));
  }
}
