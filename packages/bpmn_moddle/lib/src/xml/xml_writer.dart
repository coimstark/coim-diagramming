import '../moddle/descriptor.dart';
import '../moddle/moddle.dart';
import '../moddle/moddle_element.dart';
import '../moddle/ns.dart';
import '../moddle/types.dart';
import 'diagnostics.dart';
import 'xml_reader.dart';

const String _xmlPreamble = '<?xml version="1.0" encoding="UTF-8"?>\n';

final RegExp _escapeAttrChars = RegExp(r'''<|>|'|"|&|\r|\n''');
final RegExp _escapeBodyChars = RegExp(r'<|>|&');

const Map<String, String> _escapeAttrMap = <String, String>{
  '\r': '#13',
  '\n': '#10',
  '"': '#34',
  "'": '#39',
  '<': '#60',
  '>': '#62',
  '&': '#38',
};

const Map<String, String> _escapeBodyMap = <String, String>{
  '<': 'lt',
  '>': 'gt',
  '&': 'amp',
};

String _escapeAttr(String s) {
  return s.replaceAllMapped(
    _escapeAttrChars,
    (m) => '&${_escapeAttrMap[m.group(0)!]};',
  );
}

String _escapeBody(String s) {
  return s.replaceAllMapped(
    _escapeBodyChars,
    (m) => '&${_escapeBodyMap[m.group(0)!]};',
  );
}

String _lowerFirst(String s) =>
    s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

String _nameToAlias(String name, ModdlePackageDescriptor? pkg) {
  if (hasLowerCaseAlias(pkg)) {
    return _lowerFirst(name);
  }
  return name;
}

final class _XmlNs {
  const _XmlNs({
    this.prefix,
    this.uri,
    this.localName,
  });

  final String? prefix;
  final String? uri;
  final String? localName;

  String get key => prefix != null ? '${uri ?? ''}|$prefix' : (uri ?? '');

  String formatQName() {
    final p = prefix;
    final l = localName ?? '';
    return (p != null && p.isNotEmpty) ? '$p:$l' : l;
  }

  _XmlNs copyWith({String? prefix, String? uri, String? localName}) {
    return _XmlNs(
      prefix: prefix ?? this.prefix,
      uri: uri ?? this.uri,
      localName: localName ?? this.localName,
    );
  }
}

final class _Namespaces {
  _Namespaces(this.parent)
      : defaultPrefixMap =
            parent?.defaultPrefixMap ?? const <String, String>{};

  final _Namespaces? parent;
  Map<String, String> defaultPrefixMap;

  final Map<String, String> prefixMap = <String, String>{};
  final Map<String, _XmlNs> uriMap = <String, _XmlNs>{};
  final Map<String, _XmlNs> used = <String, _XmlNs>{};
  final List<_XmlNs> wellknown = <_XmlNs>[];
  final List<_XmlNs> custom = <_XmlNs>[];

  String? defaultUriByPrefix(String? prefix) =>
      defaultPrefixMap[prefix ?? ''];

  T? resolve<T>(T? Function(_Namespaces scope) fn) {
    _Namespaces? scope = this;
    while (scope != null) {
      final result = fn(scope);
      if (result != null) return result;
      scope = scope.parent;
    }
    return null;
  }

  void eachScope(void Function(_Namespaces scope) fn) {
    _Namespaces? scope = this;
    while (scope != null) {
      fn(scope);
      scope = scope.parent;
    }
  }

  _XmlNs? byUri(String uri) => resolve((s) => s.uriMap[uri]);

  void add(_XmlNs ns, {required bool isWellknown}) {
    final uri = ns.uri;
    if (uri != null) {
      uriMap[uri] = ns;
    }
    if (isWellknown) {
      wellknown.add(ns);
    } else {
      custom.add(ns);
    }
    mapPrefix(ns.prefix, uri);
  }

  String? uriByPrefix(String? prefix) {
    final key = (prefix != null && prefix.isNotEmpty) ? prefix : 'xmlns';
    return resolve((s) => s.prefixMap[key]);
  }

  void mapPrefix(String? prefix, String? uri) {
    if (uri == null) return;
    final key = (prefix != null && prefix.isNotEmpty) ? prefix : 'xmlns';
    prefixMap[key] = uri;
  }

  void logUsed(_XmlNs ns) {
    final uri = ns.uri;
    if (uri == null) return;
    final resolved = byUri(uri) ?? ns;
    eachScope((scope) {
      scope.used[ns.key] = resolved;
    });
  }

