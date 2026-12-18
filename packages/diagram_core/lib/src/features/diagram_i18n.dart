import '../core/event_bus.dart';

/// Translation function signature replacing `{key}` placeholders in [template]
/// using values from [replacements] (matching `diagram-js/lib/i18n/translate`).
typedef DiagramTranslator = String Function(
  String template, [
  Map<String, Object?>? replacements,
]);

/// Default template interpolator substituting `{key}` tokens.
String defaultDiagramTranslate(
  String template, [
  Map<String, Object?>? replacements,
]) {
  if (replacements == null || replacements.isEmpty) {
    return template;
  }
  return template.replaceAllMapped(_placeholderPattern, (match) {
    final key = match.group(1)!;
    if (replacements.containsKey(key)) {
      return '${replacements[key] ?? ''}';
    }
    return match.group(0)!;
  });
}

final RegExp _placeholderPattern = RegExp(r'\{([^}]+)\}');

/// Native pure-Dart localization/translation service matching
/// `diagram-js/lib/i18n/I18N.js`.
class DiagramI18n {
  DiagramI18n(
    this._eventBus, {
    DiagramTranslator? translator,
  }) : _translator = translator ?? defaultDiagramTranslate;

  final EventBus _eventBus;
  DiagramTranslator _translator;

  DiagramTranslator get translator => _translator;

  /// Replaces the active [translator] and fires `'i18n.changed'`.
  void setTranslator(DiagramTranslator translator) {
    _translator = translator;
    changed();
  }

  /// Notifies subscribers that localized strings have changed (`i18n.changed`).
  void changed() {
    _eventBus.fire('i18n.changed');
  }

  /// Translates [template] using the active translator and [replacements].
  String translate(
    String template, [
    Map<String, Object?>? replacements,
  ]) {
    return _translator(template, replacements);
  }

  String call(
    String template, [
    Map<String, Object?>? replacements,
  ]) =>
      translate(template, replacements);
}
