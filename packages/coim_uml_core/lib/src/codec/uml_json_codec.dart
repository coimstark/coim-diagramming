import 'dart:convert';

import '../model/uml_model.dart';

/// Lossless JSON codec for [UmlModel] preserving all 14 diagram types and
/// shared semantic references.
final class UmlJsonCodec {
  const UmlJsonCodec();

  String encode(UmlModel model, {bool pretty = true}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(model.toJson())
      : jsonEncode(model.toJson());

  UmlModel decode(String source) {
    final map = jsonDecode(source);
    if (map is! Map<String, Object?>) {
      throw const FormatException('Expected JSON object for UML model.');
    }
    return UmlModel.fromJson(map);
  }
}