  List<_XmlNs> getUsed() {
    final all = <_XmlNs>[...wellknown, ...custom];
    return all.where((ns) => used.containsKey(ns.key)).toList();
  }
}

final class _FormattingWriter {
  _FormattingWriter({required this.format});

  final bool format;
  final StringBuffer _buffer = StringBuffer();
  int _depth = 0;
  static final List<String> _indents = <String>[''];

  String get output => _buffer.toString();

  _FormattingWriter append(String s) {
    _buffer.write(s);
    return this;
  }

  _FormattingWriter appendNewLine() {
    if (format) _buffer.write('\n');
    return this;
  }

  _FormattingWriter appendIndent() {
    if (format && _depth > 0) {
      while (_indents.length <= _depth) {
        _indents.add('${_indents.last}  ');
      }
      _buffer.write(_indents[_depth]);
    }
    return this;
  }

  _FormattingWriter indent() {
    _depth++;
    return this;
  }

  _FormattingWriter unindent() {
    if (_depth > 0) _depth--;
    return this;
  }
}

abstract class _SerializableNode {
  void serializeTo(_FormattingWriter writer);
}

final class _ReferenceSerializer implements _SerializableNode {
  _ReferenceSerializer(this.tagName, this.target);

  final String tagName;
  final ModdleElement target;

  @override
  void serializeTo(_FormattingWriter writer) {
    final idProp = target.moddleDescriptor.idProperty;
    final targetId =
        idProp != null ? target.get(idProp.name)?.toString() ?? '' : '';
    writer
      ..appendIndent()
      ..append('<$tagName>${_escapeBody(targetId)}</$tagName>')
      ..appendNewLine();
  }
}

class _BodySerializer implements _SerializableNode {
  _BodySerializer(this.value, {required this.escape});

  final String value;
  final bool escape;

  void serializeValue(_FormattingWriter writer) {
    writer.append(escape ? _escapeBody(value) : value);
  }

  @override
  void serializeTo(_FormattingWriter writer) {
    serializeValue(writer);
  }
}

final class _ValueSerializer extends _BodySerializer {
  _ValueSerializer(this.tagName, super.value, {required super.escape});

  final String tagName;

  @override
  void serializeTo(_FormattingWriter writer) {
    writer
      ..appendIndent()
      ..append('<$tagName>');
    serializeValue(writer);
    writer
      ..append('</$tagName>')
      ..appendNewLine();
  }
}

final class _SerializedAttr {
  const _SerializedAttr({required this.name, required this.value});

  final _XmlNs name;
  final String value;
}

final class _DeferredChild {
  const _DeferredChild({required this.create, this.element});

  final _SerializableNode Function() create;
  final ModdleElement? element;
}

class _ElementSerializer implements _SerializableNode {
  _ElementSerializer({this.parent, this.propertyDescriptor})
      : context = parent?.context;

  final _ElementSerializer? parent;
  final EffectivePropertyDescriptor? propertyDescriptor;
  List<BpmnXmlDiagnostic>? context;

  final List<_SerializableNode> body = <_SerializableNode>[];
  final List<_SerializedAttr> attrs = <_SerializedAttr>[];

  ModdleElement? element;
  late _XmlNs ns;
  late String tagName;
  List<_SerializedAttr> _otherAttrs = const <_SerializedAttr>[];

  _Namespaces? _namespaces;
  _Namespaces? _parentNamespaces;
  bool _parentNamespacesResolved = false;

  _Namespaces getNamespaces({bool local = false}) {
    var current = _namespaces;
    if (current == null) {
      final parentNs = _getParentNamespaces();
      if (local || parentNs == null) {
        current = _namespaces = _Namespaces(parentNs);
      } else {
        current = parentNs;
      }
    }
    return current;
  }

  _Namespaces? _getParentNamespaces() {
    if (_parentNamespacesResolved) return _parentNamespaces;
    _Namespaces? scope;
    var ancestor = parent;
    while (ancestor != null) {
      if (ancestor._namespaces != null) {
        scope = ancestor._namespaces;
        break;
      }
      if (ancestor._parentNamespacesResolved) {
        scope = ancestor._parentNamespaces;
        break;
      }
      ancestor = ancestor.parent;
    }
    _parentNamespacesResolved = true;
    return _parentNamespaces = scope;
  }

