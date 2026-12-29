import '../../../json_document.dart';
import '../model/flowchart_model.dart';

/// JSON codec for [FlowchartDocument], identified by `"format": "coim-flowchart/1.0"`.
final class FlowchartJsonCodec {
  const FlowchartJsonCodec();

  static const String formatId = 'coim-flowchart/1.0';

  String encode(FlowchartDocument document, {bool pretty = true}) =>
      encodeJsonDocument(formatId, document.toJson(), pretty: pretty);

  FlowchartDocument decode(String source) =>
      FlowchartDocument.fromJson(decodeJsonDocument(formatId, source));
}
