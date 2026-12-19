import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_umlviewer/umlviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_uml_controller.dart';

enum _UmlEditorKind { controllerOnly, document }

/// Adaptive native Flutter UML 2.5 editor covering all 14 diagram types with
/// diagram-kind-aware palette, shared semantic repository browser, and inspector.
class CoimUmlEditor extends StatefulWidget {
  const CoimUmlEditor({
    super.key,
    required CoimUmlController this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
  }) : _kind = _UmlEditorKind.controllerOnly,
       model = null;

  const CoimUmlEditor.document(
    UmlModel this.model, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
  }) : _kind = _UmlEditorKind.document;

  final _UmlEditorKind _kind;
  final UmlModel? model;
  final CoimUmlController? controller;
  final UmlThemeData? theme;
  final bool readOnly;
  final bool showToolbar;
  final bool showInspector;

  @override
  State<CoimUmlEditor> createState() => _CoimUmlEditorState();
}

class _CoimUmlEditorState extends State<CoimUmlEditor> {
  late CoimUmlController _controller;
  bool _ownsController = false;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? CoimUmlController(theme: widget.theme, readOnly: widget.readOnly);
    if (widget._kind == _UmlEditorKind.document) {
      _controller.importModel(widget.model!);
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    final theme = widget.theme ?? ctrl.theme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isPhone = constraints.maxWidth < 720;
        return AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[ctrl, ctrl.interaction, ctrl.viewport]),
          builder: (context, _) {
            final diag = ctrl.activeDiagram;
            final allowed = diag == null
                ? const <UmlElementKind>[]
                : ctrl.rules.allowedElementKinds(diag.kind);
            return Column(
              children: <Widget>[
                // Diagram tab bar + "+ New Diagram" across all 14 kinds.
                Material(
                  elevation: 1,
                  child: SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      children: <Widget>[
                        for (final d in ctrl.model?.diagrams ?? const <UmlDiagram>[])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text('${d.name} (${d.kind.displayName})', style: const TextStyle(fontSize: 11.5)),
                              selected: d.id == ctrl.activeDiagramId,
                              onSelected: (_) => ctrl.selectDiagram(d.id),
                            ),
                          ),
                        if (!ctrl.readOnly)
                          PopupMenuButton<UmlDiagramKind>(
                            tooltip: 'Add UML diagram',
                            icon: const Icon(Icons.add_box_outlined, size: 20),
                            onSelected: (k) => ctrl.modeling.createDiagram(name: k.displayName, kind: k),
                            itemBuilder: (_) => <PopupMenuEntry<UmlDiagramKind>>[
                              for (final k in UmlDiagramKind.values)
                                PopupMenuItem(value: k, child: Text('${k.isStructural ? "S" : "B"} · ${k.displayName}')),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                // Diagram-kind-aware palette toolbar.
                if (widget.showToolbar)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: <Widget>[
                        if (!ctrl.readOnly) ...<Widget>[
                          IconButton(icon: const Icon(Icons.undo, size: 18), onPressed: ctrl.canUndo ? ctrl.undo : null),
                          IconButton(icon: const Icon(Icons.redo, size: 18), onPressed: ctrl.canRedo ? ctrl.redo : null),
                          for (final k in allowed.take(6))
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: OutlinedButton(
                                onPressed: () => ctrl.modeling.createElement(name: k.name, kind: k),
                                child: Text(k.name, style: const TextStyle(fontSize: 11.5)),
                              ),
                            ),
                          IconButton(tooltip: 'Auto layout', icon: const Icon(Icons.auto_fix_high, size: 18), onPressed: ctrl.runAutoLayout),
                        ],
                        IconButton(tooltip: 'Fit view', icon: const Icon(Icons.fit_screen, size: 18), onPressed: ctrl.viewport.zoomToFit),
                        if (isPhone && widget.showInspector)
                          IconButton(
                            tooltip: 'Inspector',
                            icon: const Icon(Icons.tune, size: 18),
                            onPressed: () => showModalBottomSheet<void>(
                              context: context,
                              builder: (_) => _buildInspector(context, ctrl),
                            ),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: DiagramCanvasWidget(
                          diagram: ctrl.modeler.diagram,
                          viewportController: ctrl.viewport,
                          sceneController: ctrl.scene,
                          interactionController: ctrl.interaction,
                          rendererRegistry: ctrl.rendererRegistry,
                          overlayController: ctrl.overlays,
                          theme: theme.diagramTheme,
                          readOnly: ctrl.readOnly,
                          labelResolver: HeadlessUmlViewer.resolveLabel,
                        ),
                      ),
                      if (widget.showInspector && !isPhone)
                        SizedBox(width: 280, child: _buildInspector(context, ctrl)),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildInspector(BuildContext context, CoimUmlController ctrl) {
    final bo = ctrl.primarySelection?.businessObject;
    final shared = ctrl.model?.elements ?? const <UmlElement>[];
    return Material(
      elevation: 1,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: <Widget>[
          Text('UML Inspector', style: Theme.of(context).textTheme.titleSmall),
          const Divider(height: 16),
          if (bo is UmlElement) ...<Widget>[
            Text(bo.name, style: Theme.of(context).textTheme.titleMedium),
            Text('Kind: ${bo.kind.name}'),
            Text('Used in ${ctrl.model?.diagramsUsing(bo.id).length ?? 0} diagram(s)'),
            if (!ctrl.readOnly)
              Wrap(
                spacing: 6,
                children: <Widget>[
                  OutlinedButton(
                    onPressed: () => ctrl.modeling.addAttribute(
                      bo.id,
                      UmlAttribute(name: 'field${bo.attributes.length + 1}', type: 'String'),
                    ),
                    child: const Text('+ Attr'),
                  ),
                  OutlinedButton(
                    onPressed: () => ctrl.modeling.addOperation(
                      bo.id,
                      UmlOperation(name: 'op${bo.operations.length + 1}', returnType: 'void'),
                    ),
                    child: const Text('+ Op'),
                  ),
                  TextButton(
                    onPressed: () => ctrl.modeling.deleteElement(bo.id),
                    child: const Text('Delete', style: TextStyle(color: Color(0xFFDC2626))),
                  ),
                ],
              ),
          ] else
            const Text('Select a UML element to inspect or reuse.'),
          const Divider(height: 20),
          Text('Model Browser (${shared.length})', style: Theme.of(context).textTheme.titleSmall),
          for (final el in shared.take(20))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(el.name),
              subtitle: Text('${el.kind.name} · ${ctrl.model!.diagramsUsing(el.id).length} view(s)'),
              trailing: !ctrl.readOnly && ctrl.activeDiagramId != null && ctrl.activeDiagram?.nodeFor(el.id) == null
                  ? IconButton(
                      tooltip: 'Reuse in current diagram',
                      icon: const Icon(Icons.add_link, size: 18),
                      onPressed: () => ctrl.modeling.placeExistingElement(el.id, ctrl.activeDiagramId!),
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}
