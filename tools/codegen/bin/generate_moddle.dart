import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

const List<String> _packageOrder = <String>[
  'dc',
  'di',
  'bpmn',
  'bpmndi',
  'bioc',
  'color',
  'camunda',
  'zeebe',
];

const Set<String> _defaultPackagePrefixes = <String>{
  'dc',
  'di',
  'bpmn',
  'bpmndi',
  'bioc',
  'color',
};

const Set<String> _dartKeywords = <String>{
  'abstract',
  'as',
  'assert',
  'async',
  'await',
  'base',
  'break',
  'case',
  'catch',
  'class',
  'const',
  'continue',
  'covariant',
  'default',
  'deferred',
  'do',
  'dynamic',
  'else',
  'enum',
  'export',
  'extends',
  'extension',
  'external',
  'factory',
  'false',
  'final',
  'finally',
  'for',
  'Function',
  'get',
  'hide',
  'if',
  'implements',
  'import',
  'in',
  'interface',
  'is',
  'late',
  'library',
  'mixin',
  'new',
  'null',
  'of',
  'on',
  'operator',
  'part',
  'required',
  'rethrow',
  'return',
  'sealed',
  'set',
  'show',
  'static',
  'super',
  'switch',
  'sync',
  'this',
  'throw',
  'true',
  'try',
  'type',
  'typedef',
  'var',
  'void',
  'when',
  'while',
  'with',
  'yield',
};

void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption(
      'descriptors-dir',
      defaultsTo: 'packages/coim_bpmn_moddle/descriptors',
    )
    ..addOption(
      'output-dir',
      defaultsTo: 'packages/coim_bpmn_moddle/lib/src/generated',
    );
  final args = parser.parse(arguments);

  final descriptorsDir = Directory(args['descriptors-dir'] as String);
  final outputDir = Directory(args['output-dir'] as String);
  if (!descriptorsDir.existsSync()) {
    stderr.writeln('Descriptors directory not found: ${descriptorsDir.path}');
    exitCode = 1;
    return;
  }
  outputDir.createSync(recursive: true);

  final packages = <_RawPackage>[];
  for (final prefix in _packageOrder) {
    final file = File(p.join(descriptorsDir.path, '$prefix.json'));
    if (!file.existsSync()) {
      stderr.writeln('Missing expected descriptor: ${file.path}');
      exitCode = 1;
      return;
    }
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    packages.add(_RawPackage.fromJson(json));
  }

  final registry = _CodegenModel(packages);

  _writeFile(
    p.join(outputDir.path, 'descriptors.g.dart'),
    _generateDescriptorsFile(packages),
  );

  for (final pkg in packages) {
    _writeFile(
      p.join(outputDir.path, '${pkg.prefix}_types.g.dart'),
      _generatePackageTypesFile(pkg, registry),
    );
  }

  _writeFile(
    p.join(outputDir.path, 'factory_registry.g.dart'),
    _generateFactoryRegistryFile(packages, registry),
  );

  stdout.writeln(
    'Generated moddle descriptors, ${packages.length} typed model files, '
    'and factory registry in ${outputDir.path}.',
  );
}

void _writeFile(String path, String content) {
  File(path).writeAsStringSync(content);
}

String _pascalCase(String input) {
  if (input.isEmpty) return input;
  final parts = input
      .replaceAll(':', '_')
      .replaceAll('-', '_')
      .split('_')
      .where((e) => e.isNotEmpty)
      .toList();
  final buf = StringBuffer();
  for (final part in parts) {
    if (part.toUpperCase() == part && part.length > 1) {
      // Preserve readable acronym capitalization like BPMN -> Bpmn, DI -> Di, DC -> Dc
      buf.write(part[0].toUpperCase() + part.substring(1).toLowerCase());
    } else {
      buf.write(part[0].toUpperCase() + part.substring(1));
    }
  }
  return buf.toString();
}

