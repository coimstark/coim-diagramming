import 'dart:typed_data';

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'workflow_element_renderer.dart';
import 'workflow_png_exporter.dart';
import 'workflow_theme.dart';

class CoimWorkflowViewerController extends ChangeNotifier {
  CoimWorkflowViewerController({WorkflowThemeData? theme, WorkflowNodeCatalog? catalog, bool interactive = true})
    : theme = theme ?? WorkflowThemeData.light() {
    viewer = HeadlessWorkflowViewer(catalog: catalog);
    viewport = DiagramViewportController(canvas: viewer.canvas, eventBus: viewer.eventBus);
    scene = DiagramSceneController(viewer.diagramScene);
    overlays = DiagramOverlayController();
    rendererRegistry = DiagramRendererRegistry(initialRenderers: [WorkflowElementRenderer(wfTheme: this.theme)]);
    interaction = DiagramViewerInteractionController(
      diagramScene: viewer.diagramScene,
      scene: scene,
      viewport: viewport,
      interactive: interactive,
    );
  }

  WorkflowThemeData theme;
  late final HeadlessWorkflowViewer viewer;
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramViewerInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late final DiagramOverlayController overlays;
  final Map<String, WorkflowExecutionState> _states = {};
  final Set<String> _badges = {};

  WorkflowDocument? get document => viewer.document;

  void importDocument(WorkflowDocument doc) {
    viewer.importDocument(doc);
    viewport.zoomToFit();
    notifyListeners();
  }

  void applyExecutionState(Map<String, WorkflowExecutionState> states) {
    for (final e in _states.entries) {
      viewer.canvas.removeMarker(e.key, e.value.status.name);
    }
    for (final id in List<String>.of(_badges)) {
      overlays.remove(id);
    }
    _badges.clear();
    _states
      ..clear()
      ..addAll(states);
    for (final e in states.entries) {
      viewer.canvas.addMarker(e.key, e.value.status.name);
      final label = e.value.badge ?? (e.value.durationMs != null ? '${e.value.status.name} (${e.value.durationMs}ms)' : e.value.status.name);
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
            child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w600)),
          ),
        ),
      );
    }
    notifyListeners();
  }

  void zoomToFit() => viewport.zoomToFit();
  String exportJson() => viewer.exportJson();
  String exportSvg() => viewer.exportSvg();
  Future<Uint8List> exportPng() => const WorkflowPngExporter().exportScene(viewer.diagramScene, theme: theme);

  @override
  void dispose() {
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    viewer.dispose();
    super.dispose();
  }
}
