import 'package:xml/xml.dart' show XmlException, XmlParserException;
import 'package:xml/xml_events.dart';

import '../moddle/descriptor.dart';
import '../moddle/moddle.dart';
import '../moddle/moddle_element.dart';
import '../moddle/ns.dart';
import '../moddle/types.dart';
import 'diagnostics.dart';
import 'xml_security.dart';

/// Common serialization constants matching `moddle-xml/lib/common.js`.
const String serializeProperty = 'property';

String? getSerialization(EffectivePropertyDescriptor prop) =>
    prop.xml?.serialize;

String? getSerializationType(EffectivePropertyDescriptor prop) {
  final type = getSerialization(prop);
  return type != serializeProperty ? type : null;
}

bool hasLowerCaseAlias(ModdlePackageDescriptor? pkg) =>
    pkg?.hasLowerCaseAlias ?? false;

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String _aliasToName(NsName aliasNs, ModdlePackageDescriptor? pkg) {
  if (!hasLowerCaseAlias(pkg)) {
    return aliasNs.name;
  }
  return '${aliasNs.prefix}:${_capitalize(aliasNs.localName)}';
}

String _prefixedToName(NsName nameNs, ModdlePackageDescriptor? pkg) {
  final typePrefix = pkg?.typePrefix;
  if (typePrefix != null &&
      typePrefix.isNotEmpty &&
      nameNs.localName.startsWith(typePrefix)) {
    return '${nameNs.prefix}:${nameNs.localName.substring(typePrefix.length)}';
  }
  return nameNs.name;
}

final RegExp _wsSplitPattern = RegExp(r'\s+');

String _normalizeTypeName(
  String rawName,
  Map<String, String> nodeNs,
  Moddle model,
) {
  final colon = rawName.indexOf(':');
  final String normalized;
  if (colon == -1) {
    final canonicalPrefix = nodeNs['xmlns'] ?? '';
    normalized = canonicalPrefix.isNotEmpty
        ? '$canonicalPrefix:$rawName'
        : rawName;
  } else {
    final prefix = rawName.substring(0, colon);
    final local = rawName.substring(colon + 1);
    final mappedPrefix = nodeNs[prefix] ?? prefix;
    normalized = mappedPrefix.isNotEmpty ? '$mappedPrefix:$local' : local;
  }
  final normalizedNs = parseNameNs(normalized);
  final pkg = model.getPackage(normalizedNs.prefix);
  return _prefixedToName(normalizedNs, pkg);
}

final RegExp _validXmlIdPattern = RegExp(
  r'^([a-z][\w.-]*:)?[a-z_][\w.-]*$',
  caseSensitive: false,
);

final class _XmlNode {
  _XmlNode({
    required this.name,
    required this.originalName,
    required this.attributes,
    required this.ns,
  });

  final String name;
  final String originalName;
  final Map<String, String> attributes;
  final Map<String, String> ns;
}

final class _NsScope {
  _NsScope({this.parent, Map<String, String>? prefixToUri})
      : prefixToUri = prefixToUri ?? <String, String>{};

  final _NsScope? parent;
  final Map<String, String> prefixToUri;
  Map<String, String>? _cachedNodeNs;
  int _cachedUnknownCount = -1;

  String? lookupUri(String prefixKey) {
    _NsScope? current = this;
    while (current != null) {
      final uri = current.prefixToUri[prefixKey];
      if (uri != null) return uri;
      current = current.parent;
    }
    return null;
  }

