import 'dart:convert';

import '../model/flowchart_model.dart';

final class FlowchartJsonCodec {
  const FlowchartJsonCodec();

  String encode(FlowchartDocument doc, {bool pretty = true}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(doc.toJson())
      : jsonEncode(doc.toJson());

  FlowchartDocument decode(String source) {
    final map = jsonDecode(source);
    if (map is! Map<String, Object?>) {
      throw const FormatException('Expected JSON object for flowchart.');
    }
    return FlowchartDocument.fromJson(map);
  }
}
