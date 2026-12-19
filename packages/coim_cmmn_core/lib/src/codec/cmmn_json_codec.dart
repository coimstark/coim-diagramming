import 'dart:convert';

import '../model/cmmn_model.dart';

/// Lossless JSON codec for [CmmnDefinitions].
final class CmmnJsonCodec {
  const CmmnJsonCodec();

  String encode(CmmnDefinitions definitions, {bool pretty = true}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(definitions.toJson())
      : jsonEncode(definitions.toJson());

  CmmnDefinitions decode(String source) {
    final map = jsonDecode(source);
    if (map is! Map<String, Object?>) {
      throw const FormatException('Expected JSON object for CMMN definitions.');
    }
    return CmmnDefinitions.fromJson(map);
  }
}
