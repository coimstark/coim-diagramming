import 'dart:convert';

/// Encodes a Coim JSON document. Every document starts with a `format` key
/// such as `coim-dmn/1.0`.
String encodeJsonDocument(
  String format,
  Map<String, Object?> body, {
  required bool pretty,
}) {
  final payload = <String, Object?>{'format': format, ...body};
  return pretty
      ? const JsonEncoder.withIndent('  ').convert(payload)
      : jsonEncode(payload);
}

/// Decodes a Coim JSON document and requires exactly the expected [format].
Map<String, Object?> decodeJsonDocument(String format, String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, Object?>) {
    throw FormatException('Expected a JSON object with "format": "$format".');
  }
  if (decoded['format'] != format) {
    throw FormatException(
      'Unsupported document format ${jsonEncode(decoded['format'])}; '
      'expected "$format".',
    );
  }
  return decoded;
}