String _camelCase(String input) {
  final parts = input
      .replaceAll(':', '_')
      .replaceAll('-', '_')
      .split('_')
      .where((e) => e.isNotEmpty)
      .toList();
  if (parts.isEmpty) return input;
  final first = parts.first;
  final buf = StringBuffer(first[0].toLowerCase() + first.substring(1));
  for (var i = 1; i < parts.length; i++) {
    final p = parts[i];
    buf.write(p[0].toUpperCase() + p.substring(1));
  }
  return buf.toString();
}

String _safeFieldName(String rawLocalName) {
  var candidate = _camelCase(rawLocalName);
  if (candidate == 'default') return 'defaultValue';
  if (candidate == 'class') return 'className';
  if (candidate == 'import') return 'importRef';
  if (candidate == 'type') return 'elementType';
  if (candidate == 'in') return 'inValue';
  if (candidate == 'is') return 'isValue';
  if (_dartKeywords.contains(candidate) ||
      candidate == 'toString' ||
      candidate == 'hashCode' ||
      candidate == 'runtimeType') {
    candidate = '${candidate}Value';
  }
  return candidate;
}

String _safePrefixedFieldName(String prefix, String rawLocalName) {
  final local = rawLocalName.startsWith('$prefix:')
      ? rawLocalName.substring(prefix.length + 1)
      : rawLocalName;
  final camelLocal = _camelCase(local);
  final combined =
      '$prefix${camelLocal[0].toUpperCase()}${camelLocal.substring(1)}';
  return _dartKeywords.contains(combined) ? '${combined}Value' : combined;
}

String _safeEnumValueName(String literal) {
  final candidate = _camelCase(literal);
  if (_dartKeywords.contains(candidate)) return '${candidate}Value';
  return candidate;
}

String _dartTypeClassName(String pkgPrefix, String localTypeName) {
  // Handle acronyms nicely: BPMNShape -> BpmnShape, BPMNDiagram -> BpmnDiagram
  var normalized = localTypeName;
  if (normalized.startsWith('BPMN')) {
    normalized = 'Bpmn${normalized.substring(4)}';
  }
  return '${_pascalCase(pkgPrefix)}${_pascalCase(normalized)}';
}

String _dartEnumName(String pkgPrefix, String localEnumName) {
  return '${_pascalCase(pkgPrefix)}${_pascalCase(localEnumName)}';
}

String _stringLiteral(String s) {
  final escaped = s
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r')
      .replaceAll(r'$', r'\$');
  return "'$escaped'";
}

String _literalValue(Object? v) {
  if (v == null) return 'null';
  if (v is bool || v is num) return v.toString();
  return _stringLiteral(v.toString());
}

final class _RawPackage {
  _RawPackage({
    required this.name,
    required this.prefix,
    required this.uri,
    required this.xmlTagAlias,
    required this.xmlTypePrefix,
    required this.types,
    required this.enumerations,
    required this.associations,
  });

  factory _RawPackage.fromJson(Map<String, dynamic> json) {
    final xml = json['xml'] as Map<String, dynamic>?;
    final types = (json['types'] as List<dynamic>? ?? const [])
        .map((e) => _RawType.fromJson(e as Map<String, dynamic>))
        .toList();
    final enums = (json['enumerations'] as List<dynamic>? ?? const [])
        .map((e) => _RawEnum.fromJson(e as Map<String, dynamic>))
        .toList();
    return _RawPackage(
      name: json['name'] as String,
      prefix: json['prefix'] as String,
      uri: json['uri'] as String,
      xmlTagAlias: xml?['tagAlias'] as String?,
      xmlTypePrefix: xml?['typePrefix'] as String?,
      types: types,
      enumerations: enums,
      associations: json['associations'] as List<dynamic>? ?? const [],
    );
  }

  final String name;
  final String prefix;
  final String uri;
  final String? xmlTagAlias;
  final String? xmlTypePrefix;
  final List<_RawType> types;
  final List<_RawEnum> enumerations;
  final List<dynamic> associations;
}

