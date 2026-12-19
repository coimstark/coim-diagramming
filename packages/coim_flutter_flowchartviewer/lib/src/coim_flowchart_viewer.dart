import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_flowchart_core/coim_flowchart_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_flowchart_viewer_controller.dart';
import 'flowchart_theme.dart';

enum _FcSourceKind { controllerOnly, document, json, mermaid }

class CoimFlowchartViewer extends StatefulWidget {
  const CoimFlowchartViewer({
    super.key,
    required CoimFlowchartViewerController this.controller,
    this.theme,
    this.interactive = true,
    this.onElementTap,
  }) : _kind = _FcSourceKind.controllerOnly,
       document = null,
       source = null;

  const CoimFlowchartViewer.document(
    FlowchartDocument this.document, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.onElementTap,
  }) : _kind = _FcSourceKind.document,
       source = null;

  const CoimFlowchartViewer.json(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.onElementTap,
  }) : _kind = _FcSourceKind.json,
       document = null;

  const CoimFlowchartViewer.mermaid(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.interactive = true,
    this.onElementTap,
  }) : _kind = _FcSourceKind.mermaid,
       document = null;

  final _FcSourceKind _kind;
  final FlowchartDocument? document;
  final String? source;
  final CoimFlowchartViewerController? controller;
  final FlowchartThemeData? theme;
  final bool interactive;
  final void Function(DiagramElement el)? onElementTap;

  @override
  State<CoimFlowchartViewer> createState() => _CoimFlowchartViewerState();
}

class _CoimFlowchartViewerState extends State<CoimFlowchartViewer> {
  late CoimFlowchartViewerController _ctrl;
  bool _owns = false;

  @override
  void initState() {
    super.initState();
    _owns = widget.controller == null;
    _ctrl = widget.controller ?? CoimFlowchartViewerController(theme: widget.theme, interactive: widget.interactive);
    switch (widget._kind) {
      case _FcSourceKind.controllerOnly:
        break;
      case _FcSourceKind.document:
        _ctrl.importDocument(widget.document!);
      case _FcSourceKind.json:
        _ctrl.importJson(widget.source!);
      case _FcSourceKind.mermaid:
        _ctrl.importMermaid(widget.source!);
    }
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
      labelResolver: HeadlessFlowchartViewer.resolveLabel,
      onElementTap: (el, _, _) => widget.onElementTap?.call(el),
    );
  }
}
