import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_dmn_modeler/coim_dmn_modeler.dart';
import 'package:coim_flutter_dmnviewer/dmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Change event emitted by [CoimDmnController].
final class DmnDocumentChangeEvent {
  const DmnDocumentChangeEvent({
    required this.command,
    required this.isUndo,
    required this.isRedo,
  });

  final String command;
  final bool isUndo;
  final bool isRedo;
}

/// Full native Flutter DMN 1.3 controller integrating [HeadlessDmnModeler],
/// [DiagramInteractionController], and live [DmnEvaluator].
class CoimDmnController extends ChangeNotifier {
  CoimDmnController({
    DmnThemeData? theme,
    List<DiagramElementRenderer> customRenderers =
        const <DiagramElementRenderer>[],
    bool readOnly = false,
    int maxHistoryLength = 500,
  }) : theme = theme ?? DmnThemeData.light(),
       _readOnly = readOnly {
    modeler = HeadlessDmnModeler(maxHistoryLength: maxHistoryLength);
    viewport = DiagramViewportController(
      canvas: modeler.canvas,
      eventBus: modeler.eventBus,
    );
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    _defaultRenderer = DmnElementRenderer(dmnTheme: this.theme);
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[
        _defaultRenderer,
        ...customRenderers,
      ],
    );
    interaction = DiagramInteractionController(
      diagram: modeler.diagram,
      scene: scene,
      viewport: viewport,
      readOnly: readOnly,
      canResizePredicate: modeler.dmnRules.canResize,
      canMovePredicate: modeler.dmnRules.canMove,
    );

