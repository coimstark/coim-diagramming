import 'dart:typed_data';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_workflowviewer/workflowviewer.dart';
import 'package:coim_workflow_modeler/coim_workflow_modeler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class CoimWorkflowController extends ChangeNotifier {
  CoimWorkflowController({WorkflowThemeData? theme, WorkflowNodeCatalog? catalog, bool readOnly = false})
    : theme = theme ?? WorkflowThemeData.light(),
      _readOnly = readOnly {
    modeler = HeadlessWorkflowModeler(catalog: catalog);
    viewport = DiagramViewportController(canvas: modeler.canvas, eventBus: modeler.eventBus);
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    rendererRegistry = DiagramRendererRegistry(initialRenderers: [WorkflowElementRenderer(wfTheme: this.theme)]);
    interaction = DiagramInteractionController(
      diagram: modeler.diagram,
      scene: scene,
      viewport: viewport,
      readOnly: readOnly,
      canMovePredicate: modeler.workflowRules.canMove,
      canResizePredicate: modeler.workflowRules.canResize,
    );
    _subs.add(
      modeler.eventBus.onMany(const ['commandStack.changed', 'selection.changed', 'import.done'], (_) {
        if (!_disposed) notifyListeners();
        return null;
      }),
    );
  }

  WorkflowThemeData theme;
  bool _readOnly;
  bool _disposed = false;
  final List<void Function()> _subs = [];
  final Map<String, WorkflowExecutionState> _states = {};
  final Set<String> _badges = {};
  late final HeadlessWorkflowModeler modeler;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late final DiagramOverlayController overlays;

  WorkflowDocument? get document => modeler.document;
  WorkflowNodeCatalog get catalog => modeler.catalog;
  WorkflowModeling get modeling => modeler.workflowModeling;
  DiagramElement? get primarySelection => modeler.selection.selectedElements.firstOrNull;
  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  bool get readOnly => _readOnly;
  set readOnly(bool v) {
    _readOnly = v;
    interaction.readOnly = v;
    notifyListeners();
  }

  void createBlankWorkflow({String name = 'Workflow'}) {
    modeler.createBlankWorkflow(name: name);
    viewport.zoomToFit();
    notifyListeners();
  }
  void importDocument(WorkflowDocument doc) {
    modeler.importDocument(doc);
    viewport.zoomToFit();
    notifyListeners();
  }
  void applyExecutionState(Map<String, WorkflowExecutionState> states) {
    for (final e in _states.entries) {
      modeler.canvas.removeMarker(e.key, e.value.status.name);
    }
    for (final id in List<String>.of(_badges)) {
      overlays.remove(id);
    }
    _badges.clear();
    _states
      ..clear()
      ..addAll(states);
    for (final e in states.entries) {
      modeler.canvas.addMarker(e.key, e.value.status.name);
      final color = switch (e.value.status) {
        WorkflowExecutionStatus.running => const Color(0xFF2563EB),
        WorkflowExecutionStatus.succeeded => const Color(0xFF16A34A),
        WorkflowExecutionStatus.failed => const Color(0xFFDC2626),
        WorkflowExecutionStatus.queued => const Color(0xFFF59E0B),
        _ => const Color(0xFF64748B),
      };
      final oid = 'badge::${e.key}';
      _badges.add(oid);
      overlays.add(
        DiagramOverlayEntry(
          id: oid,
          elementId: e.key,
          builder: (_, _) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
            child: Text(
              e.value.badge ?? e.value.status.name,
              style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      );
    }
    notifyListeners();
  }
  void undo() => modeler.undo();
  void redo() => modeler.redo();
  void runAutoLayout() {
    modeler.workflowModeling.runAutoLayout();
    viewport.zoomToFit();
  }
  List<WorkflowValidationIssue> validate() => modeler.validate();
  String exportJson() => modeler.exportJson();
  String exportSvg() => modeler.exportSvg();
  Future<Uint8List> exportPng() => const WorkflowPngExporter().exportScene(modeler.diagram, theme: theme);

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final u in _subs) {
      u();
    }
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    modeler.dispose();
    super.dispose();
  }
}