  List<_DeferredChild> enter(ModdleElement el) {
    element = el;
    final descriptor = el.moddleDescriptor;
    final isGeneric = descriptor.isGeneric;

    _otherAttrs = parseNsAttributes(el);

    if (propertyDescriptor != null) {
      ns = _nsPropertyTagName(propertyDescriptor!.ns);
    } else {
      ns = _nsTagName(
        descriptor,
        uri: el is ModdleAnyElement ? el.namespaceUri : null,
      );
    }

    tagName = _addTagName(ns);

    if (isGeneric && el is ModdleAnyElement) {
      return _collectGenericContainments(el);
    }

    final props = _getSerializableProperties(el);
    _parseAttributes(el, props.where((p) => p.isAttr));
    return _collectContainments(el, props.where((p) => !p.isAttr));
  }

  void exit() {
    final el = element;
    if (el != null) {
      _parseGenericAttributes(el, _otherAttrs);
    }
  }

  _XmlNs _nsTagName(EffectiveTypeDescriptor descriptor, {String? uri}) {
    final effective = logNamespaceUsed(
      _XmlNs(
        prefix: descriptor.ns.prefix,
        uri: uri,
        localName: descriptor.ns.localName,
      ),
    );
    final localName = descriptor.isGeneric
        ? descriptor.ns.localName
        : _nameToAlias(descriptor.ns.localName, descriptor.pkg);
    return _XmlNs(
      prefix: effective.prefix,
      uri: effective.uri,
      localName: localName,
    );
  }

  _XmlNs _nsPropertyTagName(NsName propNs) {
    final effective = logNamespaceUsed(
      _XmlNs(prefix: propNs.prefix, localName: propNs.localName),
    );
    return _XmlNs(
      prefix: effective.prefix,
      uri: effective.uri,
      localName: propNs.localName,
    );
  }

  bool isLocalNs(_XmlNs candidate) => candidate.uri == ns.uri;

  _XmlNs _nsAttributeName({
    required String rawName,
    NsName? parsedNs,
    bool inherited = false,
  }) {
    final nameNs = parsedNs ?? parseNameNs(rawName);
    if (inherited) {
      return _XmlNs(localName: nameNs.localName);
    }
    final effective = logNamespaceUsed(
      _XmlNs(prefix: nameNs.prefix, localName: nameNs.localName),
    );
    getNamespaces().logUsed(effective);
    if (isLocalNs(effective)) {
      return _XmlNs(localName: nameNs.localName);
    }
    return effective.copyWith(localName: nameNs.localName);
  }

  List<_SerializedAttr> parseNsAttributes(ModdleElement el) {
    final result = <_SerializedAttr>[];
    el.extensionAttrs.forEach((name, value) {
      if (value == null || name.startsWith(r'$')) return;
      final strValue = formatSimpleValue(value);
      final nonNs = _parseNsAttribute(el, name, strValue);
      if (nonNs != null) {
        result.add(nonNs);
      }
    });
    return result;
  }

  _SerializedAttr? _parseNsAttribute(
    ModdleElement el,
    String name,
    String value,
  ) {
    final model = el.moddleModel;
    final nameNs = parseNameNs(name);
    _XmlNs? parsedNs;

    if (nameNs.prefix == 'xmlns') {
      parsedNs = _XmlNs(prefix: nameNs.localName, uri: value);
    } else if (nameNs.prefix.isEmpty && nameNs.localName == 'xmlns') {
      parsedNs = _XmlNs(uri: value);
    }

    if (parsedNs == null) {
      return _SerializedAttr(
        name: _XmlNs(prefix: nameNs.prefix, localName: nameNs.localName),
        value: value,
      );
    }

    if (model.getPackage(value) != null) {
      logNamespace(parsedNs, isWellknown: true, local: true);
    } else {
      final actual = logNamespaceUsed(parsedNs, local: true);
      getNamespaces().logUsed(actual);
    }
    return null;
  }

  _XmlNs logNamespace(
    _XmlNs candidate, {
    required bool isWellknown,
    bool local = false,
  }) {
    final namespaces = getNamespaces(local: local);
    final uri = candidate.uri!;
    final existing = namespaces.byUri(uri);
    if (existing == null || local) {
      namespaces.add(candidate, isWellknown: isWellknown);
    }
    namespaces.mapPrefix(candidate.prefix, uri);
    return candidate;
  }

