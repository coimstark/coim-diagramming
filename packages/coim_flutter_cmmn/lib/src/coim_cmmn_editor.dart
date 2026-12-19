import 'dart:convert';
import 'dart:io';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_cmmnviewer/cmmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_cmmn_controller.dart';

typedef CmmnChromeBuilder =
    Widget Function(BuildContext context, CoimCmmnController controller);

enum _CmmnEditorKind { controllerOnly, xml, asset, memory, file, document }

/// Adaptive native Flutter CMMN 1.1 editor for smartphone, tablet, and desktop.
class CoimCmmnEditor extends StatefulWidget {
  const CoimCmmnEditor({
    super.key,
    required CoimCmmnController this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.controllerOnly,
       xml = null,
       assetPath = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnEditor.xml(
    String this.xml, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.xml,
       assetPath = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnEditor.asset(
    String this.assetPath, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.asset,
       xml = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnEditor.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.memory,
       xml = null,
       assetPath = null,
       file = null,
       definitions = null;

  const CoimCmmnEditor.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.file,
       xml = null,
       assetPath = null,
       bytes = null,
       definitions = null;

  const CoimCmmnEditor.document(
    CmmnDefinitions this.definitions, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.document,
       xml = null,
       assetPath = null,
       bytes = null,
       file = null;

  final _CmmnEditorKind _kind;
  final String? xml;
  final String? assetPath;
  final Uint8List? bytes;
  final File? file;
  final CmmnDefinitions? definitions;
  final CoimCmmnController? controller;
  final CmmnThemeData? theme;
  final bool readOnly;
  final bool showToolbar;
  final bool showInspector;
  final CmmnChromeBuilder? toolbarBuilder;
  final CmmnChromeBuilder? inspectorBuilder;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  @override
  State<CoimCmmnEditor> createState() => _CoimCmmnEditorState();
}

class _CoimCmmnEditorState extends State<CoimCmmnEditor> {
  late CoimCmmnController _controller;
  bool _ownsController = false;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        CoimCmmnController(theme: widget.theme, readOnly: widget.readOnly);
    try {
      switch (widget._kind) {
        case _CmmnEditorKind.controllerOnly:
          break;
        case _CmmnEditorKind.xml:
          _controller.importXml(widget.xml!);
        case _CmmnEditorKind.memory:
          _controller.importBytes(widget.bytes!);
        case _CmmnEditorKind.document:
          _controller.importDefinitions(widget.definitions!);
        case _CmmnEditorKind.file:
          _loading = true;
          widget.file!.readAsBytes().then((raw) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _controller.importBytes(raw);
            });
          }).catchError((Object e) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _error = e;
            });
          });
        case _CmmnEditorKind.asset:
          _loading = true;
          rootBundle.loadString(widget.assetPath!).then((txt) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _controller.importBytes(Uint8List.fromList(utf8.encode(txt)));
            });
          }).catchError((Object e) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _error = e;
            });
          });
      }
    } catch (e) {
      _error = e;
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator.adaptive());
    }
    if (_error != null) {
      return widget.errorBuilder?.call(context, _error!) ??
          Center(child: Text('Failed to load CMMN: $_error'));
    }

    final ctrl = _controller;
    final theme = widget.theme ?? ctrl.theme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isPhone = constraints.maxWidth < 680;
        return AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[ctrl, ctrl.interaction, ctrl.viewport]),
          builder: (context, _) {
            if (!ctrl.hasDocument && widget.emptyBuilder != null) {
              return widget.emptyBuilder!(context);
            }
            return Column(
              children: <Widget>[
                if (widget.showToolbar)
                  widget.toolbarBuilder?.call(context, ctrl) ?? _buildToolbar(context, ctrl, isPhone),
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
                          labelResolver: HeadlessCmmnViewer.resolveLabel,
                        ),
                      ),
                      if (widget.showInspector && !isPhone)
                        SizedBox(
                          width: 280,
                          child: widget.inspectorBuilder?.call(context, ctrl) ?? _buildInspector(context, ctrl),
                        ),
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

  Widget _buildToolbar(BuildContext context, CoimCmmnController ctrl, bool isPhone) {
    return Material(
      elevation: 1,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: <Widget>[
            if (!ctrl.readOnly) ...<Widget>[
              IconButton(tooltip: 'Undo', icon: const Icon(Icons.undo, size: 18), onPressed: ctrl.canUndo ? ctrl.undo : null),
              IconButton(tooltip: 'Redo', icon: const Icon(Icons.redo, size: 18), onPressed: ctrl.canRedo ? ctrl.redo : null),
              const SizedBox(width: 4),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.workspaces_outlined, size: 16),
                label: const Text('Stage'),
                onPressed: () => ctrl.modeling.createStage(name: 'New Stage'),
              ),
              const SizedBox(width: 6),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.person_outline, size: 16),
                label: const Text('Human Task'),
                onPressed: () => ctrl.modeling.createTask(name: 'Review', taskKind: CmmnTaskKind.human),
              ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                icon: const Icon(Icons.flag_outlined, size: 16),
                label: const Text('Milestone'),
                onPressed: () => ctrl.modeling.createMilestone(name: 'Reached'),
              ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                icon: const Icon(Icons.notifications_none, size: 16),
                label: const Text('Listener'),
                onPressed: () => ctrl.modeling.createEventListener(name: 'Event'),
              ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                icon: const Icon(Icons.description_outlined, size: 16),
                label: const Text('Case File'),
                onPressed: () => ctrl.modeling.createCaseFileItem(name: 'Document'),
              ),
              const SizedBox(width: 6),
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
    );
  }

  Widget _buildInspector(BuildContext context, CoimCmmnController ctrl) {
    final bo = ctrl.primarySelection?.businessObject;
    final issues = ctrl.validate();
    return Material(
      elevation: 1,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: <Widget>[
          Text('Case Inspector', style: Theme.of(context).textTheme.titleSmall),
          const Divider(height: 16),
          if (bo is CmmnPlanItem) ...<Widget>[
            Text(bo.name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text('Kind: ${bo.kind.name}${bo.kind == CmmnPlanItemKind.task ? " (${bo.taskKind.name})" : ""}'),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Discretionary'),
              value: bo.isDiscretionary,
              onChanged: ctrl.readOnly ? null : (v) => ctrl.modeling.updatePlanItem(bo.id, isDiscretionary: v),
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Required (!)'),
              value: bo.itemControl.requiredRule,
              onChanged: ctrl.readOnly ? null : (v) => ctrl.modeling.updatePlanItem(bo.id, requiredRule: v),
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Repetition (#)'),
              value: bo.itemControl.repetitionRule,
              onChanged: ctrl.readOnly ? null : (v) => ctrl.modeling.updatePlanItem(bo.id, repetitionRule: v),
            ),
            if (!ctrl.readOnly)
              TextButton.icon(
                icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                label: const Text('Delete', style: TextStyle(color: Color(0xFFDC2626))),
                onPressed: () => ctrl.modeling.deleteElement(bo.id),
              ),
          ] else
            const Text('Select a stage, task, milestone, listener, or case file item to inspect.'),
          const Divider(height: 20),
          Text('Validation (${issues.length})', style: Theme.of(context).textTheme.titleSmall),
          for (final i in issues)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '${i.severity.name.toUpperCase()}: ${i.message}',
                style: TextStyle(
                  fontSize: 12,
                  color: i.severity == CmmnIssueSeverity.error ? const Color(0xFFDC2626) : const Color(0xFFD97706),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
