import 'descriptor.dart';
import 'ns.dart';
import 'types.dart';

/// Builds flattened [EffectiveTypeDescriptor]s by traversing superclasses and
/// traits while enforcing `redefines` / `replaces` semantics from `moddle`.
final class DescriptorBuilder {
  DescriptorBuilder(this.ns, this.pkg) : name = ns.name;

  final NsName ns;
  final String name;
  final ModdlePackageDescriptor? pkg;

  final List<RegisteredTypeDef> allTypes = <RegisteredTypeDef>[];
  final Map<String, RegisteredTypeDef> allTypesByName =
      <String, RegisteredTypeDef>{};
  final List<EffectivePropertyDescriptor> properties =
      <EffectivePropertyDescriptor>[];
  final Map<String, EffectivePropertyDescriptor> propertiesByName =
      <String, EffectivePropertyDescriptor>{};

  EffectivePropertyDescriptor? bodyProperty;
  EffectivePropertyDescriptor? idProperty;

  EffectiveTypeDescriptor build() {
    return EffectiveTypeDescriptor(
      ns: ns,
      name: name,
      pkg: pkg,
      allTypes: List<RegisteredTypeDef>.unmodifiable(allTypes),
      allTypesByName: Map<String, RegisteredTypeDef>.unmodifiable(
        allTypesByName,
      ),
      properties: List<EffectivePropertyDescriptor>.unmodifiable(properties),
      propertiesByName: Map<String, EffectivePropertyDescriptor>.unmodifiable(
        propertiesByName,
      ),
      bodyProperty: bodyProperty,
      idProperty: idProperty,
    );
  }

  void addTrait(RegisteredTypeDef typeDef, bool inherited) {
    if (inherited && typeDef.extendsTypes.isNotEmpty) {
      throw StateError(
        'Cannot create <${typeDef.name}> extending <${typeDef.extendsTypes}>',
      );
    }

    if (allTypesByName.containsKey(typeDef.name)) {
      return;
    }

    for (final regProp in typeDef.properties) {
      final raw = regProp.raw;
      final prop = EffectivePropertyDescriptor(
        name: regProp.ns.localName,
        ns: regProp.ns,
        type: regProp.resolvedType,
        definedBy: typeDef,
        inherited: inherited,
        isAttr: regProp.isAttr,
        isMany: regProp.isMany,
        isReference: regProp.isReference,
        isBody: regProp.isBody,
        isId: regProp.isId,
        isVirtual: regProp.isVirtual,
        defaultValue: regProp.defaultValue,
        xml: regProp.xml,
      );

      final replaces = raw.replaces;
      final redefines = raw.redefines;

      if (replaces != null || redefines != null) {
        _redefineProperty(
          prop,
          (replaces ?? redefines)!,
          replace: replaces != null,
        );
      } else {
        if (prop.isBody) {
          _setBodyProperty(prop, validate: true);
        }
        if (prop.isId) {
          _setIdProperty(prop, validate: true);
        }
        _addProperty(prop);
      }
    }

    allTypes.add(typeDef);
    allTypesByName[typeDef.name] = typeDef;
  }

  void _addProperty(
    EffectivePropertyDescriptor prop, {
    int? index,
    bool validate = true,
  }) {
    _addNamedProperty(prop, validate: validate);
    if (index != null) {
      properties.insert(index, prop);
    } else {
      properties.add(prop);
    }
  }

  void _addNamedProperty(
    EffectivePropertyDescriptor prop, {
    required bool validate,
  }) {
    if (validate) {
      _assertNotDefined(prop, prop.ns.name);
      _assertNotDefined(prop, prop.ns.localName);
    }

    propertiesByName[prop.ns.name] = prop;
    propertiesByName[prop.ns.localName] = prop;
  }

