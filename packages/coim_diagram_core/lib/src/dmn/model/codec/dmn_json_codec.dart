import '../../../json_document.dart';
import '../model/dmn_model.dart';

/// JSON codec for [DmnDefinitions], identified by `"format": "coim-dmn/1.0"`.
final class DmnJsonCodec {
  const DmnJsonCodec();

  static const String formatId = 'coim-dmn/1.0';

  String encode(DmnDefinitions definitions, {bool pretty = true}) =>
      encodeJsonDocument(formatId, definitions.toJson(), pretty: pretty);

  DmnDefinitions decode(String source) =>
      DmnDefinitions.fromJson(decodeJsonDocument(formatId, source));
}