  _XmlNs logNamespaceUsed(_XmlNs candidate, {bool local = false}) {
    final namespaces = getNamespaces(local: local);
    final prefix = candidate.prefix;
    var uri = candidate.uri;

    if ((prefix == null || prefix.isEmpty) && (uri == null || uri.isEmpty)) {
      return _XmlNs(localName: candidate.localName);
    }

    final wellknownUri = namespaces.defaultUriByPrefix(prefix);
    uri = uri ?? wellknownUri ?? namespaces.uriByPrefix(prefix);
    if (uri == null) {
      throw StateError('no namespace uri given for prefix <$prefix>');
    }

    var resolved = namespaces.byUri(uri);
    if (resolved == null && (prefix == null || prefix.isEmpty)) {
      resolved = logNamespace(
        _XmlNs(uri: uri),
        isWellknown: wellknownUri == uri,
        local: true,
      );
    }
    if (resolved == null) {
      var newPrefix = prefix ?? 'ns';
      var idx = 1;
      while (namespaces.uriByPrefix(newPrefix) != null) {
        newPrefix = '${prefix ?? 'ns'}_${idx++}';
      }
      resolved = logNamespace(
        _XmlNs(prefix: newPrefix, uri: uri),
        isWellknown: wellknownUri == uri,
      );
    }
    if (prefix != null && prefix.isNotEmpty) {
      namespaces.mapPrefix(prefix, uri);
    }
    return resolved;
  }

  String _addTagName(_XmlNs nsTag) {
    final actual = logNamespaceUsed(nsTag);
    getNamespaces().logUsed(actual);
    return nsTag.formatQName();
  }

  void _addAttribute(_XmlNs name, String value) {
    final escaped = _escapeAttr(value);
    final entry = _SerializedAttr(name: name, value: escaped);
    if (attrs.isEmpty) {
      attrs.add(entry);
      return;
    }
    var idx = -1;
    for (var i = 0; i < attrs.length; i++) {
      final a = attrs[i].name;
      if (a.localName == name.localName &&
          a.uri == name.uri &&
          a.prefix == name.prefix) {
        idx = i;
        break;
      }
    }
    if (idx != -1) {
      attrs[idx] = entry;
    } else {
      attrs.add(entry);
    }
  }

  void _parseAttributes(
    ModdleElement el,
    Iterable<EffectivePropertyDescriptor> attrProps,
  ) {
    for (final p in attrProps) {
      final raw = el.get(p.name);
      if (raw == null) continue;
      late final String valueStr;
      if (p.isReference) {
        if (!p.isMany) {
          if (raw is! ModdleElement) continue;
          final target = raw;
          final idProp = target.moddleDescriptor.idProperty;
          valueStr =
              idProp != null ? target.get(idProp.name)?.toString() ?? '' : '';
        } else {
          final items = raw as List<Object?>;
          final ids = <String>[];
          for (final item in items) {
            if (item is ModdleElement) {
              final idProp = item.moddleDescriptor.idProperty;
              final idVal = idProp != null
                  ? item.get(idProp.name)?.toString()
                  : null;
              if (idVal != null) ids.add(idVal);
            }
          }
          valueStr = ids.join(' ');
        }
      } else {
        valueStr = formatSimpleValue(raw);
      }

      _addAttribute(
        _nsAttributeName(
          rawName: p.ns.name,
          parsedNs: p.ns,
          inherited: p.inherited,
        ),
        valueStr,
      );
    }
  }

  void _parseGenericAttributes(
    ModdleElement el,
    List<_SerializedAttr> genericAttrs,
  ) {
    for (final attr in genericAttrs) {
      final rawName = attr.name.formatQName();
      try {
        _addAttribute(
          _nsAttributeName(rawName: rawName),
          attr.value,
        );
      } catch (err) {
        context?.add(
          BpmnXmlDiagnostic(
            severity: BpmnDiagnosticSeverity.warning,
            code: 'MISSING_NAMESPACE',
            message: 'missing namespace information for '
                '<$rawName=${attr.value}>',
            element: el,
            property: rawName,
            value: attr.value,
            cause: err,
          ),
        );
      }
    }
  }

  List<_DeferredChild> _collectGenericContainments(ModdleAnyElement el) {
    final children = <_DeferredChild>[];
    final text = el.bodyText;
    if (text != null && text.isNotEmpty) {
      children.add(
        _DeferredChild(
          create: () => _BodySerializer(
            text,
            escape: text.contains(_escapeBodyChars),
          ),
        ),
      );
    }
    for (final child in el.genericChildren) {
      children.add(
        _DeferredChild(
          create: () => _ElementSerializer(parent: this),
          element: child,
        ),
      );
    }
    return children;
  }

