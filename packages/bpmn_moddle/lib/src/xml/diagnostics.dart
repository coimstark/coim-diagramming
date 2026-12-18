import '../moddle/moddle_element.dart';

/// Diagnostic severity emitted during XML parsing, serialization, or
/// metamodel validation.
enum BpmnDiagnosticSeverity {
  warning,
  error,
}

/// Structured diagnostic produced by [BpmnModdle].
final class BpmnXmlDiagnostic {
  const BpmnXmlDiagnostic({
    required this.severity,
    required this.code,
    required this.message,
    this.element,
    this.elementId,
    this.property,
    this.value,
    this.line,
    this.column,
    this.cause,
  });

  final BpmnDiagnosticSeverity severity;
  final String code;
  final String message;
  final ModdleElement? element;
  final String? elementId;
  final String? property;
  final Object? value;
  final int? line;
  final int? column;
  final Object? cause;

  @override
  String toString() {
    final loc = line != null ? ' (line $line, col ${column ?? 0})' : '';
    return '[$code$loc] $message';
  }
}

/// Recorded ID reference awaiting second-pass resolution during XML parsing.
final class BpmnReference {
  BpmnReference({
    required this.property,
    required this.id,
    this.element,
  });

  ModdleElement? element;
  final String property;
  String id;
}

/// Result of parsing BPMN XML into a Moddle element tree.
final class BpmnParseResult {
  const BpmnParseResult({
    required this.rootElement,
    required this.elementsById,
    required this.references,
    required this.warnings,
  });

  final ModdleElement rootElement;
  final Map<String, ModdleElement> elementsById;
  final List<BpmnReference> references;
  final List<BpmnXmlDiagnostic> warnings;
}

/// Result of serializing a Moddle element tree to BPMN XML.
final class BpmnSerializeResult {
  const BpmnSerializeResult({
    required this.xml,
    required this.warnings,
  });

  final String xml;
  final List<BpmnXmlDiagnostic> warnings;
}

/// Exception thrown when XML parsing fails fatally or in strict (`lax: false`)
/// mode.
final class BpmnXmlParseException implements Exception {
  const BpmnXmlParseException(
    this.message, {
    this.warnings = const <BpmnXmlDiagnostic>[],
    this.line,
    this.column,
  });

  final String message;
  final List<BpmnXmlDiagnostic> warnings;
  final int? line;
  final int? column;

  @override
  String toString() => 'BpmnXmlParseException: $message';
}
