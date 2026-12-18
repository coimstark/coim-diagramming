import 'descriptor.dart';
import 'moddle.dart';
import 'ns.dart';

/// Base runtime representation of any Moddle model element.
///
/// Uses `moddle*` metadata property names so generated BPMN/DI/vendor subclasses
/// never collide with XML attribute or element names like `type`, `values`,
/// `extension`, or `default`.
class ModdleElement {
  ModdleElement({
    required this.moddleModel,
    required this.moddleDescriptor,
    Map<String, Object?>? initialValues,
  }) {
    if (initialValues != null) {
      initialValues.forEach(set);
    }
  }

  /// Owning [Moddle] instance.
  final Moddle moddleModel;

  /// Effective descriptor for this element's type.
  final EffectiveTypeDescriptor moddleDescriptor;

  /// Parent element in containment hierarchy, if any.
  ModdleElement? moddleParent;

  /// Unknown attributes and preserved `xmlns` declarations (`$attrs` in JS).
  final Map<String, Object?> extensionAttrs = <String, Object?>{};

  final Map<String, Object?> _values = <String, Object?>{};

  /// Qualified Moddle type name, e.g. `'bpmn:UserTask'`.
  String get moddleType => moddleDescriptor.name;

  /// Returns whether [name] is explicitly set on this element (matches JS
  /// `Object.prototype.hasOwnProperty` for serializable property checks).
  bool hasProperty(String name) {
    final prop = _getProperty(name);
    if (prop == null) {
      return extensionAttrs.containsKey(_stripGlobal(name));
    }
    return _values.containsKey(prop.name);
  }

  /// Gets the value of property [name], lazily initializing `isMany` lists and
  /// falling back to `defaultValue` or `extensionAttrs`.
  Object? get(String name) {
    final prop = _getProperty(name);
    if (prop == null) {
      return extensionAttrs[_stripGlobal(name)];
    }

    if (_values.containsKey(prop.name)) {
      return _values[prop.name];
    }

    if (prop.isMany) {
      final list = <Object?>[];
      _values[prop.name] = list;
      return list;
    }

    return prop.defaultValue;
  }

  static final Type _objectListType = <Object?>[].runtimeType;

  /// Sets property [name] to [value]. Passing `null` unsets the property.
  void set(String name, Object? value) {
    if (name.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must be non-empty');
    }

    final prop = _getProperty(name);
    if (value == null) {
      if (prop != null) {
        _values.remove(prop.name);
      } else {
        extensionAttrs.remove(_stripGlobal(name));
      }
      return;
    }

    if (prop != null) {
      if (prop.isMany &&
          value is List &&
          value.runtimeType != _objectListType) {
        _values[prop.name] = List<Object?>.of(value);
      } else {
        _values[prop.name] = value;
      }
    } else {
      extensionAttrs[_stripGlobal(name)] = value;
    }
  }

  /// Explicitly removes property [name] or extension attribute.
  void unset(String name) => set(name, null);

  /// Returns `true` if this element is an instance of [typeName] or inherits
  /// from it via `superClass` or `extends` traits.
  bool instanceOf(String typeName) {
    return moddleDescriptor.allTypesByName.containsKey(typeName);
  }

  EffectivePropertyDescriptor? _getProperty(String name) {
    return moddleDescriptor.propertiesByName[name];
  }

  static String _stripGlobal(String name) =>
      name.startsWith(':') ? name.substring(1) : name;

  @override
  String toString() {
    final idProp = moddleDescriptor.idProperty;
    final idVal = idProp != null ? get(idProp.name) : null;
    return idVal != null ? '$moddleType#$idVal' : moddleType;
  }
}

/// Generic XML element outside the registered metamodel (`moddle.createAny`).
///
/// Preserves unknown vendor extension elements, their attributes, text body,
/// and nested generic children across XML round-trips.
class ModdleAnyElement extends ModdleElement {
  ModdleAnyElement({
    required super.moddleModel,
    required String name,
    required this.namespaceUri,
    Map<String, Object?>? properties,
  }) : super(
          moddleDescriptor: EffectiveTypeDescriptor(
            ns: parseNameNs(name),
            name: name,
            pkg: null,
            allTypes: const <RegisteredTypeDef>[],
            allTypesByName: const <String, RegisteredTypeDef>{},
            properties: const <EffectivePropertyDescriptor>[],
            propertiesByName: const <String, EffectivePropertyDescriptor>{},
            isGeneric: true,
          ),
          initialValues: properties,
        );

  final String? namespaceUri;
  String? bodyText;
  final List<ModdleAnyElement> genericChildren = <ModdleAnyElement>[];

  @override
  bool instanceOf(String typeName) => typeName == moddleType;
}