  Map<String, String> buildNodeNsMap(
    Map<String, String> uriToCanonicalPrefix, {
    Map<String, String> unknownDefaultPrefixes = const <String, String>{},
  }) {
    final cached = _cachedNodeNs;
    if (cached != null && _cachedUnknownCount == unknownDefaultPrefixes.length) {
      return cached;
    }
    final result = <String, String>{};
    final scopes = <_NsScope>[];
    _NsScope? current = this;
    while (current != null) {
      if (current.prefixToUri.isNotEmpty) {
        scopes.add(current);
      }
      current = current.parent;
    }
    for (final scope in scopes.reversed) {
      scope.prefixToUri.forEach((prefixKey, uri) {
        final canonical =
            uriToCanonicalPrefix[uri] ?? unknownDefaultPrefixes[uri];
        if (prefixKey == 'xmlns') {
          result['xmlns'] = canonical ?? '';
          result[r'$uri'] = uri;
          if (canonical != null && canonical.isNotEmpty) {
            result['$canonical\$uri'] = uri;
          }
        } else {
          result[prefixKey] = canonical ?? prefixKey;
          result['$prefixKey\$uri'] = uri;
          if (canonical != null) {
            result['$canonical\$uri'] = uri;
          }
        }
      });
    }
    _cachedNodeNs = result;
    _cachedUnknownCount = unknownDefaultPrefixes.length;
    return result;
  }
}

final class _LazyLineColResolver {
  _LazyLineColResolver(this._xml);

  final String _xml;
  List<int>? _lineStarts;

  (int, int) resolve(int? offset) {
    if (offset == null || offset < 0) return (1, 1);
    final starts = _lineStarts ??= _buildLineStarts();
    final clamped = offset > _xml.length ? _xml.length : offset;
    var lo = 0;
    var hi = starts.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (starts[mid] <= clamped) {
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    final lineIdx = hi < 0 ? 0 : hi;
    return (lineIdx + 1, (clamped - starts[lineIdx]) + 1);
  }

  List<int> _buildLineStarts() {
    final starts = <int>[0];
    final len = _xml.length;
    for (var i = 0; i < len; i++) {
      if (_xml.codeUnitAt(i) == 10) {
        starts.add(i + 1);
      }
    }
    return starts;
  }
}

final class _ParseContext {
  _ParseContext({required this.lax, required this.lineCol});

  final bool lax;
  final _LazyLineColResolver lineCol;
  final Map<String, ModdleElement> elementsById = <String, ModdleElement>{};
  final List<BpmnReference> references = <BpmnReference>[];
  final List<BpmnXmlDiagnostic> warnings = <BpmnXmlDiagnostic>[];

  void addReference(BpmnReference ref) {
    references.add(ref);
  }

  void addElement(ModdleElement element, {int? startOffset}) {
    final idProp = element.moddleDescriptor.idProperty;
    if (idProp == null) return;

    final rawId = element.get(idProp.name);
    if (rawId is String && rawId.isNotEmpty) {
      if (!_validXmlIdPattern.hasMatch(rawId)) {
        final (line, column) = lineCol.resolve(startOffset);
        throw BpmnXmlParseException(
          'illegal ID <$rawId>',
          line: line,
          column: column,
        );
      }
      if (elementsById.containsKey(rawId)) {
        final (line, column) = lineCol.resolve(startOffset);
        throw BpmnXmlParseException(
          'duplicate ID <$rawId>',
          line: line,
          column: column,
        );
      }
      elementsById[rawId] = element;
    }
  }

  void addWarning(BpmnXmlDiagnostic warning) {
    warnings.add(warning);
  }
}

abstract class _BaseHandler {
  ModdleElement? get element => null;
  _BaseHandler handleNode(_XmlNode node, {int? startOffset});
  void handleText(String text) {}
  void handleEnd() {}
}

final class _NoopHandler extends _BaseHandler {
  @override
  _BaseHandler handleNode(_XmlNode node, {int? startOffset}) => this;
}

abstract class _BodyHandler extends _BaseHandler {
  final StringBuffer _bodyBuffer = StringBuffer();
  bool _hasBody = false;

  String? get body => _hasBody ? _bodyBuffer.toString() : null;

  @override
  void handleText(String text) {
    _hasBody = true;
    _bodyBuffer.write(text);
  }
}

final class _ReferenceHandler extends _BodyHandler {
  _ReferenceHandler(this.property);

