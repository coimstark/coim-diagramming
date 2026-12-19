import 'dart:convert';

import '../model/workflow_model.dart';

final class WorkflowJsonCodec {
  const WorkflowJsonCodec();
  String encode(WorkflowDocument doc, {bool pretty = true}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(doc.toJson())
      : jsonEncode(doc.toJson());
  WorkflowDocument decode(String source) {
    final m = jsonDecode(source);
    if (m is! Map<String, Object?>) throw const FormatException('Expected JSON object for workflow.');
    return WorkflowDocument.fromJson(m);
  }
}