  List<_DeferredChild> _collectContainments(
    ModdleElement el,
    Iterable<EffectivePropertyDescriptor> containedProps,
  ) {
    final children = <_DeferredChild>[];
    for (final p in containedProps) {
      final raw = el.get(p.name);
      if (raw == null) continue;
      final values = p.isMany ? (raw as List<Object?>) : <Object?>[raw];

      if (p.isBody) {
        if (values.isNotEmpty && values.first != null) {
          final strVal = formatSimpleValue(values.first!);
          children.add(
            _DeferredChild(
              create: () => _BodySerializer(
                strVal,
                escape: p.type == 'String' && strVal.contains(_escapeBodyChars),
              ),
            ),
          );
        }
      } else if (isSimpleType(p.type)) {
        for (final v in values) {
          if (v == null) continue;
          final strVal = formatSimpleValue(v);
          final childTag = _addTagName(_nsPropertyTagName(p.ns));
          children.add(
            _DeferredChild(
              create: () => _ValueSerializer(
                childTag,
                strVal,
                escape: p.type == 'String' && strVal.contains(_escapeBodyChars),
              ),
            ),
          );
        }
      } else if (p.isReference) {
        for (final v in values) {
          if (v is ModdleElement) {
            final childTag = _addTagName(_nsPropertyTagName(p.ns));
            children.add(
              _DeferredChild(
                create: () => _ReferenceSerializer(childTag, v),
              ),
            );
          }
        }
      } else {
        final serialization = getSerialization(p);
        for (final v in values) {
          if (v is ModdleElement) {
            children.add(
              _DeferredChild(
                create: () {
                  if (serialization != null) {
                    if (serialization == serializeProperty) {
                      return _ElementSerializer(
                        parent: this,
                        propertyDescriptor: p,
                      );
                    }
                    return _TypeSerializer(
                      parent: this,
                      propertyDescriptor: p,
                      serialization: serialization,
                    );
                  }
                  return _ElementSerializer(parent: this);
                },
                element: v,
              ),
            );
          }
        }
      }
    }
    return children;
  }

  List<EffectivePropertyDescriptor> _getSerializableProperties(
    ModdleElement el,
  ) {
    final result = <EffectivePropertyDescriptor>[];
    for (final p in el.moddleDescriptor.properties) {
      if (p.isVirtual) continue;
      if (!el.hasProperty(p.name)) continue;
      final value = el.get(p.name);
      if (value == null) continue;
      if (value == p.defaultValue) continue;
      if (p.isMany && (value as List<Object?>).isEmpty) continue;
      result.add(p);
    }
    return result;
  }

  void _serializeAttributes(_FormattingWriter writer) {
    final allAttrs = <_SerializedAttr>[];
    final localNs = _namespaces;
    if (localNs != null) {
      for (final usedNs in localNs.getUsed()) {
        if (usedNs.prefix == 'xml') continue;
        final attrName = (usedNs.prefix != null && usedNs.prefix!.isNotEmpty)
            ? 'xmlns:${usedNs.prefix}'
            : 'xmlns';
        allAttrs.add(
          _SerializedAttr(
            name: _XmlNs(localName: attrName),
            value: _escapeAttr(usedNs.uri ?? ''),
          ),
        );
      }
    }
    allAttrs.addAll(attrs);

    for (final a in allAttrs) {
      writer
        ..append(' ')
        ..append(a.name.formatQName())
        ..append('="')
        ..append(a.value)
        ..append('"');
    }
  }

  @override
  void serializeTo(_FormattingWriter writer) {
    _serializeTree(this, writer);
  }
}

final class _TypeSerializer extends _ElementSerializer {
  _TypeSerializer({
    super.parent,
    super.propertyDescriptor,
    required this.serialization,
  });

  final String serialization;
  _XmlNs? _typeNs;

