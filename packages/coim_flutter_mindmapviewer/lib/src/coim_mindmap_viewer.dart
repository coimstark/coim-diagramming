import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_mindmap_core/coim_mindmap_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_mindmap_viewer_controller.dart';
import 'mindmap_theme.dart';

enum _MmKind { controllerOnly, document, markdown }

class CoimMindMapViewer extends StatefulWidget {
  const CoimMindMapViewer({super.key, required CoimMindMapViewerController this.controller, this.theme, this.interactive = true})
    : _kind = _MmKind.controllerOnly,
      document = null,
      markdown = null;
  const CoimMindMapViewer.document(MindMapDocument this.document, {super.key, this.controller, this.theme, this.interactive = true})
    : _kind = _MmKind.document,
      markdown = null;
  const CoimMindMapViewer.markdown(String this.markdown, {super.key, this.controller, this.theme, this.interactive = true})
    : _kind = _MmKind.markdown,
      document = null;

  final _MmKind _kind;
  final MindMapDocument? document;
  final String? markdown;
  final CoimMindMapViewerController? controller;
  final MindMapThemeData? theme;
  final bool interactive;

  @override
  State<CoimMindMapViewer> createState() => _CoimMindMapViewerState();
}

class _CoimMindMapViewerState extends State<CoimMindMapViewer> {
  late CoimMindMapViewerController _ctrl;
  bool _owns = false;

  @override
  void initState() {
    super.initState();
    _owns = widget.controller == null;
    _ctrl = widget.controller ?? CoimMindMapViewerController(theme: widget.theme, interactive: widget.interactive);
    switch (widget._kind) {
      case _MmKind.controllerOnly:
        break;
      case _MmKind.document:
        _ctrl.importDocument(widget.document!);
      case _MmKind.markdown:
        _ctrl.importMarkdown(widget.markdown!);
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
      labelResolver: HeadlessMindMapViewer.resolveLabel,
    );
  }
}