  final EffectivePropertyDescriptor property;
  BpmnReference? reference;

  @override
  _BaseHandler handleNode(_XmlNode node, {int? startOffset}) {
    if (reference != null) {
      throw const BpmnXmlParseException('expected no sub nodes');
    }
    reference = BpmnReference(property: property.ns.name, id: '');
    return this;
  }

  @override
  void handleEnd() {
    if (reference != null) {
      reference!.id = body ?? '';
    }
  }
}

final class _ValueHandler extends _BodyHandler {
  _ValueHandler(this.propertyDesc, this._element);

  final EffectivePropertyDescriptor propertyDesc;
  final ModdleElement _element;

  @override
  _BaseHandler handleNode(_XmlNode node, {int? startOffset}) => this;

  @override
  void handleEnd() {
    final raw = body ?? '';
    final coerced = coerceType(propertyDesc.type, raw);
    if (propertyDesc.isMany) {
      final list = _element.get(propertyDesc.name) as List<Object?>;
      list.add(coerced);
    } else {
      _element.set(propertyDesc.name, coerced);
    }
  }
}

final class _PropertyMatch {
  const _PropertyMatch(this.property, {this.effectiveType});

  final EffectivePropertyDescriptor property;
  final String? effectiveType;
}

class _ElementHandler extends _BodyHandler {
  _ElementHandler(this.model, this.typeName, this.context)
      : descriptor = model.getTypeDescriptor(typeName);

  final Moddle model;
  final String typeName;
  final EffectiveTypeDescriptor descriptor;
  final _ParseContext context;

  ModdleElement? _element;

  @override
  ModdleElement? get element => _element;

  EffectiveTypeDescriptor get _activeDescriptor =>
      _element?.moddleDescriptor ?? descriptor;

  @override
  _BaseHandler handleNode(_XmlNode node, {int? startOffset}) {
    if (_element == null) {
      _element = createElement(node, startOffset: startOffset);
      context.addElement(_element!, startOffset: startOffset);
      return this;
    }
    return _handleChild(node, startOffset: startOffset);
  }

  @override
  void handleText(String text) {
    final el = _element;
    if (el == null) return;
    final bodyProp = el.moddleDescriptor.bodyProperty;
    if (bodyProp == null) {
      throw BpmnXmlParseException('unexpected body text <$text>');
    }
    super.handleText(text);
  }

  @override
  void handleEnd() {
    final el = _element;
    if (el == null) return;
    final bodyProp = el.moddleDescriptor.bodyProperty;
    final val = body;
    if (bodyProp != null && val != null) {
      el.set(bodyProp.name, coerceType(bodyProp.type, val));
    }
  }

  ModdleElement createElement(_XmlNode node, {int? startOffset}) {
    return createElementWithDescriptor(node, descriptor, startOffset: startOffset);
  }

  ModdleElement createElementWithDescriptor(
    _XmlNode node,
    EffectiveTypeDescriptor targetDescriptor, {
    int? startOffset,
  }) {
    final instance = model.create<ModdleElement>(targetDescriptor.name);
    node.attributes.forEach((attrName, attrValue) {
      final prop = targetDescriptor.propertiesByName[attrName];
      if (prop != null && prop.isReference) {
        if (!prop.isMany) {
          context.addReference(
            BpmnReference(
              element: instance,
              property: prop.ns.name,
              id: attrValue,
            ),
          );
        } else {
          final trimmed = attrValue.trim();
          if (trimmed.isNotEmpty) {
            final values = trimmed.split(_wsSplitPattern);
            for (final v in values) {
              if (v.isEmpty) continue;
              context.addReference(
                BpmnReference(
                  element: instance,
                  property: prop.ns.name,
                  id: v,
                ),
              );
            }
          }
        }
      } else {
        Object? finalValue = attrValue;
        var targetName = attrName;
        if (prop != null) {
          finalValue = coerceType(prop.type, attrValue);
        } else if (attrName == 'xmlns') {
          targetName = ':xmlns';
        } else {
          final propNameNs =
              parseNameNs(attrName, targetDescriptor.ns.prefix);
          if (model.getPackage(propNameNs.prefix) != null) {
            final (line, col) = context.lineCol.resolve(startOffset);
            context.addWarning(
              BpmnXmlDiagnostic(
                severity: BpmnDiagnosticSeverity.warning,
                code: 'UNKNOWN_ATTRIBUTE',
                message: 'unknown attribute <$attrName>',
                element: instance,
                property: attrName,
                value: attrValue,
                line: line,
                column: col,
              ),
            );
          }
        }
        instance.set(targetName, finalValue);
      }
    });
    return instance;
  }

