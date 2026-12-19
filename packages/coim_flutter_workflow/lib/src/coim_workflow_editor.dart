import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_workflowviewer/workflowviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_workflow_controller.dart';

class CoimWorkflowEditor extends StatefulWidget {
  const CoimWorkflowEditor({super.key, required CoimWorkflowController this.controller, this.theme, this.readOnly = false})
    : document = null;
  const CoimWorkflowEditor.document(WorkflowDocument this.document, {super.key, this.controller, this.theme, this.readOnly = false});

  final CoimWorkflowController? controller;
  final WorkflowDocument? document;
  final WorkflowThemeData? theme;
  final bool readOnly;

  @override
  State<CoimWorkflowEditor> createState() => _CoimWorkflowEditorState();
}

class _CoimWorkflowEditorState extends State<CoimWorkflowEditor> {
  late CoimWorkflowController _ctrl;
  bool _owns = false;

  @override
  void initState() {
    super.initState();
    _owns = widget.controller == null;
    _ctrl = widget.controller ?? CoimWorkflowController(theme: widget.theme, readOnly: widget.readOnly);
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final isPhone = constraints.maxWidth < 700;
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
                        for (final def in _ctrl.catalog.all.take(6))
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: OutlinedButton(
                              onPressed: () => _ctrl.modeling.createNodeFromCatalog(def.id),
                              child: Text(def.displayName, style: const TextStyle(fontSize: 11.5)),
                            ),
                          ),
                        IconButton(tooltip: 'Auto layout', icon: const Icon(Icons.auto_fix_high, size: 18), onPressed: _ctrl.runAutoLayout),
                      ],
                      IconButton(tooltip: 'Fit view', icon: const Icon(Icons.fit_screen, size: 18), onPressed: _ctrl.viewport.zoomToFit),
                      if (isPhone)
                        IconButton(
                          tooltip: 'Inspector',
                          icon: const Icon(Icons.tune, size: 18),
                          onPressed: () => showModalBottomSheet<void>(
                            context: context,
                            builder: (_) => _buildInspector(context),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Row(
                  children: [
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
                        labelResolver: HeadlessWorkflowViewer.resolveLabel,
                      ),
                    ),
                    if (!isPhone) SizedBox(width: 280, child: _buildInspector(context)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInspector(BuildContext context) {
    final bo = _ctrl.primarySelection?.businessObject;
    final issues = _ctrl.validate();
    return Material(
      elevation: 1,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text('Node Inspector', style: Theme.of(context).textTheme.titleSmall),
          const Divider(height: 16),
          if (bo is WorkflowNode) ...[
            Text(bo.title, style: Theme.of(context).textTheme.titleMedium),
            Text('Type: ${bo.definitionId}', style: const TextStyle(fontSize: 11, fontFamily: 'monospace')),
            const SizedBox(height: 8),
            for (final f in _ctrl.catalog.get(bo.definitionId)?.properties ?? const <WorkflowPropertyField>[])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: f.kind == WorkflowFieldKind.select
                    ? DropdownButtonFormField<String>(
                        initialValue: bo.properties[f.key] as String? ?? f.options.firstOrNull,
                        decoration: InputDecoration(labelText: f.label, border: const OutlineInputBorder()),
                        items: [for (final o in f.options) DropdownMenuItem(value: o, child: Text(o))],
                        onChanged: _ctrl.readOnly ? null : (v) => _ctrl.modeling.setProperty(bo.id, f.key, v),
                      )
                    : TextFormField(
                        key: ValueKey('${bo.id}::${f.key}'),
                        initialValue: '${bo.properties[f.key] ?? ""}',
                        readOnly: _ctrl.readOnly,
                        decoration: InputDecoration(labelText: f.label, border: const OutlineInputBorder()),
                        onChanged: (v) => _ctrl.modeling.setProperty(bo.id, f.key, v),
                      ),
              ),
          ] else
            const Text('Select a workflow node to edit its schema properties.'),
          const Divider(height: 20),
          Text('Validation (${issues.length})', style: Theme.of(context).textTheme.titleSmall),
          for (final i in issues)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(i.message, style: const TextStyle(fontSize: 12, color: Color(0xFFD97706))),
            ),
        ],
      ),
    );
  }
}
