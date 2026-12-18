import 'package:bpmn_moddle/bpmn_moddle.dart';

/// Recorded single-attribute difference in a [BpmnElementChanges] entry.
final class BpmnAttrChange {
  const BpmnAttrChange({
    required this.oldValue,
    required this.newValue,
  });

  final Object? oldValue;
  final Object? newValue;

  @override
  String toString() => 'BpmnAttrChange(old: $oldValue, new: $newValue)';
}

/// Property-level change summary for a single tracked BPMN element.
final class BpmnElementChanges {
  BpmnElementChanges({
    required this.element,
    Map<String, BpmnAttrChange>? attrs,
  }) : attrs = attrs ?? <String, BpmnAttrChange>{};

  final ModdleElement element;
  final Map<String, BpmnAttrChange> attrs;
}

/// Semantic + layout diff between two BPMN models (matching
/// `bpmn-js-differ@4.0.0`).
final class BpmnDiffResult {
  const BpmnDiffResult({
    required this.added,
    required this.removed,
    required this.changed,
    required this.layoutChanged,
  });

  final Map<String, ModdleElement> added;
  final Map<String, ModdleElement> removed;
  final Map<String, BpmnElementChanges> changed;
  final Map<String, ModdleElement> layoutChanged;

  bool get isEmpty =>
      added.isEmpty &&
      removed.isEmpty &&
      changed.isEmpty &&
      layoutChanged.isEmpty;

  Set<String> get allChangedIds => <String>{
        ...added.keys,
        ...removed.keys,
        ...changed.keys,
        ...layoutChanged.keys,
      };
}

/// Computes structural semantic and BPMN DI differences between two
/// [BpmnDefinitions] trees (matching `bpmn-js-differ@4.0.0`).
class BpmnDiffer {
  const BpmnDiffer();

  /// Computes diff between [before] and [after] definitions.
  ///
  /// Supply a custom [handler] subclassing [BpmnDiffChangeHandler] to customize
  /// tracked element types (such as `bpmn:DataObject` or vendor extension
  /// elements) and ID generation.
  BpmnDiffResult diff(
    BpmnDefinitions before,
    BpmnDefinitions after, {
    BpmnDiffChangeHandler? handler,
  }) {
    final collector = handler ?? BpmnDiffChangeHandler();
    collector.reset();

    _diffElements(before, after, collector);

    return collector.toResult();
  }

  /// Parses [beforeXml] and [afterXml] and returns their [BpmnDiffResult].
  BpmnDiffResult diffXml(
    String beforeXml,
    String afterXml, {
    BpmnModdle? moddle,
    BpmnDiffChangeHandler? handler,
  }) {
    final engine = moddle ?? BpmnModdle();
    final beforeDefs = engine.fromXmlSync(beforeXml).rootElement;
    final afterDefs = engine.fromXmlSync(afterXml).rootElement;
    if (beforeDefs is! BpmnDefinitions || afterDefs is! BpmnDefinitions) {
      throw StateError('Both XML documents must have bpmn:Definitions roots.');
    }
    return diff(beforeDefs, afterDefs, handler: handler);
  }

  static List<({String name, bool isVirtual, bool isMany, bool isReference})>
      _diffProperties(ModdleElement el) {
    final desc = el.moddleDescriptor;
    if (desc.isGeneric && el is ModdleAnyElement) {
      return <({String name, bool isVirtual, bool isMany, bool isReference})>[
        for (final String k in el.extensionAttrs.keys)
          (
            name: k,
            isVirtual: false,
            isMany: el.extensionAttrs[k] is List,
            isReference: false,
          ),
        if (el.bodyText != null && el.bodyText!.isNotEmpty)
          (
            name: r'$body',
            isVirtual: false,
            isMany: false,
            isReference: false,
          ),
        if (el.genericChildren.isNotEmpty)
          (
            name: r'$children',
            isVirtual: false,
            isMany: true,
            isReference: false,
          ),
      ];
    }
    return desc.properties
        .map(
          (p) => (
            name: p.name,
            isVirtual: p.isVirtual,
            isMany: p.isMany,
            isReference: p.isReference,
          ),
        )
        .toList();
  }

