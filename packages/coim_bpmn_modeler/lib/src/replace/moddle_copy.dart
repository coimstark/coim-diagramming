import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import '../modeling/bpmn_factory.dart';

const Set<String> _disallowedProperties = <String>{
  'artifacts',
  'dataInputAssociations',
  'dataOutputAssociations',
  'default',
  'flowElements',
  'lanes',
  'incoming',
  'outgoing',
  'categoryValue',
};

const Set<String> _allowedReferences = <String>{
  'errorRef',
  'escalationRef',
  'messageRef',
  'signalRef',
  'dataObjectRef',
};

/// Returns property names from [descriptor], optionally excluding properties
/// that define a non-null `defaultValue`.
List<String> getModdlePropertyNames(
  EffectiveTypeDescriptor descriptor, {
  bool keepDefaultProperties = false,
}) {
  return descriptor.properties
      .where((p) => !(keepDefaultProperties && p.defaultValue != null))
      .map((p) => p.name)
      .toList();
}

/// Deep-copies BPMN semantic properties from a source [ModdleElement] to a
/// target [ModdleElement], respecting ID uniqueness, reference containment,
/// and extension points (matching `bpmn-js/lib/features/copy-paste/ModdleCopy.js`).
class ModdleCopy {
  ModdleCopy({
    required this.eventBus,
    required this.bpmnFactory,
    required this.moddle,
  }) {
    eventBus.on('moddleCopy.canCopyProperties', (event) {
      final propertyNames = event['propertyNames'] as List<String>?;
      if (propertyNames == null || propertyNames.isEmpty) return null;
      final sorted = List<String>.of(propertyNames)
        ..sort((a, b) {
          if (a == b) return 0;
          if (a == 'extensionElements') return 1;
          if (b == 'extensionElements') return -1;
          return 0;
        });
      return sorted;
    });

    eventBus.on('moddleCopy.canCopyProperty', (event) {
      final parent = event['parent'];
      final property = event['property'];
      final propertyName = event['propertyName'] as String?;

      if (propertyName != null && _allowedReferences.contains(propertyName)) {
        return property;
      }
      if (propertyName != null &&
          _disallowedProperties.contains(propertyName)) {
        return false;
      }
      if (propertyName != null &&
          parent is ModdleElement &&
          !parent.moddleDescriptor.propertiesByName.containsKey(propertyName)) {
        return false;
      }
      return null;
    });

    eventBus.on('moddleCopy.canSetCopiedProperty', (event) {
      final property = event['property'];
      if (property is ModdleElement &&
          property.instanceOf('bpmn:ExtensionElements')) {
        final values = property.get('values');
        if (values is! List || values.isEmpty) {
          return false;
        }
      }
      return null;
    });
  }

  final EventBus eventBus;
  final BpmnFactory bpmnFactory;
  final BpmnModdle moddle;

  /// Copies [propertyNames] (or all properties of [sourceElement]) onto
  /// [targetElement].
  ModdleElement copyElement(
    ModdleElement sourceElement,
    ModdleElement targetElement, {
    List<String>? propertyNames,
    bool clone = false,
  }) {
    var names =
        propertyNames ?? getModdlePropertyNames(sourceElement.moddleDescriptor);

    final canCopy = eventBus.fire(
      'moddleCopy.canCopyProperties',
      <String, Object?>{
        'propertyNames': names,
        'sourceElement': sourceElement,
        'targetElement': targetElement,
        'clone': clone,
      },
    );

    if (canCopy == false) {
      return targetElement;
    }
    if (canCopy is List<String>) {
      names = canCopy;
    }

    for (final propertyName in names) {
      final sourceProperty = sourceElement.hasProperty(propertyName)
          ? sourceElement.get(propertyName)
          : null;

      final copied = copyProperty(
        sourceProperty,
        targetElement,
        propertyName,
        clone: clone,
      );
      if (copied == null) continue;

      final canSet = eventBus.fire(
        'moddleCopy.canSetCopiedProperty',
        <String, Object?>{
          'parent': targetElement,
          'property': copied,
          'propertyName': propertyName,
        },
      );
      if (canSet == false) continue;

      targetElement.set(propertyName, copied);
    }

    // Copy unknown/vendor extension attributes (`$attrs` in upstream JS).
    for (final entry in sourceElement.extensionAttrs.entries) {
      final key = entry.key;
      if (key == 'xmlns' || key.startsWith('xmlns:')) continue;
      if (key == 'id') continue;
      targetElement.set(key, entry.value);
    }

    return targetElement;
  }

  ModdleAnyElement _cloneAnyElement(
    ModdleAnyElement source,
    ModdleElement parent,
  ) {
    final copied = moddle.createAny(source.moddleType, source.namespaceUri);
    copied.moddleParent = parent;
    copied.bodyText = source.bodyText;
    for (final entry in source.extensionAttrs.entries) {
      final key = entry.key;
      if (key == 'xmlns' || key.startsWith('xmlns:')) continue;
      copied.extensionAttrs[key] = entry.value;
    }
    for (final child in source.genericChildren) {
      copied.genericChildren.add(_cloneAnyElement(child, copied));
    }
    return copied;
  }

  /// Copies a single property value into [parent].[propertyName].
  Object? copyProperty(
    Object? property,
    ModdleElement parent,
    String propertyName, {
    bool clone = false,
  }) {
    final intercepted = eventBus.fire(
      'moddleCopy.canCopyProperty',
      <String, Object?>{
        'parent': parent,
        'property': property,
        'propertyName': propertyName,
        'clone': clone,
      },
    );

    if (intercepted == false) {
      return null;
    }
    if (intercepted != null) {
      if (intercepted is ModdleElement && intercepted.moddleParent == null) {
        intercepted.moddleParent = parent;
      }
      return intercepted;
    }

    final propDescriptor =
        parent.moddleDescriptor.propertiesByName[propertyName];
    if (propDescriptor == null) return null;

    if (propDescriptor.isReference) {
      return null;
    }

    if (propDescriptor.isId) {
      if (property is String) {
        return _copyId(property, parent, clone: clone);
      }
      return null;
    }

    if (property is List) {
      final listResult = <Object?>[];
      for (final item in property) {
        final copiedItem = copyProperty(
          item,
          parent,
          propertyName,
          clone: clone,
        );
        if (copiedItem != null) {
          listResult.add(copiedItem);
        }
      }
      return listResult;
    }

    if (property is ModdleAnyElement) {
      return _cloneAnyElement(property, parent);
    }

    if (property is ModdleElement) {
      if (property.moddleDescriptor.isGeneric) {
        return null;
      }
      final copied = bpmnFactory.create<ModdleElement>(property.moddleType);
      copied.moddleParent = parent;
      return copyElement(property, copied, clone: clone);
    }

    return property;
  }

  String? _copyId(String id, ModdleElement element, {bool clone = false}) {
    if (clone) return id;
    if (moddle.ids.assigned(id)) {
      return null;
    }
    moddle.ids.claim(id, element);
    return id;
  }
}
