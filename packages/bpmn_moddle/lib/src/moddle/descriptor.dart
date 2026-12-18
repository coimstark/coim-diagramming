import 'ns.dart';

/// Package-level XML serialization options.
final class ModdleXmlPackageOptions {
  const ModdleXmlPackageOptions({
    this.tagAlias,
    this.typePrefix,
  });

  factory ModdleXmlPackageOptions.fromJson(Map<String, dynamic> json) {
    return ModdleXmlPackageOptions(
      tagAlias: json['tagAlias'] as String?,
      typePrefix: json['typePrefix'] as String?,
    );
  }

  final String? tagAlias;
  final String? typePrefix;

  bool get hasLowerCaseAlias => tagAlias == 'lowerCase';
}

/// Property-level XML serialization options.
final class ModdleXmlPropertyOptions {
  const ModdleXmlPropertyOptions({this.serialize});

  factory ModdleXmlPropertyOptions.fromJson(Map<String, dynamic> json) {
    return ModdleXmlPropertyOptions(
      serialize: json['serialize'] as String?,
    );
  }

  /// `'property'` or `'xsi:type'` (or null).
  final String? serialize;
}

/// Enumeration literal entry.
final class ModdleEnumLiteral {
  const ModdleEnumLiteral({required this.name});

  factory ModdleEnumLiteral.fromJson(Map<String, dynamic> json) {
    return ModdleEnumLiteral(name: json['name'] as String);
  }

  final String name;
}

/// Enumeration descriptor inside a [ModdlePackageDescriptor].
final class ModdleEnumDescriptor {
  const ModdleEnumDescriptor({
    required this.name,
    this.literalValues = const <ModdleEnumLiteral>[],
  });

