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
      enableClipboardShortcuts: false,
      canResizePredicate: modeler.dmnRules.canResize,
      canMovePredicate: modeler.dmnRules.canMove,
      canConnectPredicate: (src, tgt) =>
          modeler.dmnRules.allowedRequirementKind(src.id, tgt.id) != null,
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
        _notify();
        return null;
      }),
    );
    _subs.add(
      modeler.eventBus.onMany(
        const <String>['selection.changed', 'import.done'],
        (_) {
          _notify();
          return null;
        },
      ),
    );
  }

  DmnThemeData theme;
  bool _readOnly;
  bool _disposed = false;
  DmnActiveView _activeView = DmnActiveView.drd;
  String? _activeLogicOwnerId;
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
  String? get activeLogicOwnerId => _activeLogicOwnerId;
  String? get activeDecisionId => activeDecision?.id;
  DmnDecision? get activeDecision => _activeLogicOwnerId == null
      ? null
      : modeler.definitions?.decisionById(_activeLogicOwnerId!);
  DmnBusinessKnowledgeModel? get activeBkm => _activeLogicOwnerId == null
      ? null
      : modeler.definitions?.bkmById(_activeLogicOwnerId!);
  bool get hasActiveLogic => activeDecision != null || activeBkm != null;
  DmnEvaluationResult? get lastEvaluation => _lastEvaluation;

  bool get readOnly => _readOnly;
  set readOnly(bool value) => setReadOnly(value);

  void setReadOnly(bool value, {bool notify = true}) {
    if (_readOnly == value) return;
    _readOnly = value;
    interaction.readOnly = value;
    if (notify) _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void createBlankDiagram({String name = 'Decision Model'}) {
    clearEvaluationHighlights();
    clearAllBadges();
    _activeLogicOwnerId = null;
    _activeView = DmnActiveView.drd;
    modeler.createBlankDiagram(name: name);
    viewport.zoomToFit();
    _notify();
  }

  DmnDefinitions importXml(String xml) {
    clearEvaluationHighlights();
    clearAllBadges();
    _activeLogicOwnerId = null;
    _activeView = DmnActiveView.drd;
    final defs = modeler.importXml(xml);
    viewport.zoomToFit();
    _notify();
    return defs;
  }

  DmnDefinitions importJson(String json) {
    clearEvaluationHighlights();
    clearAllBadges();
    _activeLogicOwnerId = null;
    _activeView = DmnActiveView.drd;
    final defs = modeler.importJson(json);
    viewport.zoomToFit();
    _notify();
    return defs;
  }

  DmnDefinitions importBytes(Uint8List bytes) {
    clearEvaluationHighlights();
    clearAllBadges();
    _activeLogicOwnerId = null;
    _activeView = DmnActiveView.drd;
    final defs = modeler.importBytes(bytes);
    viewport.zoomToFit();
    _notify();
    return defs;
  }

  Future<DmnDefinitions> importFile(File file) async {
    final raw = await file.readAsBytes();
    return importBytes(raw);
  }

  void importDefinitions(DmnDefinitions defs) {
    clearEvaluationHighlights();
    clearAllBadges();
    _activeLogicOwnerId = null;
    _activeView = DmnActiveView.drd;
    modeler.importDefinitions(defs);
    viewport.zoomToFit();
    _notify();
  }

  void openDecision(String decisionId) {
    if (modeler.definitions?.decisionById(decisionId) == null) return;
    openLogic(decisionId);
  }

  /// Opens either a [DmnDecision] or a [DmnBusinessKnowledgeModel] inside the
  /// logic editor.
  void openLogic(String id) {
    final defs = modeler.definitions;
    if (defs == null) return;
    if (defs.decisionById(id) == null && defs.bkmById(id) == null) return;
    _activeLogicOwnerId = id;
    _activeView = DmnActiveView.decisionLogic;
    _notify();
  }

  void showDrd() {
    _activeView = DmnActiveView.drd;
    _notify();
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
    _notify();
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
    clearAllBadges();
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

  void removeBadge(String elementId) {
    final id = 'badge::$elementId';
    if (_badgeIds.remove(id)) {
      overlays.remove(id);
    }
  }

  void clearAllBadges() {
    if (_badgeIds.isEmpty) return;
    for (final id in List<String>.of(_badgeIds)) {
      overlays.remove(id);
    }
    _badgeIds.clear();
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

  void zoomIn() => viewport.zoomByFactor(1.2);
  void zoomOut() => viewport.zoomByFactor(1 / 1.2);
  void zoomToFit({double padding = 40}) => viewport.zoomToFit(padding: padding);

  void runAutoLayout() {
    modeler.dmnModeling.runAutoLayout();
    viewport.zoomToFit();
  }

  List<DmnValidationIssue> validate() => modeler.validate();

  void undo() => modeler.undo();
  void redo() => modeler.redo();

  void updateTheme(DmnThemeData next, {bool notify = true}) {
    if (theme == next) return;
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
    if (notify) _notify();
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
