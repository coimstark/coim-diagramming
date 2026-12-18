import 'package:flutter/widgets.dart';

/// Native Flutter localizations for BPMN SDK widgets (replacing upstream's
/// browser-based `diagram-js/lib/i18n` translator).
class BpmnLocalizations {
  const BpmnLocalizations(
    this.locale, {
    this.overrides = const <String, String>{},
  });

  final Locale locale;
  final Map<String, String> overrides;

  /// Flutter [LocalizationsDelegate] supporting English (`en`), German (`de`),
  /// and Indonesian (`id`).
  static const LocalizationsDelegate<BpmnLocalizations> delegate =
      _BpmnLocalizationsDelegate();

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('id'),
  ];

  /// Resolves [BpmnLocalizations] from [context], falling back gracefully to
  /// English when the enclosing app did not register [delegate].
  static BpmnLocalizations of(BuildContext context) {
    return Localizations.of<BpmnLocalizations>(context, BpmnLocalizations) ??
        const BpmnLocalizations(Locale('en'));
  }

  /// Translates [key] with optional `{param}` placeholders, compatible with
  /// `diagram_core` `DiagramTranslator`.
  String translate(
    String key, [
    Map<String, Object?> params = const <String, Object?>{},
  ]) {
    var template =
        overrides[key] ??
        _localizedValues[locale.languageCode]?[key] ??
        _localizedValues['en']![key] ??
        key;
    if (params.isEmpty) return template;
    params.forEach((k, v) {
      template = template.replaceAll('{$k}', '${v ?? ''}');
    });
    return template;
  }

  // Toolbar & actions
  String get undo => translate('toolbar.undo');
  String get redo => translate('toolbar.redo');
  String get alignLeft => translate('toolbar.alignLeft');
  String get alignCenterVertical => translate('toolbar.alignCenterVertical');
  String get distributeHorizontally =>
      translate('toolbar.distributeHorizontally');
  String get autoLayout => translate('toolbar.autoLayout');
  String get validateBpmn => translate('toolbar.validateBpmn');
  String get tokenSimulation => translate('toolbar.tokenSimulation');
  String get search => translate('toolbar.search');
  String get zoomIn => translate('toolbar.zoomIn');
  String get zoomOut => translate('toolbar.zoomOut');
  String get zoomToFit => translate('toolbar.zoomToFit');
  String get toggleInspector => translate('toolbar.toggleInspector');
  String get togglePaletteLabels => translate('toolbar.togglePaletteLabels');

  // Tabs & navigation
  String get properties => translate('ui.properties');
  String get validate => translate('ui.validate');
  String get elements => translate('ui.elements');
  String get selectTool => translate('ui.selectTool');
  String get handTool => translate('ui.handTool');
  String get lassoTool => translate('ui.lassoTool');
  String get spaceTool => translate('ui.spaceTool');
  String get connectTool => translate('ui.connectTool');
  String get cancel => translate('ui.cancel');
  String get editLabel => translate('ui.editLabel');
  String get changeType => translate('ui.changeType');
  String get duplicate => translate('ui.duplicate');
  String get delete => translate('ui.delete');

  // Search & replace
  String get searchElementsHint => translate('search.elementsHint');
  String get findElementHint => translate('search.findHint');
  String get noMatchingElements => translate('search.noMatches');
  String get closeSearch => translate('search.close');
  String get changeElementTypeHint => translate('replace.hint');

  // Lint
  String get noValidationIssues => translate('lint.none');
  String get errorsOnly => translate('lint.errorsOnly');
  String get rerunValidation => translate('lint.rerun');
  String get applyFix => translate('lint.applyFix');
  String get errorBadge => translate('lint.errorBadge');
  String get warningBadge => translate('lint.warningBadge');

  // Simulation
  String get simulationTitle => translate('sim.title');
  String get triggerStart => translate('sim.triggerStart');
  String get signalNode => translate('sim.signalNode');
  String get pause => translate('sim.pause');
  String get resume => translate('sim.resume');
  String get stepOnce => translate('sim.stepOnce');
  String get resetTokens => translate('sim.resetTokens');
  String get exitSimulation => translate('sim.exit');
  String get deadlockDetected => translate('sim.deadlock');
  String get unsupportedSemanticsNotice => translate('sim.unsupported');

  // Properties
  String get noDiagramLoaded => translate('props.noDiagram');
  String multipleSelected(int count) =>
      translate('props.multipleSelected', <String, Object?>{'count': count});
  String get general => translate('props.general');
  String get documentation => translate('props.documentation');
  String get condition => translate('props.condition');
  String get eventDefinition => translate('props.eventDefinition');
  String get multiInstance => translate('props.multiInstance');
  String get appearance => translate('props.appearance');
  String get extensionAttributes => translate('props.extensionAttrs');
  String get addEntry => translate('props.addEntry');
  String get removeEntry => translate('props.removeEntry');

  // Element templates
  String get template => translate('template.title');
  String get selectTemplate => translate('template.select');
  String get changeTemplate => translate('template.change');
  String get upgradeTemplate => translate('template.upgrade');
  String get unlinkTemplate => translate('template.unlink');
  String get removeTemplate => translate('template.remove');
  String get searchTemplatesHint => translate('template.searchHint');
  String get noTemplatesAvailable => translate('template.noneAvailable');

  // Active tool hints
  String get activeCreateHint => translate('hint.create');
  String get activeConnectHint => translate('hint.connect');
  String get activeLassoHint => translate('hint.lasso');
  String get activeSpaceHint => translate('hint.space');
  String get activeHandHint => translate('hint.hand');

  static const Map<String, Map<String, String>> _localizedValues =
      <String, Map<String, String>>{
        'en': <String, String>{
          'toolbar.undo': 'Undo (Ctrl+Z)',
          'toolbar.redo': 'Redo (Ctrl+Y)',
          'toolbar.alignLeft': 'Align left',
          'toolbar.alignCenterVertical': 'Align center vertical',
          'toolbar.distributeHorizontally': 'Distribute horizontally',
          'toolbar.autoLayout': 'Auto layout diagram',
          'toolbar.validateBpmn': 'Validate BPMN',
          'toolbar.tokenSimulation': 'Token Simulation',
          'toolbar.search': 'Search (Ctrl+F)',
          'toolbar.zoomIn': 'Zoom in',
          'toolbar.zoomOut': 'Zoom out',
          'toolbar.zoomToFit': 'Zoom to fit',
          'toolbar.toggleInspector': 'Toggle Inspector',
          'toolbar.togglePaletteLabels': 'Toggle palette labels',
          'ui.properties': 'Properties',
          'ui.validate': 'Validate',
          'ui.elements': 'Elements',
          'ui.selectTool': 'Select tool',
          'ui.handTool': 'Hand / Pan tool',
          'ui.lassoTool': 'Lasso Select',
          'ui.spaceTool': 'Space Tool',
          'ui.connectTool': 'Connect',
          'ui.cancel': 'Cancel',
          'ui.editLabel': 'Edit label',
          'ui.changeType': 'Change type',
          'ui.duplicate': 'Duplicate',
          'ui.delete': 'Delete',
          'search.elementsHint': 'Search BPMN elements...',
          'search.findHint': 'Find element by name or ID...',
          'search.noMatches': 'No matching BPMN elements found.',
          'search.close': 'Close search',
          'replace.hint': 'Change element type...',
          'lint.none': 'No BPMN validation issues detected.',
          'lint.errorsOnly': 'Errors',
          'lint.rerun': 'Re-run validation',
          'lint.applyFix': 'Fix',
          'lint.errorBadge': 'ERROR',
          'lint.warningBadge': 'WARN',
          'sim.title': 'Simulation',
          'sim.triggerStart': 'Trigger Start',
          'sim.signalNode': 'Signal',
          'sim.pause': 'Pause',
          'sim.resume': 'Resume',
          'sim.stepOnce': 'Step once',
          'sim.resetTokens': 'Reset tokens',
          'sim.exit': 'Exit simulation',
          'sim.deadlock': 'Deadlock',
          'sim.unsupported': 'Partial semantics',
          'props.noDiagram': 'No diagram loaded',
          'props.multipleSelected': '{count} elements selected',
          'props.general': 'General',
          'props.documentation': 'Documentation',
          'props.condition': 'Condition',
          'props.eventDefinition': 'Event Definition',
          'props.multiInstance': 'Loop & Multi-Instance',
          'props.appearance': 'Appearance',
          'props.extensionAttrs': 'Extension Attributes',
          'props.addEntry': 'Add',
          'props.removeEntry': 'Remove',
          'template.title': 'Template',
          'template.select': 'Select template',
          'template.change': 'Change',
          'template.upgrade': 'Upgrade',
          'template.unlink': 'Unlink',
          'template.remove': 'Remove',
          'template.searchHint': 'Search element templates...',
          'template.noneAvailable': 'No matching element templates.',
          'hint.create': 'Tap canvas to place element',
          'hint.connect': 'Select target element to connect',
          'hint.lasso': 'Drag rectangle to select multiple elements',
          'hint.space': 'Drag to add or remove diagram space',
          'hint.hand': 'Drag to pan the diagram',
        },
        'de': <String, String>{
          'toolbar.undo': 'Rückgängig (Strg+Z)',
          'toolbar.redo': 'Wiederholen (Strg+Y)',
          'toolbar.alignLeft': 'Links ausrichten',
          'toolbar.alignCenterVertical': 'Vertikal zentrieren',
          'toolbar.distributeHorizontally': 'Horizontal verteilen',
          'toolbar.autoLayout': 'Automatisches Layout',
          'toolbar.validateBpmn': 'BPMN validieren',
          'toolbar.tokenSimulation': 'Token-Simulation',
          'toolbar.search': 'Suchen (Strg+F)',
          'toolbar.zoomIn': 'Vergrößern',
          'toolbar.zoomOut': 'Verkleinern',
          'toolbar.zoomToFit': 'Einpassen',
          'toolbar.toggleInspector': 'Inspektor umschalten',
          'toolbar.togglePaletteLabels': 'Palettenbeschriftung umschalten',
          'ui.properties': 'Eigenschaften',
          'ui.validate': 'Validieren',
          'ui.elements': 'Elemente',
          'ui.selectTool': 'Auswahlwerkzeug',
          'ui.handTool': 'Hand-Werkzeug',
          'ui.lassoTool': 'Lasso-Auswahl',
          'ui.spaceTool': 'Platz-Werkzeug',
          'ui.connectTool': 'Verbinden',
          'ui.cancel': 'Abbrechen',
          'ui.editLabel': 'Bezeichnung bearbeiten',
          'ui.changeType': 'Typ ändern',
          'ui.duplicate': 'Duplizieren',
          'ui.delete': 'Löschen',
          'search.elementsHint': 'BPMN-Elemente suchen...',
          'search.findHint': 'Element nach Name oder ID suchen...',
          'search.noMatches': 'Keine passenden BPMN-Elemente gefunden.',
          'search.close': 'Suche schließen',
          'replace.hint': 'Elementtyp ändern...',
          'lint.none': 'Keine BPMN-Validierungsfehler gefunden.',
          'lint.errorsOnly': 'Fehler',
          'lint.rerun': 'Validierung wiederholen',
          'lint.applyFix': 'Beheben',
          'lint.errorBadge': 'FEHLER',
          'lint.warningBadge': 'WARN',
          'sim.title': 'Simulation',
          'sim.triggerStart': 'Start auslösen',
          'sim.signalNode': 'Fortsetzen',
          'sim.pause': 'Pausieren',
          'sim.resume': 'Weiter',
          'sim.stepOnce': 'Einzelschritt',
          'sim.resetTokens': 'Tokens zurücksetzen',
          'sim.exit': 'Simulation beenden',
          'sim.deadlock': 'Deadlock',
          'sim.unsupported': 'Teilweise Semantik',
          'props.noDiagram': 'Kein Diagramm geladen',
          'props.multipleSelected': '{count} Elemente ausgewählt',
          'props.general': 'Allgemein',
          'props.documentation': 'Dokumentation',
          'props.condition': 'Bedingung',
          'props.eventDefinition': 'Ereignisdefinition',
          'props.multiInstance': 'Schleife & Mehrfachinstanz',
          'props.appearance': 'Darstellung',
          'props.extensionAttrs': 'Erweiterungsattribute',
          'props.addEntry': 'Hinzufügen',
          'props.removeEntry': 'Entfernen',
          'template.title': 'Vorlage',
          'template.select': 'Vorlage wählen',
          'template.change': 'Ändern',
          'template.upgrade': 'Aktualisieren',
          'template.unlink': 'Trennen',
          'template.remove': 'Entfernen',
          'template.searchHint': 'Elementvorlagen suchen...',
          'template.noneAvailable': 'Keine passenden Elementvorlagen.',
          'hint.create': 'Tippen, um Element zu platzieren',
          'hint.connect': 'Zielelement zum Verbinden wählen',
          'hint.lasso': 'Rechteck für Mehrfachauswahl ziehen',
          'hint.space': 'Ziehen, um Abstand zu ändern',
          'hint.hand': 'Ziehen, um Diagramm zu verschieben',
        },
        'id': <String, String>{
          'toolbar.undo': 'Urungkan (Ctrl+Z)',
          'toolbar.redo': 'Ulangi (Ctrl+Y)',
          'toolbar.alignLeft': 'Rata kiri',
          'toolbar.alignCenterVertical': 'Rata tengah vertikal',
          'toolbar.distributeHorizontally': 'Sebar horizontal',
          'toolbar.autoLayout': 'Tata letak otomatis',
          'toolbar.validateBpmn': 'Validasi BPMN',
          'toolbar.tokenSimulation': 'Simulasi Token',
          'toolbar.search': 'Cari (Ctrl+F)',
          'toolbar.zoomIn': 'Perbesar',
          'toolbar.zoomOut': 'Perkecil',
          'toolbar.zoomToFit': 'Sesuaikan layar',
          'toolbar.toggleInspector': 'Tampilkan Inspektor',
          'toolbar.togglePaletteLabels': 'Ubah label palet',
          'ui.properties': 'Properti',
          'ui.validate': 'Validasi',
          'ui.elements': 'Elemen',
          'ui.selectTool': 'Alat pilih',
          'ui.handTool': 'Alat geser',
          'ui.lassoTool': 'Pilih Laso',
          'ui.spaceTool': 'Alat Ruang',
          'ui.connectTool': 'Hubungkan',
          'ui.cancel': 'Batal',
          'ui.editLabel': 'Ubah label',
          'ui.changeType': 'Ganti tipe',
          'ui.duplicate': 'Duplikat',
          'ui.delete': 'Hapus',
          'search.elementsHint': 'Cari elemen BPMN...',
          'search.findHint': 'Cari elemen berdasarkan nama atau ID...',
          'search.noMatches': 'Tidak ada elemen BPMN yang cocok.',
          'search.close': 'Tutup pencarian',
          'replace.hint': 'Ubah tipe elemen...',
          'lint.none': 'Tidak ada masalah validasi BPMN.',
          'lint.errorsOnly': 'Galat',
          'lint.rerun': 'Validasi ulang',
          'lint.applyFix': 'Perbaiki',
          'lint.errorBadge': 'GALAT',
          'lint.warningBadge': 'PERINGATAN',
          'sim.title': 'Simulasi',
          'sim.triggerStart': 'Jalankan Mulai',
          'sim.signalNode': 'Lanjutkan',
          'sim.pause': 'Jeda',
          'sim.resume': 'Lanjut',
          'sim.stepOnce': 'Satu langkah',
          'sim.resetTokens': 'Atur ulang token',
          'sim.exit': 'Keluar simulasi',
          'sim.deadlock': 'Macet',
          'sim.unsupported': 'Semantik parsial',
          'props.noDiagram': 'Belum ada diagram',
          'props.multipleSelected': '{count} elemen dipilih',
          'props.general': 'Umum',
          'props.documentation': 'Dokumentasi',
          'props.condition': 'Kondisi',
          'props.eventDefinition': 'Definisi Acara',
          'props.multiInstance': 'Perulangan & Multi-Instans',
          'props.appearance': 'Tampilan',
          'props.extensionAttrs': 'Atribut Ekstensi',
          'props.addEntry': 'Tambah',
          'props.removeEntry': 'Hapus',
          'template.title': 'Templat',
          'template.select': 'Pilih templat',
          'template.change': 'Ubah',
          'template.upgrade': 'Tingkatkan',
          'template.unlink': 'Putuskan tautan',
          'template.remove': 'Hapus templat',
          'template.searchHint': 'Cari templat elemen...',
          'template.noneAvailable': 'Tidak ada templat elemen yang cocok.',
          'hint.create': 'Ketuk kanvas untuk menempatkan elemen',
          'hint.connect': 'Pilih elemen tujuan untuk dihubungkan',
          'hint.lasso': 'Seret kotak untuk memilih beberapa elemen',
          'hint.space': 'Seret untuk menambah atau mengurangi ruang',
          'hint.hand': 'Seret untuk menggeser diagram',
        },
      };
}

class _BpmnLocalizationsDelegate
    extends LocalizationsDelegate<BpmnLocalizations> {
  const _BpmnLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      const <String>['en', 'de', 'id'].contains(locale.languageCode);

  @override
  Future<BpmnLocalizations> load(Locale locale) async =>
      BpmnLocalizations(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<BpmnLocalizations> old) =>
      false;
}
