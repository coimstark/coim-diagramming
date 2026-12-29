import '../../../json_document.dart';
import '../model/uml_model.dart';

/// JSON codec for [UmlModel], identified by `"format": "coim-uml/1.0"`.
final class UmlJsonCodec {
  const UmlJsonCodec();

  static const String formatId = 'coim-uml/1.0';

  String encode(UmlModel model, {bool pretty = true}) =>
      encodeJsonDocument(formatId, model.toJson(), pretty: pretty);

  UmlModel decode(String source) =>
      UmlModel.fromJson(decodeJsonDocument(formatId, source));
}