  void _replaceProperty(
    EffectivePropertyDescriptor oldProp,
    EffectivePropertyDescriptor newProp, {
    required bool replace,
  }) {
    final rename = oldProp.name != newProp.name;

    if (oldProp.isId) {
      if (!newProp.isId) {
        throw StateError(
          'Property <${newProp.ns.name}> must be id property '
          'to refine <${oldProp.ns.name}>',
        );
      }
      _setIdProperty(newProp, validate: false);
    }

    if (oldProp.isBody) {
      if (!newProp.isBody) {
        throw StateError(
          'Property <${newProp.ns.name}> must be body property '
          'to refine <${oldProp.ns.name}>',
        );
      }
      _setBodyProperty(newProp, validate: false);
    }

    final idx = properties.indexOf(oldProp);
    if (idx == -1) {
      throw StateError(
        'Property <${oldProp.ns.name}> not found in property list',
      );
    }

    properties.removeAt(idx);
    _addProperty(
      newProp,
      index: replace ? null : idx,
      validate: rename,
    );

    propertiesByName[oldProp.ns.name] = newProp;
    propertiesByName[oldProp.ns.localName] = newProp;
  }

  void _redefineProperty(
    EffectivePropertyDescriptor prop,
    String targetPropertyName, {
    required bool replace,
  }) {
    final nsPrefix = prop.ns.prefix;
    final parts = targetPropertyName.split('#');
    if (parts.length != 2) {
      throw ArgumentError(
        'Invalid redefines/replaces target <$targetPropertyName>',
      );
    }

    final targetTypeNs = parseNameNs(parts[0], nsPrefix);
    final targetAttrName = parseNameNs(parts[1], targetTypeNs.prefix).name;

    final redefined = propertiesByName[targetAttrName];
    if (redefined == null) {
      throw StateError('Refined property <$targetAttrName> not found');
    }

    _replaceProperty(redefined, prop, replace: replace);
  }

  void _setBodyProperty(
    EffectivePropertyDescriptor prop, {
    required bool validate,
  }) {
    if (validate && bodyProperty != null) {
      throw StateError(
        'Body property defined multiple times '
        '(<${bodyProperty!.ns.name}>, <${prop.ns.name}>)',
      );
    }
    bodyProperty = prop;
  }

  void _setIdProperty(
    EffectivePropertyDescriptor prop, {
    required bool validate,
  }) {
    if (validate && idProperty != null) {
      throw StateError(
        'ID property defined multiple times '
        '(<${idProperty!.ns.name}>, <${prop.ns.name}>)',
      );
    }
    idProperty = prop;
  }

  void _assertNotDefined(EffectivePropertyDescriptor prop, String lookupKey) {
    final existing = propertiesByName[lookupKey];
    if (existing != null) {
      throw StateError(
        'Property <${prop.name}> already defined; '
        'override of <${existing.definedBy.ns.name}#${existing.ns.name}> by '
        '<${prop.definedBy.ns.name}#${prop.ns.name}> not allowed without redefines',
      );
    }
  }
}

/// Registry of Moddle packages, types, and computed effective descriptors.
final class ModdleRegistry {
  ModdleRegistry(Iterable<ModdlePackageDescriptor> packages) {
    for (final pkg in packages) {
      registerPackage(pkg);
    }
  }

  final Map<String, ModdlePackageDescriptor> _packageMap =
      <String, ModdlePackageDescriptor>{};
  final Map<String, RegisteredTypeDef> _typeMap = <String, RegisteredTypeDef>{};
  final List<ModdlePackageDescriptor> _packages = <ModdlePackageDescriptor>[];
  final Map<String, EffectiveTypeDescriptor> _effectiveCache =
      <String, EffectiveTypeDescriptor>{};

  ModdlePackageDescriptor? getPackage(String uriOrPrefix) =>
      _packageMap[uriOrPrefix];

  List<ModdlePackageDescriptor> get packages =>
      List<ModdlePackageDescriptor>.unmodifiable(_packages);

  RegisteredTypeDef? getRegisteredType(String name) => _typeMap[name];

  void registerPackage(ModdlePackageDescriptor pkg) {
    _ensureAvailable(_packageMap, pkg.prefix, 'prefix');
    _ensureAvailable(_packageMap, pkg.uri, 'uri');

    final stagedTypes = <String, RegisteredTypeDef>{};
    final stagedTraitBindings = <(RegisteredTypeDef, String)>[];

    for (final typeDesc in pkg.types) {
      _stageType(typeDesc, pkg, stagedTypes, stagedTraitBindings);
    }

    _typeMap.addAll(stagedTypes);
    for (final (target, traitName) in stagedTraitBindings) {
      target.traits.add(traitName);
    }
    _packageMap[pkg.uri] = pkg;
    _packageMap[pkg.prefix] = pkg;
    _packages.add(pkg);
    _effectiveCache.clear();
  }

