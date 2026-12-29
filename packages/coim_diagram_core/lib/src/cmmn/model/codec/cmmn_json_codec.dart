import '../../../json_document.dart';
import '../model/cmmn_model.dart';

/// JSON codec for [CmmnDefinitions], identified by `"format": "coim-cmmn/1.0"`.
final class CmmnJsonCodec {
  const CmmnJsonCodec();

  static const String formatId = 'coim-cmmn/1.0';

  String encode(CmmnDefinitions definitions, {bool pretty = true}) =>
      encodeJsonDocument(formatId, definitions.toJson(), pretty: pretty);

  CmmnDefinitions decode(String source) =>
      CmmnDefinitions.fromJson(decodeJsonDocument(formatId, source));
}
