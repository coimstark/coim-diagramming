import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_flowchartviewer/flowchartviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_flowchart_controller.dart';

class CoimFlowchartEditor extends StatefulWidget {
  const CoimFlowchartEditor({
    super.key,
    required CoimFlowchartController this.controller,
    this.theme,
    this.readOnly = false,
  }) : document = null;

  const CoimFlowchartEditor.document(
    FlowchartDocument this.document, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
  });

  final CoimFlowchartController? controller;
  final FlowchartDocument? document;
  final FlowchartThemeData? theme;
  final bool readOnly;

  @override
  State<CoimFlowchartEditor> createState() => _CoimFlowchartEditorState();
}

class _CoimFlowchartEditorState extends State<CoimFlowchartEditor> {
  late CoimFlowchartController _ctrl;
  bool _owns = false;

  @override
  void initState() {
    super.initState();
    _owns = widget.controller == null;
    _ctrl = widget.controller ?? CoimFlowchartController(theme: widget.theme, readOnly: widget.readOnly);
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
    return AnimatedBuilder(
      animation: Listenable.merge([_ctrl, _ctrl.interaction, _ctrl.viewport]),
      builder: (context, _) => Column(
        children: [
          Material(
            elevation: 1,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  if (!_ctrl.readOnly) ...[
                    IconButton(icon: const Icon(Icons.undo, size: 18), onPressed: _ctrl.canUndo ? _ctrl.undo : null),
                    IconButton(icon: const Icon(Icons.redo, size: 18), onPressed: _ctrl.canRedo ? _ctrl.redo : null),
                    for (final entry in const [
                      ('Start/End', FlowchartNodeKind.terminator),
                      ('Process', FlowchartNodeKind.process),
                      ('Decision', FlowchartNodeKind.decision),
                      ('I/O', FlowchartNodeKind.io),
                      ('Database', FlowchartNodeKind.database),
                      ('Document', FlowchartNodeKind.document),
                      ('Subprocess', FlowchartNodeKind.subprocess),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: OutlinedButton(
                          onPressed: () => _ctrl.modeling.createNode(label: entry.$1, kind: entry.$2),
                          child: Text(entry.$1, style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                    IconButton(tooltip: 'Auto layout', icon: const Icon(Icons.auto_fix_high, size: 18), onPressed: _ctrl.runAutoLayout),
                  ],
                  IconButton(tooltip: 'Fit view', icon: const Icon(Icons.fit_screen, size: 18), onPressed: _ctrl.viewport.zoomToFit),
                ],
              ),
            ),
          ),
          Expanded(
            child: DiagramCanvasWidget(
              diagram: _ctrl.modeler.diagram,
              viewportController: _ctrl.viewport,
              sceneController: _ctrl.scene,
              interactionController: _ctrl.interaction,
              rendererRegistry: _ctrl.rendererRegistry,
              overlayController: _ctrl.overlays,
              theme: theme.diagramTheme,
              readOnly: _ctrl.readOnly,
              labelResolver: HeadlessFlowchartViewer.resolveLabel,
            ),
          ),
        ],
      ),
    );
  }
}