final class _RawEnum {
  _RawEnum({required this.name, required this.literals});

  factory _RawEnum.fromJson(Map<String, dynamic> json) {
    final lits = (json['literalValues'] as List<dynamic>? ?? const [])
        .map((e) => (e as Map<String, dynamic>)['name'] as String)
        .toList();
    return _RawEnum(name: json['name'] as String, literals: lits);
  }

  final String name;
  final List<String> literals;
}

final class _RawType {
  _RawType({
    required this.name,
    required this.superClass,
    required this.extendsTypes,
    required this.isAbstract,
    required this.properties,
    required this.meta,
  });

  factory _RawType.fromJson(Map<String, dynamic> json) {
    final props = (json['properties'] as List<dynamic>? ?? const [])
        .map((e) => _RawProp.fromJson(e as Map<String, dynamic>))
        .toList();
    return _RawType(
      name: json['name'] as String,
      superClass:
          (json['superClass'] as List<dynamic>? ?? const []).cast<String>(),
      extendsTypes:
          (json['extends'] as List<dynamic>? ?? const []).cast<String>(),
      isAbstract: json['isAbstract'] as bool? ?? false,
      properties: props,
      meta: json['meta'] as Map<String, dynamic>? ?? const {},
    );
  }

  final String name;
  final List<String> superClass;
  final List<String> extendsTypes;
  final bool isAbstract;
  final List<_RawProp> properties;
  final Map<String, dynamic> meta;
}

final class _RawProp {
  _RawProp({
    required this.name,
    required this.type,
    required this.isAttr,
    required this.isMany,
    required this.isReference,
    required this.isBody,
    required this.isId,
    required this.isVirtual,
    required this.defaultValue,
    required this.redefines,
    required this.replaces,
    required this.xmlSerialize,
  });