  static Object? _unref(ModdleElement el, String propName) {
    if (el is ModdleAnyElement) {
      if (propName == r'$body') return el.bodyText;
      if (propName == r'$children') return el.genericChildren;
      return el.extensionAttrs[propName];
    }
    final val = el.get(propName);
    if (el.moddleDescriptor.isGeneric) return val;
    final prop = el.moddleDescriptor.propertiesByName[propName];
    if (prop != null && !prop.isMany && prop.isReference) {
      if (val is ModdleElement) {
        final idName = val.moddleDescriptor.idProperty?.name ?? 'id';
        final targetId = val.get(idName);
        return targetId != null ? '#ref:$targetId' : null;
      }
      return null;
    }
    return val;
  }

  static String? _elementKey(Object? item) {
    if (item is ModdleElement) {
      final idName = item.moddleDescriptor.idProperty?.name ?? 'id';
      final id = item.get(idName);
      if (id is String && id.isNotEmpty) return id;
    }
    return null;
  }

  static bool _shallowEquals(Object? a, Object? b) {
    if (identical(a, b)) return true;
    if (a == b) return true;
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_shallowEquals(a[i], b[i])) return false;
      }
      return true;
    }
    if (a is ModdleElement && b is ModdleElement) {
      return _isElementEqual(a, b);
    }
    return false;
  }

  static bool _isElementEqual(ModdleElement a, ModdleElement b) {
    if (a.moddleType != b.moddleType) return false;
    final propsA = _diffProperties(a);
    final propsB = _diffProperties(b);
    final names = <String>{
      for (final p in propsA)
        if (!p.isVirtual && !(p.isMany && p.isReference)) p.name,
      for (final p in propsB)
        if (!p.isVirtual && !(p.isMany && p.isReference)) p.name,
    };
    for (final name in names) {
      final va = _unref(a, name);
      final vb = _unref(b, name);
      if (!_shallowEquals(va, vb)) return false;
    }
    return true;
  }

  static void _diffElements(
    ModdleElement a,
    ModdleElement b,
    BpmnDiffChangeHandler collector,
  ) {
    if (a.moddleType != b.moddleType) {
      collector.onChanged(b, r'$type', b.moddleType, a.moddleType);
    }

    final seen = <String>{};
    for (final p in _diffProperties(a)) {
      if (p.isVirtual || (p.isMany && p.isReference)) continue;
      seen.add(p.name);
      final va = _unref(a, p.name);
      final vb = _unref(b, p.name);
      _diffPropertyValue(b, p.name, va, vb, collector);
    }

    for (final p in _diffProperties(b)) {
      if (p.isVirtual || (p.isMany && p.isReference)) continue;
      if (!seen.add(p.name)) continue;
      final va = a.hasProperty(p.name) ? _unref(a, p.name) : null;
      final vb = _unref(b, p.name);
      _diffPropertyValue(b, p.name, va, vb, collector);
    }
  }

  static void _diffPropertyValue(
    ModdleElement ownerB,
    String propName,
    Object? va,
    Object? vb,
    BpmnDiffChangeHandler collector,
  ) {
    // Moddle collection properties may appear null/absent on one side and empty/populated on the other.
    if (va is List || vb is List) {
      final listA = (va as List?) ?? const <Object?>[];
      final listB = (vb as List?) ?? const <Object?>[];
      if (listA.isEmpty && listB.isEmpty) return;
      _diffLists(ownerB, propName, listA, listB, collector);
      return;
    }

    if (va is ModdleElement && vb is ModdleElement) {
      if (!_isElementEqual(va, vb)) {
        collector.onChangedContainer(ownerB, propName);
        _diffElements(va, vb, collector);
      }
      return;
    }

    if (va != vb) {
      collector.onChanged(ownerB, propName, vb, va);
    }
  }

  static void _diffLists(
    ModdleElement ownerB,
    String propName,
    List<Object?> listA,
    List<Object?> listB,
    BpmnDiffChangeHandler collector,
  ) {
    // Check whether items carry IDs for object-identity matching.
    final hasIds = listA.any((e) => _elementKey(e) != null) ||
        listB.any((e) => _elementKey(e) != null);

    if (!hasIds) {
      final maxLen = listA.length > listB.length ? listA.length : listB.length;
      for (var i = 0; i < maxLen; i++) {
        if (i >= listA.length) {
          collector.onAdded(ownerB, propName, listB[i], i);
        } else if (i >= listB.length) {
          collector.onRemoved(ownerB, propName, listA[i], i);
        } else {
          final itemA = listA[i];
          final itemB = listB[i];
          if (itemA is ModdleElement && itemB is ModdleElement) {
            if (!_isElementEqual(itemA, itemB)) {
              collector.onRemoved(ownerB, propName, itemA, i);
              collector.onAdded(ownerB, propName, itemB, i);
            }
          } else if (itemA != itemB) {
            collector.onChanged(ownerB, '$propName[$i]', itemB, itemA);
          }
        }
      }
      return;
    }

    final aById = <String, ({int index, Object? value})>{};
    final aUnkeyed = <({int index, Object? value})>[];
    for (var i = 0; i < listA.length; i++) {
      final key = _elementKey(listA[i]);
      if (key != null) {
        aById[key] = (index: i, value: listA[i]);
      } else {
        aUnkeyed.add((index: i, value: listA[i]));
      }
    }

    final matchedAIds = <String>{};
    final matchedUnkeyedA = <int>{};
    for (var i = 0; i < listB.length; i++) {
      final itemB = listB[i];
      final key = _elementKey(itemB);
      if (key != null) {
        final matchA = aById[key];
        if (matchA == null) {
          collector.onAdded(ownerB, propName, itemB, i);
        } else {
          matchedAIds.add(key);
          final itemA = matchA.value;
          if (itemA is ModdleElement && itemB is ModdleElement) {
            if (!_isElementEqual(itemA, itemB)) {
              _diffElements(itemA, itemB, collector);
            }
          } else if (itemA != itemB) {
            collector.onChanged(ownerB, '$propName[$i]', itemB, itemA);
          }
        }
      } else {
        var foundEqual = false;
        for (final entry in aUnkeyed) {
          if (matchedUnkeyedA.contains(entry.index)) continue;
          if (_shallowEquals(entry.value, itemB)) {
            matchedUnkeyedA.add(entry.index);
            foundEqual = true;
            break;
          }
        }
        if (!foundEqual) {
          collector.onAdded(ownerB, propName, itemB, i);
        }
      }
    }

    for (var i = 0; i < listA.length; i++) {
      final itemA = listA[i];
      final key = _elementKey(itemA);
      if (key != null && !matchedAIds.contains(key)) {
        collector.onRemoved(ownerB, propName, itemA, i);
      } else if (key == null && !matchedUnkeyedA.contains(i)) {
        collector.onRemoved(ownerB, propName, itemA, i);
      }
    }
  }
}