  _PropertyMatch _getPropertyForNode(_XmlNode node) {
    final activeDesc = _activeDescriptor;
    final nameNs = parseNameNs(node.name);
    final property = activeDesc.propertiesByName[nameNs.name];

    if (property != null && !property.isAttr) {
      final serializationType = getSerializationType(property);
      if (serializationType != null) {
        final elementTypeName = node.attributes[serializationType];
        if (elementTypeName != null) {
          final normalizedTypeName =
              _normalizeTypeName(elementTypeName, node.ns, model);
          final elementDesc = model.getTypeDescriptor(normalizedTypeName);
          return _PropertyMatch(property, effectiveType: elementDesc.name);
        }
      }
      return _PropertyMatch(property);
    }

    final pkg = model.getPackage(nameNs.prefix);
    if (pkg != null) {
      final elementTypeName = _aliasToName(nameNs, pkg);
      final elementDesc = model.getTypeDescriptor(elementTypeName);
      for (final p in activeDesc.properties) {
        if (!p.isVirtual &&
            !p.isReference &&
            !p.isAttr &&
            elementDesc.allTypesByName.containsKey(p.type)) {
          return _PropertyMatch(p, effectiveType: elementDesc.name);
        }
      }
    } else {
      for (final p in activeDesc.properties) {
        if (!p.isReference && !p.isAttr && p.type == 'Element') {
          return _PropertyMatch(p);
        }
      }
    }

    throw BpmnXmlParseException('unrecognized element <${nameNs.name}>');
  }

  _BaseHandler _childHandlerFor(String type) {
    if (type == 'Element') {
      return _GenericElementHandler(model, context);
    }
    return _ElementHandler(model, type, context);
  }

  _BaseHandler _handleChild(_XmlNode node, {int? startOffset}) {
    final match = _getPropertyForNode(node);
    final propertyDesc = match.property;
    final effectiveType = match.effectiveType ?? propertyDesc.type;
    final currentEl = _element!;

    if (isSimpleType(effectiveType)) {
      return _ValueHandler(propertyDesc, currentEl);
    }

    if (propertyDesc.isReference) {
      final refHandler = _ReferenceHandler(propertyDesc)
        ..handleNode(node, startOffset: startOffset);
      final ref = refHandler.reference;
      if (ref != null) {
        if (propertyDesc.isMany) {
          final list = currentEl.get(propertyDesc.name) as List<Object?>;
          list.add(ref);
        } else {
          currentEl.set(propertyDesc.name, ref);
        }
        ref.element = currentEl;
        context.addReference(ref);
      }
      return refHandler;
    }

    final childHandler = _childHandlerFor(effectiveType)
      ..handleNode(node, startOffset: startOffset);
    final newElement = childHandler.element;
    if (newElement != null) {
      if (propertyDesc.isMany) {
        final list = currentEl.get(propertyDesc.name) as List<Object?>;
        list.add(newElement);
      } else {
        currentEl.set(propertyDesc.name, newElement);
      }
      newElement.moddleParent = currentEl;
    }
    return childHandler;
  }
}

final class _RootElementHandler extends _ElementHandler {
  _RootElementHandler(super.model, super.typeName, super.context);