  @override
  List<_SerializedAttr> parseNsAttributes(ModdleElement el) {
    final filtered = super
        .parseNsAttributes(el)
        .where((a) => a.name.formatQName() != serialization)
        .toList();

    final desc = el.moddleDescriptor;
    if (desc.name == propertyDescriptor?.type) {
      return filtered;
    }

    final resolvedTypeNs = _typeNs = _nsTagName(desc);
    getNamespaces().logUsed(resolvedTypeNs);

    final pkg = resolvedTypeNs.uri != null
        ? el.moddleModel.getPackage(resolvedTypeNs.uri!)
        : null;
    final typePrefix = pkg?.typePrefix ?? '';
    final prefixPart = (resolvedTypeNs.prefix != null &&
            resolvedTypeNs.prefix!.isNotEmpty)
        ? '${resolvedTypeNs.prefix}:'
        : '';

    _addAttribute(
      _nsAttributeName(rawName: serialization),
      '$prefixPart$typePrefix${desc.ns.localName}',
    );
    return filtered;
  }

  @override
  bool isLocalNs(_XmlNs candidate) =>
      candidate.uri == (_typeNs ?? ns).uri;
}

final class _BuildFrame {
  _BuildFrame({required this.serializer, required this.children});

  final _ElementSerializer serializer;
  final List<_DeferredChild> children;
  int index = 0;
}

final class _SerializeFrame {
  _SerializeFrame({required this.serializer});

  final _ElementSerializer serializer;
  int index = 0;
  bool opened = false;
  bool indent = false;
}

void _buildTree(_ElementSerializer rootSerializer, ModdleElement rootElement) {
  final stack = <_BuildFrame>[
    _BuildFrame(
      serializer: rootSerializer,
      children: rootSerializer.enter(rootElement),
    ),
  ];

  while (stack.isNotEmpty) {
    final frame = stack.last;
    if (frame.index >= frame.children.length) {
      frame.serializer.exit();
      stack.removeLast();
      continue;
    }

    final child = frame.children[frame.index++];
    final childSerializer = child.create();
    frame.serializer.body.add(childSerializer);

    if (child.element != null && childSerializer is _ElementSerializer) {
      stack.add(
        _BuildFrame(
          serializer: childSerializer,
          children: childSerializer.enter(child.element!),
        ),
      );
    }
  }
}

void _serializeTree(_ElementSerializer root, _FormattingWriter writer) {
  final stack = <_SerializeFrame>[_SerializeFrame(serializer: root)];

  while (stack.isNotEmpty) {
    final frame = stack.last;
    final serializer = frame.serializer;

    if (!frame.opened) {
      final firstBody = serializer.body.firstOrNull;
      frame.indent = firstBody != null && firstBody.runtimeType != _BodySerializer;

      writer
        ..appendIndent()
        ..append('<${serializer.tagName}');
      serializer._serializeAttributes(writer);
      writer.append(firstBody != null ? '>' : ' />');

      frame.opened = true;
      if (firstBody == null) {
        writer.appendNewLine();
        stack.removeLast();
        continue;
      }
      if (frame.indent) {
        writer
          ..appendNewLine()
          ..indent();
      }
    }

    if (frame.index < serializer.body.length) {
      final child = serializer.body[frame.index++];
      if (child is _ElementSerializer) {
        stack.add(_SerializeFrame(serializer: child));
      } else {
        child.serializeTo(writer);
      }
      continue;
    }

    if (frame.indent) {
      writer
        ..unindent()
        ..appendIndent();
    }

    writer
      ..append('</${serializer.tagName}>')
      ..appendNewLine();
    stack.removeLast();
  }
}

/// XML writer compatible with `moddle-xml/lib/write.js`.
final class ModdleXmlWriter {
  const ModdleXmlWriter({
    this.format = false,
    this.preamble = true,
  });

  final bool format;
  final bool preamble;

  BpmnSerializeResult toXml(ModdleElement tree) {
    final formattingWriter = _FormattingWriter(format: format);
    final warnings = <BpmnXmlDiagnostic>[];
    final rootSerializer = _ElementSerializer()..context = warnings;

    if (preamble) {
      formattingWriter.append(_xmlPreamble);
    }

    final model = tree.moddleModel;
    rootSerializer.getNamespaces().defaultPrefixMap = _defaultPrefixMap(model);

    _buildTree(rootSerializer, tree);
    rootSerializer.serializeTo(formattingWriter);

    return BpmnSerializeResult(
      xml: formattingWriter.output,
      warnings: List<BpmnXmlDiagnostic>.unmodifiable(warnings),
    );
  }

  Map<String, String> _defaultPrefixMap(Moddle model) {
    final map = <String, String>{...defaultNamespaceMap};
    model.nsMap.forEach((uri, prefix) {
      map[prefix] = uri;
    });
    for (final pkg in model.getPackages()) {
      map[pkg.prefix] = pkg.uri;
    }
    return map;
  }
}
