import 'generated/bpmn_types.g.dart';
import 'generated/descriptors.g.dart';
import 'generated/factory_registry.g.dart';
import 'moddle/descriptor.dart';
import 'moddle/moddle.dart';
import 'moddle/moddle_element.dart';
import 'xml/diagnostics.dart';
import 'xml/xml_reader.dart';
import 'xml/xml_security.dart';
import 'xml/xml_writer.dart';

/// Result of running structural/semantic validation on a [BpmnDefinitions]
/// model tree.
final class BpmnSemanticValidationResult {
  const BpmnSemanticValidationResult({
    required this.diagnostics,
  });

  final List<BpmnXmlDiagnostic> diagnostics;

  bool get isValid => diagnostics.every(
        (d) => d.severity != BpmnDiagnosticSeverity.error,
      );
}

/// Native Dart BPMN 2.0.2 metamodel and XML serialization engine.
///
/// Mirrors `bpmn-js` / `bpmn-moddle`'s default package set (`bpmn`, `bpmndi`,
/// `dc`, `di`, `bioc`, `color`) while allowing Camunda 7, Camunda 8 / Zeebe,
/// and custom vendor packages to be registered dynamically.
class BpmnModdle extends Moddle {
  /// Creates a [BpmnModdle] instance with the 6 core BPMN/DI/Color packages
  /// plus optional [additionalPackages] and [factories].
  BpmnModdle({
    Iterable<ModdlePackageDescriptor> additionalPackages =
        const <ModdlePackageDescriptor>[],
    Map<String, ModdleElementFactory>? factories,
    super.nsMap,
    super.ids,
  }) : super(
          <ModdlePackageDescriptor>[
            ...defaultBpmnPackages,
            ...additionalPackages,
          ],
          factories: <String, ModdleElementFactory>{
            ...builtInModdleFactories,
            ...?factories,
          },
        );

  /// Creates a [BpmnModdle] instance with Camunda 7 extension descriptors.
  factory BpmnModdle.withCamunda({
    Iterable<ModdlePackageDescriptor> additionalPackages =
        const <ModdlePackageDescriptor>[],
    Map<String, ModdleElementFactory>? factories,
    Map<String, String>? nsMap,
  }) {
    return BpmnModdle(
      additionalPackages: <ModdlePackageDescriptor>[
        camundaPackageDescriptor,
        ...additionalPackages,
      ],
      factories: factories,
      nsMap: nsMap,
    );
  }

  /// Creates a [BpmnModdle] instance with Camunda 8 / Zeebe descriptors.
  factory BpmnModdle.withZeebe({
    Iterable<ModdlePackageDescriptor> additionalPackages =
        const <ModdlePackageDescriptor>[],
    Map<String, ModdleElementFactory>? factories,
    Map<String, String>? nsMap,
  }) {
    return BpmnModdle(
      additionalPackages: <ModdlePackageDescriptor>[
        zeebePackageDescriptor,
        ...additionalPackages,
      ],
      factories: factories,
      nsMap: nsMap,
    );
  }

  /// Parses [xml] synchronously into a BPMN Moddle element tree.
  BpmnParseResult fromXmlSync(
    String xml, {
    String rootType = 'bpmn:Definitions',
    bool lax = true,
    XmlSecurityOptions security = const XmlSecurityOptions(),
  }) {
    final reader = ModdleXmlReader(
      model: this,
      lax: lax,
      security: security,
    );
    return reader.fromXml(xml, rootType: rootType);
  }

  /// Parses [xml] into a BPMN Moddle element tree.
  Future<BpmnParseResult> fromXml(
    String xml, {
    String rootType = 'bpmn:Definitions',
    bool lax = true,
    XmlSecurityOptions security = const XmlSecurityOptions(),
  }) async {
    return fromXmlSync(
      xml,
      rootType: rootType,
      lax: lax,
      security: security,
    );
  }

