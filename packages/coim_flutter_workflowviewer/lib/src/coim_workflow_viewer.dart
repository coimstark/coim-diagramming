import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_workflow_viewer_controller.dart';
import 'workflow_theme.dart';

class CoimWorkflowViewer extends StatefulWidget {
  const CoimWorkflowViewer({super.key, required CoimWorkflowViewerController this.controller, this.theme, this.interactive = true})
    : document = null;
  const CoimWorkflowViewer.document(WorkflowDocument this.document, {super.key, this.controller, this.theme, this.interactive = true});

  final CoimWorkflowViewerController? controller;
  final WorkflowDocument? document;
  final WorkflowThemeData? theme;
  final bool interactive;

  @override
  State<CoimWorkflowViewer> createState() => _CoimWorkflowViewerState();
}

class _CoimWorkflowViewerState extends State<CoimWorkflowViewer> {
  late CoimWorkflowViewerController _ctrl;
  bool _owns = false;

  @override
  void initState() {
    super.initState();
    _owns = widget.controller == null;
    _ctrl = widget.controller ?? CoimWorkflowViewerController(theme: widget.theme, interactive: widget.interactive);
    if (widget.document != null) _ctrl.importDocument(widget.document!);
  }

  @override
  void dispose() {
    if (_owns) _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme ?? _ctrl.theme;
    return DiagramViewerCanvasWidget(
      diagramScene: _ctrl.viewer.diagramScene,
      viewportController: _ctrl.viewport,
      sceneController: _ctrl.scene,
      interactionController: _ctrl.interaction,
      rendererRegistry: _ctrl.rendererRegistry,
      overlayController: _ctrl.overlays,
      theme: theme.diagramTheme,
      interactive: widget.interactive,
      enableSelection: true,
      labelResolver: HeadlessWorkflowViewer.resolveLabel,
    );
  }
}
