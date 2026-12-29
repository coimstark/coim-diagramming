import '../../../json_document.dart';
import '../model/workflow_model.dart';

/// JSON codec for [WorkflowDocument], identified by `"format": "coim-workflow/1.0"`.
final class WorkflowJsonCodec {
  const WorkflowJsonCodec();

  static const String formatId = 'coim-workflow/1.0';

  String encode(WorkflowDocument document, {bool pretty = true}) =>
      encodeJsonDocument(formatId, document.toJson(), pretty: pretty);

  WorkflowDocument decode(String source) =>
      WorkflowDocument.fromJson(decodeJsonDocument(formatId, source));
}