/// Extensible diff change collector (matching `bpmn-js-differ/lib/change-handler.js`).
///
/// Subclass and override [isTracked] or [computeChangeId] to track custom
/// elements (e.g., `bpmn:DataObject` or vendor extension elements).
class BpmnDiffChangeHandler {
  final Map<String, ModdleElement> added = <String, ModdleElement>{};
  final Map<String, ModdleElement> removed = <String, ModdleElement>{};
  final Map<String, BpmnElementChanges> changed = <String, BpmnElementChanges>{};
  final Map<String, ModdleElement> layoutChanged = <String, ModdleElement>{};

  void reset() {
    added.clear();
    removed.clear();
    changed.clear();
    layoutChanged.clear();
  }

  BpmnDiffResult toResult() => BpmnDiffResult(
        added: Map<String, ModdleElement>.unmodifiable(added),
        removed: Map<String, ModdleElement>.unmodifiable(removed),
        changed: Map<String, BpmnElementChanges>.unmodifiable(changed),
        layoutChanged: Map<String, ModdleElement>.unmodifiable(layoutChanged),
      );

  static bool _isDi(ModdleElement? el) =>
      el != null &&
      (el.instanceOf('bpmndi:BPMNShape') || el.instanceOf('bpmndi:BPMNEdge'));