  factory ModdleEnumDescriptor.fromJson(Map<String, dynamic> json) {
    final rawLiterals = json['literalValues'] as List<dynamic>? ?? const [];
    return ModdleEnumDescriptor(
      name: json['name'] as String,
      literalValues: rawLiterals
          .map((e) => ModdleEnumLiteral.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String name;
  final List<ModdleEnumLiteral> literalValues;
}

/// Property descriptor in a [ModdleTypeDescriptor].
final class ModdlePropertyDescriptor {
  const ModdlePropertyDescriptor({
    required this.name,
    required this.type,
    this.isAttr = false,
    this.isMany = false,
    this.isReference = false,
    this.isBody = false,
    this.isId = false,
    this.isVirtual = false,
    this.defaultValue,
    this.redefines,
    this.replaces,
    this.xml,
  });

  factory ModdlePropertyDescriptor.fromJson(Map<String, dynamic> json) {
    final rawXml = json['xml'] as Map<String, dynamic>?;
    return ModdlePropertyDescriptor(
      name: json['name'] as String,
      type: json['type'] as String,
      isAttr: json['isAttr'] as bool? ?? false,
      isMany: json['isMany'] as bool? ?? false,
      isReference: json['isReference'] as bool? ?? false,
      isBody: json['isBody'] as bool? ?? false,
      isId: json['isId'] as bool? ?? false,
      isVirtual: json['isVirtual'] as bool? ?? false,
      defaultValue: json['default'],
      redefines: json['redefines'] as String?,
      replaces: json['replaces'] as String?,
      xml: rawXml != null ? ModdleXmlPropertyOptions.fromJson(rawXml) : null,
    );
  }

  final String name;
  final String type;
  final bool isAttr;
  final bool isMany;
  final bool isReference;
  final bool isBody;
  final bool isId;
  final bool isVirtual;
  final Object? defaultValue;
  final String? redefines;
  final String? replaces;
  final ModdleXmlPropertyOptions? xml;
}

/// Type descriptor in a [ModdlePackageDescriptor].
final class ModdleTypeDescriptor {
  const ModdleTypeDescriptor({
    required this.name,
    this.superClass = const <String>[],
    this.extendsTypes = const <String>[],
    this.isAbstract = false,
    this.properties = const <ModdlePropertyDescriptor>[],
    this.meta = const <String, Object?>{},
  });

  factory ModdleTypeDescriptor.fromJson(Map<String, dynamic> json) {
    final rawSuper = json['superClass'] as List<dynamic>? ?? const [];
    final rawExtends = json['extends'] as List<dynamic>? ?? const [];
    final rawProps = json['properties'] as List<dynamic>? ?? const [];
    final rawMeta = json['meta'] as Map<String, dynamic>? ?? const {};

    return ModdleTypeDescriptor(
      name: json['name'] as String,
      superClass: rawSuper.cast<String>(),
      extendsTypes: rawExtends.cast<String>(),
      isAbstract: json['isAbstract'] as bool? ?? false,
      properties: rawProps
          .map(
            (e) => ModdlePropertyDescriptor.fromJson(e as Map<String, dynamic>),
          )
          .toList(growable: false),
      meta: Map<String, Object?>.unmodifiable(rawMeta),
    );
  }

  final String name;
  final List<String> superClass;
  final List<String> extendsTypes;
  final bool isAbstract;
  final List<ModdlePropertyDescriptor> properties;
  final Map<String, Object?> meta;
}

/// Metamodel package descriptor (e.g., `bpmn`, `bpmndi`, `camunda`, `zeebe`,
/// or a custom user-defined vendor package).
final class ModdlePackageDescriptor {
  const ModdlePackageDescriptor({
    required this.name,
    required this.prefix,
    required this.uri,
    this.xml,
    this.types = const <ModdleTypeDescriptor>[],
    this.enumerations = const <ModdleEnumDescriptor>[],
    this.associations = const <Object?>[],
  });

  factory ModdlePackageDescriptor.fromJson(Map<String, dynamic> json) {
    final rawXml = json['xml'] as Map<String, dynamic>?;
    final rawTypes = json['types'] as List<dynamic>? ?? const [];
    final rawEnums = json['enumerations'] as List<dynamic>? ?? const [];
    final rawAssociations = json['associations'] as List<dynamic>? ?? const [];

    return ModdlePackageDescriptor(
      name: json['name'] as String,
      prefix: json['prefix'] as String,
      uri: json['uri'] as String,
      xml: rawXml != null ? ModdleXmlPackageOptions.fromJson(rawXml) : null,
      types: rawTypes
          .map((e) => ModdleTypeDescriptor.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      enumerations: rawEnums
          .map((e) => ModdleEnumDescriptor.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      associations: List<Object?>.unmodifiable(rawAssociations),
    );
  }

  final String name;
  final String prefix;
  final String uri;
  final ModdleXmlPackageOptions? xml;
  final List<ModdleTypeDescriptor> types;
  final List<ModdleEnumDescriptor> enumerations;
  final List<Object?> associations;

  bool get hasLowerCaseAlias => xml?.hasLowerCaseAlias ?? false;
  String? get typePrefix => xml?.typePrefix;
}

/// Registered type definition bound to its owning [pkg] and resolved [ns].
final class RegisteredTypeDef {
  RegisteredTypeDef({
    required this.raw,
    required this.pkg,
    required this.ns,
    required this.properties,
    required this.propertiesByName,
  });

  final ModdleTypeDescriptor raw;
  final ModdlePackageDescriptor pkg;
  final NsName ns;
  final List<RegisteredPropertyDef> properties;
  final Map<String, RegisteredPropertyDef> propertiesByName;
  final List<String> traits = <String>[];

  String get name => ns.name;
  List<String> get superClass => raw.superClass;
  List<String> get extendsTypes => raw.extendsTypes;
  bool get isAbstract => raw.isAbstract;
  Map<String, Object?> get meta => raw.meta;
}

/// Registered property definition with normalized [ns] and [resolvedType].
final class RegisteredPropertyDef {
  const RegisteredPropertyDef({
    required this.raw,
    required this.ns,
    required this.resolvedType,
  });

  final ModdlePropertyDescriptor raw;
  final NsName ns;
  final String resolvedType;

  String get name => ns.name;
  bool get isAttr => raw.isAttr;
  bool get isMany => raw.isMany;
  bool get isReference => raw.isReference;
  bool get isBody => raw.isBody;
  bool get isId => raw.isId;
  bool get isVirtual => raw.isVirtual;
  Object? get defaultValue => raw.defaultValue;
  String? get redefines => raw.redefines;
  String? get replaces => raw.replaces;
  ModdleXmlPropertyOptions? get xml => raw.xml;
}

/// Effective flattened property descriptor on an [EffectiveTypeDescriptor].
final class EffectivePropertyDescriptor {
  const EffectivePropertyDescriptor({
    required this.name,
    required this.ns,
    required this.type,
    required this.definedBy,
    required this.inherited,
    this.isAttr = false,
    this.isMany = false,
    this.isReference = false,
    this.isBody = false,
    this.isId = false,
    this.isVirtual = false,
    this.defaultValue,
    this.xml,
  });

  /// Local property name on the element (or `prefix:localName` if defined with
  /// an explicit different prefix in descriptor, matching moddle `ns.localName`
  /// when local or explicit name).
  final String name;
  final NsName ns;
  final String type;
  final RegisteredTypeDef definedBy;
  final bool inherited;
  final bool isAttr;
  final bool isMany;
  final bool isReference;
  final bool isBody;
  final bool isId;
  final bool isVirtual;
  final Object? defaultValue;
  final ModdleXmlPropertyOptions? xml;

  String? get serializeMode => xml?.serialize;
}

/// Effective resolved type descriptor with all inherited and trait properties.
final class EffectiveTypeDescriptor {
  const EffectiveTypeDescriptor({
    required this.ns,
    required this.name,
    required this.pkg,
    required this.allTypes,
    required this.allTypesByName,
    required this.properties,
    required this.propertiesByName,
    this.bodyProperty,
    this.idProperty,
    this.isGeneric = false,
  });

  final NsName ns;
  final String name;
  final ModdlePackageDescriptor? pkg;
  final List<RegisteredTypeDef> allTypes;
  final Map<String, RegisteredTypeDef> allTypesByName;
  final List<EffectivePropertyDescriptor> properties;
  final Map<String, EffectivePropertyDescriptor> propertiesByName;
  final EffectivePropertyDescriptor? bodyProperty;
  final EffectivePropertyDescriptor? idProperty;
  final bool isGeneric;
}
