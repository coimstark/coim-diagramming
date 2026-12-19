import 'dart:convert';

import '../model/dmn_model.dart';

/// Deterministic JSON codec for [DmnDefinitions].
final class DmnJsonCodec {
  const DmnJsonCodec();

  String encode(DmnDefinitions defs, {bool pretty = true}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(defs.toJson())
      : jsonEncode(defs.toJson());

  DmnDefinitions decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Expected a JSON object for DmnDefinitions.');
    }
    return DmnDefinitions.fromJson(decoded.cast<String, Object?>());
  }
}