  @override
  ModdleElement createElement(_XmlNode node, {int? startOffset}) {
    final nameNs = parseNameNs(node.name);
    final pkg = model.getPackage(nameNs.prefix);
    final actualTypeName = pkg != null ? _aliasToName(nameNs, pkg) : node.name;

    final actualDesc = model.hasTypeDescriptor(actualTypeName)
        ? model.getTypeDescriptor(actualTypeName)
        : null;
    if (actualDesc == null ||
        !actualDesc.allTypesByName.containsKey(descriptor.name)) {
      throw BpmnXmlParseException('unexpected element <${node.originalName}>');
    }

    return createElementWithDescriptor(
      node,
      actualDesc,
      startOffset: startOffset,
    );
  }
}

final class _GenericElementHandler extends _BodyHandler {
  _GenericElementHandler(this.model, this.context);

  final Moddle model;
  final _ParseContext context;
  ModdleAnyElement? _element;

  @override
  ModdleElement? get element => _element;

  @override
  _BaseHandler handleNode(_XmlNode node, {int? startOffset}) {
    if (_element == null) {
      final ns = parseNameNs(node.name);
      final uri = ns.prefix.isNotEmpty
          ? node.ns['${ns.prefix}\$uri']
          : node.ns[r'$uri'];
      final attrs = <String, Object?>{};
      node.attributes.forEach((k, v) {
        attrs[k] = v;
      });
      _element = model.createAny(node.name, uri, attrs);
      return this;
    }

    final childHandler = _GenericElementHandler(model, context)
      ..handleNode(node, startOffset: startOffset);
    final newEl = childHandler.element;
    if (newEl is ModdleAnyElement) {
      _element!.genericChildren.add(newEl);
      newEl.moddleParent = _element;
    }
    return childHandler;
  }

  @override
  void handleEnd() {
    final b = body;
    if (b != null && _element != null) {
      _element!.bodyText = b;
    }
  }
}

/// Streaming XML reader compatible with `moddle-xml/lib/read.js`.
final class ModdleXmlReader {
  ModdleXmlReader({
    required this.model,
    this.lax = true,
    this.security = const XmlSecurityOptions(),
  });

  final Moddle model;
  final bool lax;
  final XmlSecurityOptions security;