  void _ensureAvailable(
    Map<String, ModdlePackageDescriptor> map,
    String key,
    String identifier,
  ) {
    final existing = map[key];
    if (existing != null) {
      throw StateError(
        'Package with $identifier <$key> already defined '
        '(${existing.name})',
      );
    }
  }

  void _stageType(
    ModdleTypeDescriptor type,
    ModdlePackageDescriptor pkg,
    Map<String, RegisteredTypeDef> stagedTypes,
    List<(RegisteredTypeDef, String)> stagedTraitBindings,
  ) {
    final ns = parseNameNs(type.name, pkg.prefix);
    final name = ns.name;
    if (_typeMap.containsKey(name) || stagedTypes.containsKey(name)) {
      throw StateError('Type <$name> already defined.');
    }

    final propertiesByName = <String, RegisteredPropertyDef>{};
    final regProperties = <RegisteredPropertyDef>[];

    for (final prop in type.properties) {
      final propNs = parseNameNs(prop.name, ns.prefix);
      final resolvedType = isBuiltInType(prop.type)
          ? prop.type
          : parseNameNs(prop.type, propNs.prefix).name;

      final regProp = RegisteredPropertyDef(
        raw: prop,
        ns: propNs,
        resolvedType: resolvedType,
      );
      regProperties.add(regProp);
      propertiesByName[propNs.name] = regProp;
    }

    final regType = RegisteredTypeDef(
      raw: type,
      pkg: pkg,
      ns: ns,
      properties: List<RegisteredPropertyDef>.unmodifiable(regProperties),
      propertiesByName: Map<String, RegisteredPropertyDef>.unmodifiable(
        propertiesByName,
      ),
    );

    for (final extendsName in type.extendsTypes) {
      final extendsNs = parseNameNs(extendsName, ns.prefix);
      final extended = _typeMap[extendsNs.name] ?? stagedTypes[extendsNs.name];
      if (extended == null) {
        throw StateError(
          'Cannot extend unknown type <${extendsNs.name}> '
          'from <$name>. Register base package first.',
        );
      }
      stagedTraitBindings.add((extended, name));
    }

    stagedTypes[name] = regType;
  }

  EffectiveTypeDescriptor getEffectiveDescriptor(String name) {
    final cached = _effectiveCache[name];
    if (cached != null) {
      return cached;
    }

    final nameNs = parseNameNs(name);
    final typeDef = _typeMap[nameNs.name];
    if (typeDef == null) {
      throw ArgumentError('Unknown type <$name>');
    }

    final builder = DescriptorBuilder(nameNs, typeDef.pkg);
    _mapTypes(nameNs, (t, inherited) {
      builder.addTrait(t, inherited);
    });

    final effective = builder.build();
    _effectiveCache[name] = effective;
    return effective;
  }

  static final Map<String, RegisteredTypeDef> _builtInTypeDefs =
      <String, RegisteredTypeDef>{};

  static RegisteredTypeDef _builtInTypeDef(String name) {
    return _builtInTypeDefs.putIfAbsent(name, () {
      const dummyPkg = ModdlePackageDescriptor(
        name: 'BuiltIn',
        prefix: '',
        uri: '',
      );
      return RegisteredTypeDef(
        raw: ModdleTypeDescriptor(name: name),
        pkg: dummyPkg,
        ns: parseNameNs(name),
        properties: const <RegisteredPropertyDef>[],
        propertiesByName: const <String, RegisteredPropertyDef>{},
      );
    });
  }

  void _mapTypes(
    NsName nsName,
    void Function(RegisteredTypeDef type, bool inherited) iterator, {
    bool trait = false,
  }) {
    if (isBuiltInType(nsName.name)) {
      iterator(_builtInTypeDef(nsName.name), !trait);
      return;
    }

    final type = _typeMap[nsName.name];
    if (type == null) {
      throw ArgumentError('Unknown type <${nsName.name}>');
    }

    for (final cls in type.superClass) {
      final parentNs = parseNameNs(
        cls,
        isBuiltInType(cls) ? '' : nsName.prefix,
      );
      _mapTypes(parentNs, iterator, trait: trait);
    }

    iterator(type, !trait);

    for (final t in type.traits) {
      final traitNs = parseNameNs(t, nsName.prefix);
      _mapTypes(traitNs, iterator, trait: true);
    }
  }
}