  factory _RawProp.fromJson(Map<String, dynamic> json) {
    final xml = json['xml'] as Map<String, dynamic>?;
    return _RawProp(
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
      xmlSerialize: xml?['serialize'] as String?,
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
  final String? xmlSerialize;
}

final class _CodegenModel {
  _CodegenModel(this.packages) {
    for (final pkg in packages) {
      for (final e in pkg.enumerations) {
        final qName = '${pkg.prefix}:${e.name}';
        enumByQName[qName] = (pkg, e);
      }
      for (final t in pkg.types) {
        final qName = '${pkg.prefix}:${t.name}';
        typeByQName[qName] = (pkg, t);
      }
    }
    for (final pkg in packages) {
      for (final t in pkg.types) {
        final qName = '${pkg.prefix}:${t.name}';
        for (final ext in t.extendsTypes) {
          final resolved = _qualify(ext, pkg.prefix);
          traitsByTarget.putIfAbsent(resolved, () => <String>[]).add(qName);
        }
      }
    }
  }

  final List<_RawPackage> packages;
  final Map<String, (_RawPackage, _RawEnum)> enumByQName = {};
  final Map<String, (_RawPackage, _RawType)> typeByQName = {};
  final Map<String, List<String>> traitsByTarget = {};

  String _qualify(String name, String defaultPrefix) {
    if (name.contains(':')) return name;
    if (const {'String', 'Boolean', 'Integer', 'Real', 'Element'}
        .contains(name)) {
      return name;
    }
    return '$defaultPrefix:$name';
  }

  String resolveDartReturnType(String propType, String ownerPrefix) {
    switch (propType) {
      case 'String':
        return 'String';
      case 'Boolean':
        return 'bool';
      case 'Integer':
        return 'int';
      case 'Real':
        return 'double';
      case 'Element':
        return 'ModdleElement';
    }
    final qName = _qualify(propType, ownerPrefix);
    final enumEntry = enumByQName[qName];
    if (enumEntry != null) {
      return _dartEnumName(enumEntry.$1.prefix, enumEntry.$2.name);
    }
    final typeEntry = typeByQName[qName];
    if (typeEntry != null) {
      return _dartTypeClassName(typeEntry.$1.prefix, typeEntry.$2.name);
    }
    return 'ModdleElement';
  }

  bool isEnumType(String propType, String ownerPrefix) {
    final qName = _qualify(propType, ownerPrefix);
    return enumByQName.containsKey(qName);
  }

  /// Collects all direct & inherited properties of non-trait type [qName],
  /// matching Moddle's `DescriptorBuilder` order and `redefines`/`replaces`.
  List<(_RawPackage, _RawType, _RawProp)> effectiveProperties(String qName) {
    final list = <(_RawPackage, _RawType, _RawProp)>[];
    final visited = <String>{};

    void visit(String currentQName) {
      if (currentQName == 'Element' || visited.contains(currentQName)) return;
      visited.add(currentQName);
      final entry = typeByQName[currentQName];
      if (entry == null) return;
      final pkg = entry.$1;
      final t = entry.$2;
      for (final sc in t.superClass) {
        visit(_qualify(sc, pkg.prefix));
      }
      for (final prop in t.properties) {
        final targetRef = prop.replaces ?? prop.redefines;
        if (targetRef != null) {
          final attrName = targetRef.split('#').last.split(':').last;
          final idx = list.indexWhere((e) => _localPropName(e.$3) == attrName);
          if (idx != -1) {
            if (prop.replaces != null) {
              list.removeAt(idx);
              list.add((pkg, t, prop));
            } else {
              list[idx] = (pkg, t, prop);
            }
            continue;
          }
        }
        list.add((pkg, t, prop));
      }
    }

    visit(qName);
    return list;
  }

  String _localPropName(_RawProp p) {
    final idx = p.name.indexOf(':');
    return idx == -1 ? p.name : p.name.substring(idx + 1);
  }

  /// Expands all non-trait target types for a trait (following traits-on-traits
  /// such as `camunda:JobPriorized -> camunda:AsyncCapable -> bpmn:Activity`).
  Set<String> resolveTraitTargets(String traitQName) {
    final targets = <String>{};
    final visited = <String>{};

    void expand(String currentQName) {
      if (visited.contains(currentQName)) return;
      visited.add(currentQName);
      final entry = typeByQName[currentQName];
      if (entry == null) return;
      final pkg = entry.$1;
      final t = entry.$2;
      for (final ext in t.extendsTypes) {
        final targetQName = _qualify(ext, pkg.prefix);
        final targetEntry = typeByQName[targetQName];
        if (targetEntry == null) continue;
        if (targetEntry.$2.extendsTypes.isNotEmpty) {
          expand(targetQName);
        } else {
          targets.add(targetQName);
        }
      }
    }

    expand(traitQName);
    return targets;
  }
}

String _generateDescriptorsFile(List<_RawPackage> packages) {
  final buf = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln('// Source: packages/coim_bpmn_moddle/descriptors/*.json')
    ..writeln()
    ..writeln("import '../moddle/descriptor.dart';")
    ..writeln();

  for (final pkg in packages) {
    final varName = '${pkg.prefix}PackageDescriptor';
    buf.writeln('const ModdlePackageDescriptor $varName = '
        'ModdlePackageDescriptor(');
    buf.writeln('  name: ${_stringLiteral(pkg.name)},');
    buf.writeln('  prefix: ${_stringLiteral(pkg.prefix)},');
    buf.writeln('  uri: ${_stringLiteral(pkg.uri)},');
    if (pkg.xmlTagAlias != null || pkg.xmlTypePrefix != null) {
      buf.writeln('  xml: ModdleXmlPackageOptions(');
      if (pkg.xmlTagAlias != null) {
        buf.writeln('    tagAlias: ${_stringLiteral(pkg.xmlTagAlias!)},');
      }
      if (pkg.xmlTypePrefix != null) {
        buf.writeln('    typePrefix: ${_stringLiteral(pkg.xmlTypePrefix!)},');
      }
      buf.writeln('  ),');
    }
    if (pkg.enumerations.isNotEmpty) {
      buf.writeln('  enumerations: <ModdleEnumDescriptor>[');
      for (final e in pkg.enumerations) {
        buf.writeln('    ModdleEnumDescriptor(');
        buf.writeln('      name: ${_stringLiteral(e.name)},');
        buf.writeln('      literalValues: <ModdleEnumLiteral>[');
        for (final lit in e.literals) {
          buf.writeln('        ModdleEnumLiteral(name: ${_stringLiteral(lit)}),');
        }
        buf.writeln('      ],');
        buf.writeln('    ),');
      }
      buf.writeln('  ],');
    }
    if (pkg.types.isNotEmpty) {
      buf.writeln('  types: <ModdleTypeDescriptor>[');
      for (final t in pkg.types) {
        buf.writeln('    ModdleTypeDescriptor(');
        buf.writeln('      name: ${_stringLiteral(t.name)},');
        if (t.isAbstract) {
          buf.writeln('      isAbstract: true,');
        }
        if (t.superClass.isNotEmpty) {
          buf.writeln(
            '      superClass: <String>[${t.superClass.map(_stringLiteral).join(', ')}],',
          );
        }
        if (t.extendsTypes.isNotEmpty) {
          buf.writeln(
            '      extendsTypes: <String>[${t.extendsTypes.map(_stringLiteral).join(', ')}],',
          );
        }
        if (t.meta.isNotEmpty) {
          buf.writeln('      meta: ${_emitMetaMap(t.meta)},');
        }
        if (t.properties.isNotEmpty) {
          buf.writeln('      properties: <ModdlePropertyDescriptor>[');
          for (final prop in t.properties) {
            buf.writeln('        ModdlePropertyDescriptor(');
            buf.writeln('          name: ${_stringLiteral(prop.name)},');
            buf.writeln('          type: ${_stringLiteral(prop.type)},');
            if (prop.isAttr) buf.writeln('          isAttr: true,');
            if (prop.isMany) buf.writeln('          isMany: true,');
            if (prop.isReference) buf.writeln('          isReference: true,');
            if (prop.isBody) buf.writeln('          isBody: true,');
            if (prop.isId) buf.writeln('          isId: true,');
            if (prop.isVirtual) buf.writeln('          isVirtual: true,');
            if (prop.defaultValue != null) {
              buf.writeln(
                '          defaultValue: ${_literalValue(prop.defaultValue)},',
              );
            }
            if (prop.redefines != null) {
              buf.writeln(
                '          redefines: ${_stringLiteral(prop.redefines!)},',
              );
            }
            if (prop.replaces != null) {
              buf.writeln(
                '          replaces: ${_stringLiteral(prop.replaces!)},',
              );
            }
            if (prop.xmlSerialize != null) {
              buf.writeln(
                '          xml: ModdleXmlPropertyOptions(serialize: ${_stringLiteral(prop.xmlSerialize!)}),',
              );
            }
            buf.writeln('        ),');
          }
          buf.writeln('      ],');
        }
        buf.writeln('    ),');
      }
      buf.writeln('  ],');
    }
    buf.writeln(');');
    buf.writeln();
  }

  buf.writeln('const List<ModdlePackageDescriptor> defaultBpmnPackages = '
      '<ModdlePackageDescriptor>[');
  for (final pkg in packages) {
    if (_defaultPackagePrefixes.contains(pkg.prefix)) {
      buf.writeln('  ${pkg.prefix}PackageDescriptor,');
    }
  }
  buf.writeln('];');
  buf.writeln();

  buf.writeln('const List<ModdlePackageDescriptor> allBuiltInBpmnPackages = '
      '<ModdlePackageDescriptor>[');
  for (final pkg in packages) {
    buf.writeln('  ${pkg.prefix}PackageDescriptor,');
  }
  buf.writeln('];');

  return buf.toString();
}

String _emitMetaMap(Map<String, dynamic> meta) {
  final keys = meta.keys.toList()..sort();
  final parts = <String>[];
  for (final k in keys) {
    final v = meta[k];
    if (v is List) {
      final items = v.map((e) => _stringLiteral(e.toString())).join(', ');
      parts.add('${_stringLiteral(k)}: <String>[$items]');
    } else {
      parts.add('${_stringLiteral(k)}: ${_literalValue(v)}');
    }
  }
  return '<String, Object?>{${parts.join(', ')}}';
}

String _generatePackageTypesFile(_RawPackage pkg, _CodegenModel model) {
  final imports = <String>{
    "import '../moddle/descriptor.dart';",
    "import '../moddle/moddle.dart';",
    "import '../moddle/moddle_element.dart';",
  };

  for (final other in model.packages) {
    if (other.prefix != pkg.prefix) {
      imports.add("import '${other.prefix}_types.g.dart';");
    }
  }

  final buf = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln('// Package: ${pkg.name} (${pkg.prefix})')
    ..writeln('// ignore_for_file: unused_import')
    ..writeln();
  for (final imp in imports.toList()..sort()) {
    buf.writeln(imp);
  }
  buf.writeln();

  // Enums
  for (final e in pkg.enumerations) {
    final enumName = _dartEnumName(pkg.prefix, e.name);
    buf.writeln('enum $enumName {');
    for (var i = 0; i < e.literals.length; i++) {
      final lit = e.literals[i];
      final sep = i == e.literals.length - 1 ? ';' : ',';
      buf.writeln('  ${_safeEnumValueName(lit)}(${_stringLiteral(lit)})$sep');
    }
    buf.writeln();
    buf.writeln('  const $enumName(this.xmlValue);');
    buf.writeln('  final String xmlValue;');
    buf.writeln();
    buf.writeln('  static $enumName? fromXml(String? value) {');
    buf.writeln('    if (value == null) return null;');
    buf.writeln('    for (final v in values) {');
    buf.writeln('      if (v.xmlValue == value) return v;');
    buf.writeln('    }');
    buf.writeln('    return null;');
    buf.writeln('  }');
    buf.writeln('}');
    buf.writeln();
  }

  // Types (abstract interfaces and concrete classes)
  for (final t in pkg.types) {
    if (t.extendsTypes.isNotEmpty) {
      _emitTraitExtensions(buf, pkg, t, model);
      continue;
    }

    final className = _dartTypeClassName(pkg.prefix, t.name);
    final qName = '${pkg.prefix}:${t.name}';
    final superInterfaces = <String>[];
    for (final sc in t.superClass) {
      if (sc == 'Element') continue;
      final qualified = model._qualify(sc, pkg.prefix);
      final entry = model.typeByQName[qualified];
      if (entry != null) {
        superInterfaces.add(_dartTypeClassName(entry.$1.prefix, entry.$2.name));
      }
    }

    // Collect all properties declared by implemented super-interfaces so
    // concrete classes always satisfy every super-interface member (even when
    // redefined with a narrower name like di:Diagram#rootElement -> plane).
    final inheritedInterfaceProps = <String>{};
    for (final sc in t.superClass) {
      if (sc == 'Element') continue;
      final scQName = model._qualify(sc, pkg.prefix);
      for (final p in model.effectiveProperties(scQName)) {
        inheritedInterfaceProps.add(_safeFieldName(model._localPropName(p.$3)));
      }
    }

    if (t.isAbstract) {
      final implClause = superInterfaces.isNotEmpty
          ? ' implements ${superInterfaces.join(', ')}'
          : ' implements ModdleElement';
      buf.writeln('abstract interface class $className$implClause {');
      for (final prop in t.properties) {
        final fieldName = _safeFieldName(model._localPropName(prop));
        _emitPropertyAccessors(
          buf,
          pkg.prefix,
          prop,
          model,
          abstractOnly: true,
          addOverride: inheritedInterfaceProps.contains(fieldName),
        );
      }
      buf.writeln('}');
      buf.writeln();
    } else {
      final implClause = superInterfaces.isNotEmpty
          ? ' implements ${superInterfaces.join(', ')}'
          : '';
      buf.writeln('class $className extends ModdleElement$implClause {');
      buf.writeln('  $className({');
      buf.writeln('    required super.moddleModel,');
      buf.writeln('    required super.moddleDescriptor,');
      buf.writeln('    super.initialValues,');
      buf.writeln('  });');
      buf.writeln();

      final effProps = model.effectiveProperties(qName);
      final seenFields = <String>{};
      for (final entry in effProps) {
        final propPkgPrefix = entry.$1.prefix;
        final prop = entry.$3;
        final local = model._localPropName(prop);
        final fieldName = _safeFieldName(local);
        if (!seenFields.add(fieldName)) continue;
        _emitPropertyAccessors(
          buf,
          propPkgPrefix,
          prop,
          model,
          abstractOnly: false,
          addOverride: inheritedInterfaceProps.contains(fieldName),
        );
      }
      // Emit forwarding accessors for any super-interface property that was
      // redefined with a different name in a subclass (e.g. di:Diagram#rootElement).
      for (final sc in t.superClass) {
        if (sc == 'Element') continue;
        final scQName = model._qualify(sc, pkg.prefix);
        for (final entry in model.effectiveProperties(scQName)) {
          final prop = entry.$3;
          final local = model._localPropName(prop);
          final fieldName = _safeFieldName(local);
          if (!seenFields.add(fieldName)) continue;
          _emitPropertyAccessors(
            buf,
            entry.$1.prefix,
            prop,
            model,
            abstractOnly: false,
            addOverride: true,
          );
        }
      }
      buf.writeln('}');
      buf.writeln();
    }
  }

  return buf.toString();
}

void _emitTraitExtensions(
  StringBuffer buf,
  _RawPackage pkg,
  _RawType trait,
  _CodegenModel model,
) {
  if (trait.properties.isEmpty) return;
  final traitQName = '${pkg.prefix}:${trait.name}';
  final targets = model.resolveTraitTargets(traitQName).toList()..sort();
  var idx = 0;
  for (final targetQName in targets) {
    final targetEntry = model.typeByQName[targetQName];
    if (targetEntry == null) continue;
    final targetDartType =
        _dartTypeClassName(targetEntry.$1.prefix, targetEntry.$2.name);
    final extSuffix = targets.length == 1 ? '' : '${idx++}';
    final extName =
        '${_dartTypeClassName(pkg.prefix, trait.name)}On$targetDartType$extSuffix';
    buf.writeln('extension $extName on $targetDartType {');
    for (final prop in trait.properties) {
      _emitPropertyAccessors(
        buf,
        pkg.prefix,
        prop,
        model,
        abstractOnly: false,
        prefixedWith: pkg.prefix,
      );
    }
    buf.writeln('}');
    buf.writeln();
  }
}

void _emitPropertyAccessors(
  StringBuffer buf,
  String ownerPrefix,
  _RawProp prop,
  _CodegenModel model, {
  required bool abstractOnly,
  bool addOverride = false,
  String? prefixedWith,
}) {
  final rawLocal = prop.name.contains(':')
      ? prop.name.substring(prop.name.indexOf(':') + 1)
      : prop.name;
  final storageKey = prefixedWith != null ? '$prefixedWith:$rawLocal' : rawLocal;
  final fieldName = prefixedWith != null
      ? _safePrefixedFieldName(prefixedWith, prop.name)
      : _safeFieldName(rawLocal);
  final dartBaseType = model.resolveDartReturnType(prop.type, ownerPrefix);
  final isEnum = model.isEnumType(prop.type, ownerPrefix);
  final ov = addOverride ? '  @override\n' : '';

  if (prop.isMany) {
    if (isEnum) {
      if (abstractOnly) {
        buf.write(ov);
        buf.writeln('  List<String> get $fieldName;');
        buf.write(ov);
        buf.writeln('  set $fieldName(List<String> value);');
      } else {
        buf.write(ov);
        buf.writeln(
          '  List<String> get $fieldName => '
          '(get(${_stringLiteral(storageKey)}) as List<Object?>).cast<String>();',
        );
        buf.write(ov);
        buf.writeln(
          '  set $fieldName(List<String> value) => '
          'set(${_stringLiteral(storageKey)}, List<Object?>.of(value));',
        );
      }
    } else {
      if (abstractOnly) {
        buf.write(ov);
        buf.writeln('  List<$dartBaseType> get $fieldName;');
        buf.write(ov);
        buf.writeln('  set $fieldName(List<$dartBaseType> value);');
      } else {
        buf.write(ov);
        buf.writeln(
          '  List<$dartBaseType> get $fieldName => '
          '(get(${_stringLiteral(storageKey)}) as List<Object?>).cast<$dartBaseType>();',
        );
        buf.write(ov);
        buf.writeln(
          '  set $fieldName(List<$dartBaseType> value) => '
          'set(${_stringLiteral(storageKey)}, List<Object?>.of(value));',
        );
      }
    }
    return;
  }

  if (isEnum) {
    if (abstractOnly) {
      buf.write(ov);
      buf.writeln('  $dartBaseType? get $fieldName;');
      buf.write(ov);
      buf.writeln('  set $fieldName($dartBaseType? value);');
    } else {
      buf.write(ov);
      buf.writeln(
        '  $dartBaseType? get $fieldName => '
        '$dartBaseType.fromXml(get(${_stringLiteral(storageKey)}) as String?);',
      );
      buf.write(ov);
      buf.writeln(
        '  set $fieldName($dartBaseType? value) => '
        'set(${_stringLiteral(storageKey)}, value?.xmlValue);',
      );
    }
    return;
  }

  if (abstractOnly) {
    buf.write(ov);
    buf.writeln('  $dartBaseType? get $fieldName;');
    buf.write(ov);
    buf.writeln('  set $fieldName($dartBaseType? value);');
  } else {
    buf.write(ov);
    if (dartBaseType == 'double') {
      buf.writeln(
        '  double? get $fieldName => '
        '(get(${_stringLiteral(storageKey)}) as num?)?.toDouble();',
      );
    } else {
      buf.writeln(
        '  $dartBaseType? get $fieldName => '
        'get(${_stringLiteral(storageKey)}) as $dartBaseType?;',
      );
    }
    buf.write(ov);
    buf.writeln(
      '  set $fieldName($dartBaseType? value) => '
      'set(${_stringLiteral(storageKey)}, value);',
    );
  }
}

String _generateFactoryRegistryFile(
  List<_RawPackage> packages,
  _CodegenModel model,
) {
  final usedPrefixes = <String>{
    for (final pkg in packages)
      if (pkg.types.any((t) => !t.isAbstract && t.extendsTypes.isEmpty))
        pkg.prefix,
  };
  final sortedPrefixes = usedPrefixes.toList()..sort();
  final buf = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln()
    ..writeln("import '../moddle/moddle.dart';");
  for (final prefix in sortedPrefixes) {
    buf.writeln("import '${prefix}_types.g.dart';");
  }
  buf.writeln();
  buf.writeln(
    'final Map<String, ModdleElementFactory> builtInModdleFactories = '
    '<String, ModdleElementFactory>{',
  );
  for (final pkg in packages) {
    for (final t in pkg.types) {
      if (t.isAbstract || t.extendsTypes.isNotEmpty) continue;
      final qName = '${pkg.prefix}:${t.name}';
      final className = _dartTypeClassName(pkg.prefix, t.name);
      buf.writeln(
        '  ${_stringLiteral(qName)}: (model, descriptor, attrs) => '
        '$className(moddleModel: model, moddleDescriptor: descriptor, initialValues: attrs),',
      );
    }
  }
  buf.writeln('};');
  return buf.toString();
}