  BpmnParseResult fromXml(
    String xml, {
    String rootType = 'bpmn:Definitions',
  }) {
    validateXmlSecurityPreScan(xml, security);

    final lineCol = _LazyLineColResolver(xml);
    final context = _ParseContext(lax: lax, lineCol: lineCol);
    final rootHandler = _RootElementHandler(model, rootType, context);
    final handlerStack = <_BaseHandler>[rootHandler];
    final nsStack = <_NsScope>[_NsScope()];

    final uriToPrefix = _buildUriMap();
    final unknownDefaultPrefixes = <String, String>{};
    var unknownNsCounter = 0;
    String getOrAssignPrefix(String uri) {
      final existing = uriToPrefix[uri] ?? unknownDefaultPrefixes[uri];
      if (existing != null) return existing;
      final synthetic = 'ns${unknownNsCounter++}';
      unknownDefaultPrefixes[uri] = synthetic;
      return synthetic;
    }

    var elementCount = 0;
    var depth = 0;
    var totalTextBytes = 0;

    void accountTextBytes(String value) {
      final maxText = security.maxTextBytes;
      totalTextBytes += value.length;
      if (totalTextBytes > maxText) {
        throw BpmnXmlSecurityException(
          'XML_TEXT_LIMIT',
          'XML text/CDATA content exceeds limit ($maxText bytes).',
        );
      }
    }

    void reportIssue(
      Object err, {
      required bool allowLax,
      int? startOffset,
      String? tagLabel,
      String code = 'UNPARSABLE_CONTENT',
    }) {
      final (line, column) = lineCol.resolve(startOffset);
      final tagHint = tagLabel != null && tagLabel.isNotEmpty
          ? '$tagLabel '
          : '';
      final msg = 'unparsable content ${tagHint}detected\n\t'
          'line: $line\n\t'
          'column: $column\n\t'
          'nested error: $err';
      if (allowLax) {
        context.addWarning(
          BpmnXmlDiagnostic(
            severity: BpmnDiagnosticSeverity.warning,
            code: code,
            message: msg,
            line: line,
            column: column,
            cause: err,
          ),
        );
      } else {
        throw BpmnXmlParseException(
          msg,
          warnings: List<BpmnXmlDiagnostic>.unmodifiable(context.warnings),
          line: line,
          column: column,
        );
      }
    }

    try {
      final events = parseEvents(
        xml,
        validateNesting: true,
        validateNamespace: false,
        withLocation: true,
      );

      for (final event in events) {
        if (event is XmlDoctypeEvent) {
          if (!security.allowDtd) {
            throw const BpmnXmlSecurityException(
              'DTD_FORBIDDEN',
              'XML DOCTYPE declarations are disallowed for security.',
            );
          }
          continue;
        }

        if (event is XmlDeclarationEvent) {
          final encAttr = event.attributes
              .where((a) => a.name.toLowerCase() == 'encoding')
              .firstOrNull;
          final encoding = encAttr?.value;
          if (encoding != null && encoding.toLowerCase() != 'utf-8') {
            final (line, col) = lineCol.resolve(event.start);
            context.addWarning(
              BpmnXmlDiagnostic(
                severity: BpmnDiagnosticSeverity.warning,
                code: 'UNSUPPORTED_ENCODING',
                message: 'unsupported document encoding <$encoding>, '
                    'falling back to UTF-8',
                line: line,
                column: col,
              ),
            );
          }
          continue;
        }

        if (event is XmlStartElementEvent) {
          elementCount++;
          if (elementCount > security.maxElements) {
            throw BpmnXmlSecurityException(
              'XML_ELEMENT_LIMIT',
              'XML element count exceeds limit (${security.maxElements}).',
            );
          }
          final attrs = event.attributes;
          if (attrs.length > security.maxAttributesPerElement) {
            throw BpmnXmlSecurityException(
              'XML_ATTRIBUTE_LIMIT',
              'XML element attributes exceed limit '
                  '(${security.maxAttributesPerElement}).',
            );
          }
          depth++;
          if (depth > security.maxDepth) {
            throw BpmnXmlSecurityException(
              'XML_DEPTH_LIMIT',
              'XML nesting depth exceeds limit (${security.maxDepth}).',
            );
          }

          Map<String, String>? localNsMap;
          for (var i = 0; i < attrs.length; i++) {
            final attr = attrs[i];
            final name = attr.name;
            if (name == 'xmlns') {
              final map = localNsMap ??= <String, String>{};
              if (map.containsKey('xmlns')) {
                final (line, col) = lineCol.resolve(event.start);
                context.addWarning(
                  BpmnXmlDiagnostic(
                    severity: BpmnDiagnosticSeverity.warning,
                    code: 'DUPLICATE_ATTRIBUTE',
                    message: 'duplicate attribute <$name>',
                    line: line,
                    column: col,
                  ),
                );
              } else {
                map['xmlns'] = attr.value;
                if (!uriToPrefix.containsKey(attr.value)) {
                  getOrAssignPrefix(attr.value);
                }
              }
            } else if (name.startsWith('xmlns:')) {
              final map = localNsMap ??= <String, String>{};
              final nsKey = name.substring(6);
              if (map.containsKey(nsKey)) {
                final (line, col) = lineCol.resolve(event.start);
                context.addWarning(
                  BpmnXmlDiagnostic(
                    severity: BpmnDiagnosticSeverity.warning,
                    code: 'DUPLICATE_ATTRIBUTE',
                    message: 'duplicate attribute <$name>',
                    line: line,
                    column: col,
                  ),
                );
              } else {
                map[nsKey] = attr.value;
              }
            }
          }

          final currentScope = localNsMap != null
              ? _NsScope(parent: nsStack.last, prefixToUri: localNsMap)
              : nsStack.last;
          nsStack.add(currentScope);

          final normalizedNodeName = _normalizeElementName(
            event.name,
            currentScope,
            uriToPrefix,
            getOrAssignPrefix: getOrAssignPrefix,
          );
          final nodeNs = currentScope.buildNodeNsMap(
            uriToPrefix,
            unknownDefaultPrefixes: unknownDefaultPrefixes,
          );
          final normalizedAttrs = <String, String>{};
          final attrCount = attrs.length;
          Set<String>? seenRawLarge;
          for (var i = 0; i < attrCount; i++) {
            final attr = attrs[i];
            final rawAttrName = attr.name;
            if (attrCount > 1 &&
                rawAttrName != 'xmlns' &&
                !rawAttrName.startsWith('xmlns:')) {
              var duplicate = false;
              if (attrCount <= 16) {
                for (var j = 0; j < i; j++) {
                  if (attrs[j].name == rawAttrName) {
                    duplicate = true;
                    break;
                  }
                }
              } else {
                seenRawLarge ??= <String>{};
                duplicate = !seenRawLarge.add(rawAttrName);
              }
              if (duplicate) {
                final (line, col) = lineCol.resolve(event.start);
                context.addWarning(
                  BpmnXmlDiagnostic(
                    severity: BpmnDiagnosticSeverity.warning,
                    code: 'DUPLICATE_ATTRIBUTE',
                    message: 'duplicate attribute <$rawAttrName>',
                    line: line,
                    column: col,
                  ),
                );
                continue;
              }
            }
            final attrName = _normalizeAttrName(
              rawAttrName,
              currentScope,
              uriToPrefix,
            );
            normalizedAttrs.putIfAbsent(attrName, () => attr.value);
          }

          final xmlNode = _XmlNode(
            name: normalizedNodeName,
            originalName: event.name,
            attributes: normalizedAttrs,
            ns: nodeNs,
          );

          try {
            final nextHandler = handlerStack.last.handleNode(
              xmlNode,
              startOffset: event.start,
            );
            handlerStack.add(nextHandler);
          } catch (err) {
            if (err is BpmnXmlSecurityException) rethrow;
            reportIssue(
              err,
              allowLax: lax,
              startOffset: event.start,
              tagLabel: '<${event.name}>',
            );
            handlerStack.add(_NoopHandler());
          }

          if (event.isSelfClosing) {
            handlerStack.removeLast().handleEnd();
            nsStack.removeLast();
            depth--;
          }
          continue;
        }

        if (event is XmlEndElementEvent) {
          handlerStack.removeLast().handleEnd();
          if (nsStack.length > 1) {
            nsStack.removeLast();
          }
          depth--;
          continue;
        }

        if (event is XmlCDATAEvent) {
          accountTextBytes(event.value);
          try {
            handlerStack.last.handleText(event.value);
          } catch (err) {
            if (err is BpmnXmlSecurityException) rethrow;
            reportIssue(
              err,
              allowLax: true,
              startOffset: event.start,
            );
          }
          continue;
        }

        if (event is XmlTextEvent) {
          accountTextBytes(event.value);
          if (event.value.trim().isEmpty) continue;
          try {
            handlerStack.last.handleText(event.value);
          } catch (err) {
            if (err is BpmnXmlSecurityException) rethrow;
            reportIssue(
              err,
              allowLax: true,
              startOffset: event.start,
            );
          }
          continue;
        }
      }
    } on XmlException catch (err) {
      final line = err is XmlParserException ? err.line : null;
      final column = err is XmlParserException ? err.column : null;
      throw BpmnXmlParseException(
        err.message,
        warnings: List<BpmnXmlDiagnostic>.unmodifiable(context.warnings),
        line: line,
        column: column,
      );
    }

    _resolveReferences(context);

    final rootEl = rootHandler.element;
    if (rootEl == null) {
      throw BpmnXmlParseException(
        'failed to parse document as <$rootType>',
        warnings: List<BpmnXmlDiagnostic>.unmodifiable(context.warnings),
      );
    }

    return BpmnParseResult(
      rootElement: rootEl,
      elementsById: Map<String, ModdleElement>.unmodifiable(
        context.elementsById,
      ),
      references: List<BpmnReference>.unmodifiable(context.references),
      warnings: List<BpmnXmlDiagnostic>.unmodifiable(context.warnings),
    );
  }