  /// Serializes [rootElement] synchronously to BPMN 2.0 XML.
  BpmnSerializeResult toXmlSync(
    ModdleElement rootElement, {
    bool format = false,
    bool preamble = true,
  }) {
    final writer = ModdleXmlWriter(
      format: format,
      preamble: preamble,
    );
    return writer.toXml(rootElement);
  }

  /// Serializes [rootElement] to BPMN 2.0 XML.
  Future<BpmnSerializeResult> toXml(
    ModdleElement rootElement, {
    bool format = false,
    bool preamble = true,
  }) async {
    return toXmlSync(
      rootElement,
      format: format,
      preamble: preamble,
    );
  }

  static final RegExp _validXmlIdPattern = RegExp(
    r'^([a-z][\w.-]*:)?[a-z_][\w.-]*$',
    caseSensitive: false,
  );

  /// Performs basic metamodel integrity checks (ID uniqueness and reference
  /// consistency) across a [BpmnDefinitions] tree.
  BpmnSemanticValidationResult validateSemantics(BpmnDefinitions definitions) {
    final diagnostics = <BpmnXmlDiagnostic>[];
    final seenIds = <String, ModdleElement>{};
    final allElements = <ModdleElement>{};

    void visit(ModdleElement el) {
      if (!allElements.add(el)) return;
      final idProp = el.moddleDescriptor.idProperty;
      if (idProp != null) {
        final rawId = el.get(idProp.name);
        if (rawId is String && rawId.isNotEmpty) {
          if (!_validXmlIdPattern.hasMatch(rawId)) {
            diagnostics.add(
              BpmnXmlDiagnostic(
                severity: BpmnDiagnosticSeverity.error,
                code: 'INVALID_ID',
                message: 'Illegal XML ID <$rawId>.',
                element: el,
                elementId: rawId,
                property: idProp.name,
              ),
            );
          } else if (seenIds.containsKey(rawId)) {
            diagnostics.add(
              BpmnXmlDiagnostic(
                severity: BpmnDiagnosticSeverity.error,
                code: 'DUPLICATE_ID',
                message: 'Duplicate element ID <$rawId>.',
                element: el,
                elementId: rawId,
                property: idProp.name,
              ),
            );
          } else {
            seenIds[rawId] = el;
          }
        }
      }

      if (el is ModdleAnyElement) {
        for (final child in el.genericChildren) {
          visit(child);
        }
      }

      for (final prop in el.moddleDescriptor.properties) {
        if (prop.isVirtual || !el.hasProperty(prop.name)) continue;
        final val = el.get(prop.name);
        if (val == null) continue;
        if (prop.isReference) continue;
        if (val is ModdleElement) {
          visit(val);
        } else if (val is List<Object?>) {
          for (final item in val) {
            if (item is ModdleElement) {
              visit(item);
            }
          }
        }
      }
    }

    visit(definitions);

    // Check reference targets belong to document
    for (final el in allElements) {
      for (final prop in el.moddleDescriptor.properties) {
        if (prop.isVirtual || !prop.isReference || !el.hasProperty(prop.name)) {
          continue;
        }
        final val = el.get(prop.name);
        final targets = val is List<Object?> ? val : <Object?>[val];
        for (final t in targets) {
          if (t is ModdleElement && !allElements.contains(t)) {
            final targetId = t.moddleDescriptor.idProperty != null
                ? t.get(t.moddleDescriptor.idProperty!.name)?.toString()
                : null;
            diagnostics.add(
              BpmnXmlDiagnostic(
                severity: BpmnDiagnosticSeverity.warning,
                code: 'DANGLING_REFERENCE',
                message: 'Referenced element <${targetId ?? t}> '
                    'is not contained in definitions.',
                element: el,
                property: prop.name,
                value: targetId,
              ),
            );
          }
        }
      }
    }

    return BpmnSemanticValidationResult(
      diagnostics: List<BpmnXmlDiagnostic>.unmodifiable(diagnostics),
    );
  }
}