    _subs.add(
      modeler.eventBus.on('commandStack.changed', (event) {
        final trigger = event['trigger'] as String? ?? 'execute';
        _changesController.add(
          DmnDocumentChangeEvent(
            command: event['command'] as String? ?? trigger,
            isUndo: trigger == 'undo',
            isRedo: trigger == 'redo',
          ),
        );
        notifyListeners();
        return null;
      }),
    );
    _subs.add(
      modeler.eventBus.onMany(
        const <String>['selection.changed', 'import.done'],
        (_) {
          if (!_disposed) notifyListeners();
          return null;
        },
      ),
    );
  }

  DmnThemeData theme;
  bool _readOnly;
  bool _disposed = false;
  DmnActiveView _activeView = DmnActiveView.drd;
  String? _activeDecisionId;
  DmnEvaluationResult? _lastEvaluation;
  final Set<String> _badgeIds = <String>{};
  final List<void Function()> _subs = <void Function()>[];
  final StreamController<DmnDocumentChangeEvent> _changesController =
      StreamController<DmnDocumentChangeEvent>.broadcast();

  late final HeadlessDmnModeler modeler;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late DmnElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;

  DmnDefinitions? get definitions => modeler.definitions;
  bool get hasDocument =>
      modeler.definitions != null && modeler.elementRegistry.length > 0;
  DmnModeling get modeling => modeler.dmnModeling;
  DmnRules get rules => modeler.dmnRules;
  Stream<DmnDocumentChangeEvent> get changes => _changesController.stream;
  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  List<DiagramElement> get selectedElements =>
      modeler.selection.selectedElements;
  DiagramElement? get primarySelection =>
      selectedElements.isEmpty ? null : selectedElements.first;
  DmnActiveView get activeView => _activeView;
  String? get activeDecisionId => _activeDecisionId;
  DmnDecision? get activeDecision => _activeDecisionId == null
      ? null
      : modeler.definitions?.decisionById(_activeDecisionId!);
  DmnEvaluationResult? get lastEvaluation => _lastEvaluation;

  bool get readOnly => _readOnly;
  set readOnly(bool value) {
    if (_readOnly == value) return;
    _readOnly = value;
    interaction.readOnly = value;
    notifyListeners();
  }

  void createBlankDiagram({String name = 'Decision Model'}) {
    clearEvaluationHighlights();
    _activeDecisionId = null;
    _activeView = DmnActiveView.drd;
    modeler.createBlankDiagram(name: name);
    viewport.zoomToFit();
    notifyListeners();
  }

  DmnDefinitions importXml(String xml) {
    clearEvaluationHighlights();
    _activeDecisionId = null;
    _activeView = DmnActiveView.drd;
    final defs = modeler.importXml(xml);
    viewport.zoomToFit();
    notifyListeners();
    return defs;
  }

  DmnDefinitions importJson(String json) {
    clearEvaluationHighlights();
    _activeDecisionId = null;
    _activeView = DmnActiveView.drd;
    final defs = modeler.importJson(json);
    viewport.zoomToFit();
    notifyListeners();
    return defs;
  }

  DmnDefinitions importBytes(Uint8List bytes) {
    clearEvaluationHighlights();
    _activeDecisionId = null;
    _activeView = DmnActiveView.drd;
    final defs = modeler.importBytes(bytes);
    viewport.zoomToFit();
    notifyListeners();
    return defs;
  }

  Future<DmnDefinitions> importFile(File file) async {
    final raw = await file.readAsBytes();
    return importBytes(raw);
  }

  void importDefinitions(DmnDefinitions defs) {
    clearEvaluationHighlights();
    _activeDecisionId = null;
    _activeView = DmnActiveView.drd;
    modeler.importDefinitions(defs);
    viewport.zoomToFit();
    notifyListeners();
  }

  void openDecision(String decisionId) {
    if (modeler.definitions?.decisionById(decisionId) == null) return;
    _activeDecisionId = decisionId;
    _activeView = DmnActiveView.decisionLogic;
    notifyListeners();
  }

  void showDrd() {
    _activeView = DmnActiveView.drd;
    notifyListeners();
  }

  DmnEvaluationResult evaluate(Map<String, Object?> inputs) {
    clearEvaluationHighlights();
    final res = modeler.evaluate(inputs);
    _lastEvaluation = res;
    for (final entry in res.traces.entries) {
      final hasErr = entry.value.diagnostics.isNotEmpty;
      modeler.canvas.addMarker(entry.key, hasErr ? 'error' : 'completed');
      final valLabel = entry.value.output == null
          ? 'null'
          : entry.value.output.toString();
      final short = valLabel.length > 18
          ? '${valLabel.substring(0, 17)}…'
          : valLabel;
      setBadge(
        entry.key,
        short,
        backgroundColor: hasErr
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
      );
    }
    notifyListeners();
    return res;
  }

  void clearEvaluationHighlights() {
    _lastEvaluation = null;
    final defs = modeler.definitions;
    if (defs != null) {
      for (final d in defs.decisions) {
        modeler.canvas.removeMarker(d.id, 'completed');
        modeler.canvas.removeMarker(d.id, 'error');
      }
    }
    for (final id in List<String>.of(_badgeIds)) {
      overlays.remove(id);
    }
    _badgeIds.clear();
  }

  void setBadge(String elementId, String label, {Color? backgroundColor}) {
    final id = 'badge::$elementId';
    _badgeIds.add(id);
    overlays.add(
      DiagramOverlayEntry(
        id: id,
        elementId: elementId,
        builder: (_, _) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: backgroundColor ?? theme.badgeColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  void selectElement(String id) {
    final el = modeler.elementRegistry.get(id);
    if (el != null) modeler.selection.select(el);
  }

  void clearSelection() => modeler.selection.clear();

  void focusElement(String id, {double? zoom}) {
    final el = modeler.elementRegistry.get(id);
    if (el == null) return;
    modeler.selection.select(el);
    if (zoom != null) viewport.setTransform(pan: viewport.pan, zoom: zoom);
    viewport.scrollToElement(el);
  }

  void runAutoLayout() {
    modeler.dmnModeling.runAutoLayout();
    viewport.zoomToFit();
  }

  List<DmnValidationIssue> validate() => modeler.validate();

  void undo() => modeler.undo();
  void redo() => modeler.redo();

  void updateTheme(DmnThemeData next, {bool notify = true}) {
    theme = next;
    final idx = rendererRegistry.renderers.indexWhere(
      (r) => identical(r, _defaultRenderer),
    );
    _defaultRenderer = DmnElementRenderer(dmnTheme: next);
    if (idx >= 0) {
      rendererRegistry.replace(_defaultRenderer, atIndex: idx);
    }
    scene.renderCache.clear();
    scene.sceneRevision.value++;
    if (notify) notifyListeners();
  }

  String exportXml({bool pretty = true}) => modeler.exportXml(pretty: pretty);
  String exportJson({bool pretty = true}) => modeler.exportJson(pretty: pretty);
  String exportSvg({bool dark = false}) => modeler.exportSvg(dark: dark);

  Future<Uint8List> exportPng({double pixelRatio = 2.0}) =>
      const DmnPngExporter().exportScene(
        modeler.diagram,
        theme: theme,
        pixelRatio: pixelRatio,
      );

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final u in _subs) {
      u();
    }
    _subs.clear();
    _changesController.close();
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    modeler.dispose();
    super.dispose();
  }
}