  Map<String, String> _buildUriMap() {
    final map = <String, String>{};
    for (final entry in defaultNamespaceMap.entries) {
      map[entry.value] = entry.key;
    }
    for (final entry in model.nsMap.entries) {
      map[entry.key] = entry.value;
    }
    for (final pkg in model.getPackages()) {
      map[pkg.uri] = pkg.prefix;
    }
    return map;
  }

  String _normalizeElementName(
    String rawName,
    _NsScope scope,
    Map<String, String> uriToPrefix, {
    required String Function(String uri) getOrAssignPrefix,
  }) {
    final colon = rawName.indexOf(':');
    if (colon == -1) {
      final defaultUri = scope.lookupUri('xmlns');
      if (defaultUri != null) {
        final canonical = getOrAssignPrefix(defaultUri);
        if (canonical.isNotEmpty) {
          return '$canonical:$rawName';
        }
      }
      return rawName;
    }
    final prefix = rawName.substring(0, colon);
    final local = rawName.substring(colon + 1);
    final uri = scope.lookupUri(prefix);
    if (uri != null) {
      final canonical = uriToPrefix[uri];
      if (canonical != null && canonical.isNotEmpty) {
        return '$canonical:$local';
      }
    }
    return rawName;
  }

  String _normalizeAttrName(
    String rawName,
    _NsScope scope,
    Map<String, String> uriToPrefix,
  ) {
    if (rawName == 'xmlns' || rawName.startsWith('xmlns:')) {
      return rawName;
    }
    final colon = rawName.indexOf(':');
    if (colon == -1) {
      // Unprefixed attributes do not inherit default xmlns in XML.
      return rawName;
    }
    final prefix = rawName.substring(0, colon);
    final local = rawName.substring(colon + 1);
    final uri = scope.lookupUri(prefix);
    if (uri != null) {
      final canonical = uriToPrefix[uri];
      if (canonical != null && canonical.isNotEmpty) {
        return '$canonical:$local';
      }
    }
    return rawName;
  }

  void _resolveReferences(_ParseContext context) {
    final elementsById = context.elementsById;
    for (final ref in context.references) {
      final element = ref.element;
      if (element == null) continue;
      final target = elementsById[ref.id];
      final prop = element.moddleDescriptor.propertiesByName[ref.property];
      if (prop == null) continue;

      if (target == null) {
        context.addWarning(
          BpmnXmlDiagnostic(
            severity: BpmnDiagnosticSeverity.warning,
            code: 'UNRESOLVED_REFERENCE',
            message: 'unresolved reference <${ref.id}>',
            element: element,
            property: ref.property,
            value: ref.id,
          ),
        );
      }

      if (prop.isMany) {
        final collection = element.get(prop.name) as List<Object?>;
        final idx = collection.indexOf(ref);
        if (target == null) {
          if (idx != -1) {
            collection.removeAt(idx);
          }
        } else {
          if (idx != -1) {
            collection[idx] = target;
          } else {
            collection.add(target);
          }
        }
      } else {
        if (target != null) {
          element.set(prop.name, target);
        } else if (identical(element.get(prop.name), ref)) {
          element.unset(prop.name);
        }
      }
    }
  }
}