  static ({ModdleElement element, String property})? _getTrackedProcessVisual(
    ModdleElement processElement,
  ) {
    final definitions = processElement.moddleParent;
    if (definitions == null) {
      return (element: processElement, property: '');
    }
    final roots = definitions.get('rootElements') as List<Object?>? ?? const [];
    ModdleElement? collaboration;
    for (final r in roots) {
      if (r is ModdleElement && r.instanceOf('bpmn:Collaboration')) {
        collaboration = r;
        break;
      }
    }
    if (collaboration == null) {
      return (element: processElement, property: '');
    }
    final participants =
        collaboration.get('participants') as List<Object?>? ?? const [];
    for (final p in participants) {
      if (p is ModdleElement &&
          identical(p.get('processRef'), processElement)) {
        return (element: p, property: 'processRef.');
      }
    }
    return null;
  }

  /// Determines whether [el] should be tracked as a primary diff subject and
  /// returns its attribution target + property prefix.
  ({ModdleElement element, String property})? isTracked(Object? el) {
    if (el is! ModdleElement) return null;
    if (el.instanceOf('bpmn:DataObject')) return null;
    if (el.instanceOf('bpmn:Process')) {
      return _getTrackedProcessVisual(el);
    }
    const trackedTypes = <String>[
      'bpmn:Participant',
      'bpmn:Collaboration',
      'bpmn:FlowElement',
      'bpmn:SequenceFlow',
      'bpmn:MessageFlow',
      'bpmn:Lane',
      'bpmn:DataAssociation',
    ];
    for (final t in trackedTypes) {
      if (el.instanceOf(t)) {
        return (element: el, property: '');
      }
    }
    return null;
  }

  /// Computes a unique change key for [element].
  String? computeChangeId(ModdleElement element) =>
      element.get('id') as String?;

  void _recordLayoutChanged(ModdleElement diEl) {
    final bpmnEl = diEl.get('bpmnElement');
    if (bpmnEl is ModdleElement) {
      final id = computeChangeId(bpmnEl);
      if (id != null && id.isNotEmpty) {
        layoutChanged[id] = bpmnEl;
      }
    }
  }

  void onRemoved(ModdleElement model, String property, Object? element, int idx) {
    final trackedEl = isTracked(element);
    if (trackedEl != null && element is ModdleElement) {
      final id = computeChangeId(trackedEl.element);
      if (id != null && !removed.containsKey(id)) {
        removed[id] = element;
      }
      return;
    }

    final trackedModel = isTracked(model);
    if (trackedModel != null) {
      onChanged(
        trackedModel.element,
        '${trackedModel.property}$property[$idx]',
        null,
        element,
      );
      return;
    }

    if (_isDi(model) && property == 'waypoint') {
      _recordLayoutChanged(model);
    }
  }

  void onChangedContainer(ModdleElement model, String property) {
    if (_isDi(model)) {
      _recordLayoutChanged(model);
      return;
    }
    final trackedModel = isTracked(model);
    if (trackedModel != null) {
      final id = computeChangeId(trackedModel.element);
      if (id != null) {
        changed.putIfAbsent(id, () => BpmnElementChanges(element: model));
      }
    }
  }

  void onChanged(
    ModdleElement model,
    String property,
    Object? newValue,
    Object? oldValue,
  ) {
    if (_isDi(model)) {
      _recordLayoutChanged(model);
      return;
    }

    final trackedModel = isTracked(model);
    if (trackedModel != null) {
      final id = computeChangeId(trackedModel.element);
      if (id == null) return;
      final entry = changed.putIfAbsent(
        id,
        () => BpmnElementChanges(element: model),
      );
      if (oldValue != null || newValue != null) {
        entry.attrs[property] = BpmnAttrChange(
          oldValue: oldValue,
          newValue: newValue,
        );
      }
    }
  }

  void onAdded(ModdleElement model, String property, Object? element, int idx) {
    final trackedEl = isTracked(element);
    if (trackedEl != null && element is ModdleElement) {
      final id = computeChangeId(trackedEl.element);
      if (id != null && !added.containsKey(id)) {
        added[id] = element;
      }
      return;
    }

    final trackedModel = isTracked(model);
    if (trackedModel != null) {
      onChanged(
        trackedModel.element,
        '${trackedModel.property}$property[$idx]',
        element,
        null,
      );
      return;
    }

    if (_isDi(model) && property == 'waypoint') {
      _recordLayoutChanged(model);
    }
  }
}
