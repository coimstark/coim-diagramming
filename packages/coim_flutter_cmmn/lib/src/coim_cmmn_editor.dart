import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_cmmnviewer/cmmnviewer.dart';
import 'package:flutter/foundation.dart' show listEquals;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_cmmn_controller.dart';

typedef CmmnChromeBuilder =
    Widget Function(BuildContext context, CoimCmmnController controller);

enum _CmmnEditorKind {
  controllerOnly,
  blank,
  xml,
  json,
  asset,
  memory,
  file,
  document,
}

/// Adaptive native Flutter CMMN 1.1 editor for smartphone, tablet, and desktop.
class CoimCmmnEditor extends StatefulWidget {
  const CoimCmmnEditor({
    super.key,
    required CoimCmmnController this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.controllerOnly,
       initialName = 'Case Plan',
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnEditor.blank({
    super.key,
    this.initialName = 'Case Plan',
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.blank,
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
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
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.xml,
       initialName = 'Case Plan',
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnEditor.json(
    String this.json, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.json,
       initialName = 'Case Plan',
       xml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimCmmnEditor.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.asset,
       initialName = 'Case Plan',
       xml = null,
       json = null,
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
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.memory,
       initialName = 'Case Plan',
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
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
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.file,
       initialName = 'Case Plan',
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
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
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _CmmnEditorKind.document,
       initialName = 'Case Plan',
       xml = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  final _CmmnEditorKind _kind;
  final String initialName;
  final String? xml;
  final String? json;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final CmmnDefinitions? definitions;
  final CoimCmmnController? controller;
  final CmmnThemeData? theme;
  final bool readOnly;
  final bool showToolbar;
  final bool showInspector;
  final List<DiagramElementRenderer> customRenderers;
  final CustomPainter? canvasForegroundPainter;
  final DiagramOverlayLayerBuilder? canvasOverlayBuilder;
  final void Function(CmmnDefinitions? definitions)? onChanged;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> selected)? onSelectionChanged;
  final void Function(Object error)? onError;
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
  int _token = 0;
  StreamSubscription<CmmnDefinitions?>? _changesSub;
  List<String> _lastSelectedIds = const <String>[];
  String? _dismissedStageId;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        CoimCmmnController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          readOnly: widget.readOnly,
        );
    if (!_ownsController) {
      if (widget.theme != null && widget.theme != _controller.theme) {
        _controller.updateTheme(widget.theme!);
      }
      if (widget.customRenderers.isNotEmpty) {
        _controller.replaceCustomRenderers(
          const <DiagramElementRenderer>[],
          widget.customRenderers,
        );
      }
      if (widget.readOnly != _controller.readOnly) {
        _controller.readOnly = widget.readOnly;
      }
    }
    _attachControllerListeners();
    _load();
  }

  void _attachControllerListeners() {
    _lastSelectedIds = _controller.selectedElements.map((e) => e.id).toList();
    _controller.addListener(_onControllerChanged);
    _changesSub = _controller.changes.listen((defs) {
      widget.onChanged?.call(defs);
    });
  }

  void _detachControllerListeners() {
    _controller.removeListener(_onControllerChanged);
    unawaited(_changesSub?.cancel());
    _changesSub = null;
  }

  void _onControllerChanged() {
    final nextSelected = _controller.selectedElements;
    final nextIds = nextSelected.map((e) => e.id).toList(growable: false);
    if (!listEquals(_lastSelectedIds, nextIds)) {
      _lastSelectedIds = nextIds;
      final selectedStage = _selectedStage(_controller);
      if (selectedStage?.id != _dismissedStageId) {
        _dismissedStageId = null;
      }
      widget.onSelectionChanged?.call(nextSelected);
    }
  }

  @override
  void didUpdateWidget(covariant CoimCmmnEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerSwapped = oldWidget.controller != widget.controller;
    if (controllerSwapped) {
      _detachControllerListeners();
      final oldOwned = _ownsController ? _controller : null;
      _ownsController = widget.controller == null;
      _controller =
          widget.controller ??
          CoimCmmnController(
            theme: widget.theme,
            customRenderers: widget.customRenderers,
            readOnly: widget.readOnly,
          );
      oldOwned?.dispose();
      _attachControllerListeners();
    }

    if (widget.theme != null && widget.theme != _controller.theme) {
      _controller.updateTheme(widget.theme!);
    }
    if (!controllerSwapped &&
        !listEquals(oldWidget.customRenderers, widget.customRenderers)) {
      _controller.replaceCustomRenderers(
        oldWidget.customRenderers,
        widget.customRenderers,
      );
    }
    if (widget.readOnly != oldWidget.readOnly) {
      _controller.readOnly = widget.readOnly;
    }

    final sourceChanged =
        oldWidget._kind != widget._kind ||
        oldWidget.initialName != widget.initialName ||
        oldWidget.xml != widget.xml ||
        oldWidget.json != widget.json ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.assetBundle != widget.assetBundle ||
        oldWidget.bytes != widget.bytes ||
        oldWidget.file != widget.file ||
        !identical(oldWidget.definitions, widget.definitions);
    if (sourceChanged || controllerSwapped) {
      _load(fromDidUpdate: true);
    }
  }

  void _load({bool fromDidUpdate = false}) {
    final t = ++_token;
    _error = null;
    _loading = false;
    try {
      switch (widget._kind) {
        case _CmmnEditorKind.controllerOnly:
          if (!_controller.hasDocument && widget.emptyBuilder == null) {
            _controller.createBlankCase(name: widget.initialName);
          }
        case _CmmnEditorKind.blank:
          _controller.createBlankCase(name: widget.initialName);
        case _CmmnEditorKind.xml:
          _controller.importXml(widget.xml!);
        case _CmmnEditorKind.json:
          _controller.importJson(widget.json!);
        case _CmmnEditorKind.memory:
          _controller.importBytes(widget.bytes!);
        case _CmmnEditorKind.document:
          _controller.importDefinitions(widget.definitions!);
        case _CmmnEditorKind.file:
          _loading = true;
          widget.file!
              .readAsBytes()
              .then((raw) {
                if (!mounted || t != _token) return;
                try {
                  _controller.importBytes(raw);
                  setState(() => _loading = false);
                } catch (e) {
                  widget.onError?.call(e);
                  setState(() {
                    _loading = false;
                    _error = e;
                  });
                }
              })
              .catchError((Object e) {
                if (!mounted || t != _token) return;
                widget.onError?.call(e);
                setState(() {
                  _loading = false;
                  _error = e;
                });
              });
        case _CmmnEditorKind.asset:
          _loading = true;
          final bundle = widget.assetBundle ?? rootBundle;
          bundle
              .loadString(widget.assetPath!)
              .then((txt) {
                if (!mounted || t != _token) return;
                try {
                  _controller.importBytes(Uint8List.fromList(utf8.encode(txt)));
                  setState(() => _loading = false);
                } catch (e) {
                  widget.onError?.call(e);
                  setState(() {
                    _loading = false;
                    _error = e;
                  });
                }
              })
              .catchError((Object e) {
                if (!mounted || t != _token) return;
                widget.onError?.call(e);
                setState(() {
                  _loading = false;
                  _error = e;
                });
              });
      }
    } catch (e) {
      _error = e;
      widget.onError?.call(e);
    }
    if (fromDidUpdate && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _token++;
    _detachControllerListeners();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  CmmnPlanItem? _selectedStage(CoimCmmnController ctrl) {
    final bo = ctrl.primarySelection?.businessObject;
    if (bo is CmmnPlanItem && bo.kind == CmmnPlanItemKind.stage) {
      return bo;
    }
    return null;
  }

  CmmnPlanItem? _activeTargetStage(CoimCmmnController ctrl) {
    final stg = _selectedStage(ctrl);
    if (stg == null || stg.id == _dismissedStageId) return null;
    return stg;
  }

  void _openPhoneSheet(
    BuildContext context,
    CoimCmmnController ctrl, {
    required int initialTab,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.72,
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[ctrl, ctrl.interaction]),
          builder: (sheetContext, _) {
            final issues = ctrl.validate();
            return DefaultTabController(
              length: 2,
              initialIndex: initialTab,
              child: Column(
                children: <Widget>[
                  TabBar(
                    tabs: <Widget>[
                      const Tab(text: 'Inspector'),
                      Tab(text: 'Validation (${issues.length})'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: <Widget>[
                        _buildInspector(sheetContext, ctrl, includeValidation: false),
                        _buildValidationList(sheetContext, issues),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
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
          animation: Listenable.merge(<Listenable>[
            ctrl,
            ctrl.interaction,
            ctrl.viewport,
          ]),
          builder: (context, _) {
            if (!ctrl.hasDocument && widget.emptyBuilder != null) {
              return widget.emptyBuilder!(context);
            }
            return Column(
              children: <Widget>[
                if (widget.showToolbar)
                  widget.toolbarBuilder?.call(context, ctrl) ??
                      _buildToolbar(context, ctrl, isPhone),
                if (!ctrl.readOnly && _activeTargetStage(ctrl) != null)
                  _buildNestingBanner(context, ctrl, _activeTargetStage(ctrl)!),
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
                          enableClipboardShortcuts: false,
                          foregroundPainter: widget.canvasForegroundPainter,
                          overlayBuilder: widget.canvasOverlayBuilder,
                          labelResolver: HeadlessCmmnViewer.resolveLabel,
                          directEditInitialText: HeadlessCmmnViewer.resolveLabel,
                          onCommitDirectEdit: (el, nextValue) {
                            if (!ctrl.readOnly) {
                              ctrl.modeling.renameElement(el.id, nextValue);
                            }
                          },
                          onElementTap: widget.onElementTap,
                          onDeleteElements: (elements) {
                            if (ctrl.readOnly) return;
                            for (final el in elements) {
                              if (!el.isRoot) {
                                ctrl.modeling.deleteElement(el.id);
                              }
                            }
                          },
                          onConnectElements: (source, target) {
                            if (ctrl.readOnly) return;
                            ctrl.modeling.connectWithSentry(
                              sourcePlanItemId: source.id,
                              targetPlanItemId: target.id,
                            );
                          },
                          canConnectPredicate: (source, target) {
                            if (!ctrl.rules.canConnectSentry(source.id, target.id)) {
                              return false;
                            }
                            final kind = target.businessObject is CmmnCasePlanModel
                                ? CmmnCriterionKind.exit
                                : CmmnCriterionKind.entry;
                            return ctrl.rules.canAttachCriterion(target.id, kind);
                          },
                        ),
                      ),
                      if (widget.showInspector && !isPhone)
                        SizedBox(
                          width: 300,
                          child:
                              widget.inspectorBuilder?.call(context, ctrl) ??
                              _buildInspector(context, ctrl, includeValidation: true),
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

  Widget _buildNestingBanner(
    BuildContext context,
    CoimCmmnController ctrl,
    CmmnPlanItem targetStage,
  ) {
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          children: <Widget>[
            InputChip(
              avatar: const Icon(Icons.workspaces_outlined, size: 14),
              label: Text(
                'Inside: ${targetStage.name.isEmpty ? targetStage.id : targetStage.name}',
              ),
              deleteIcon: const Icon(Icons.close, size: 16),
              deleteButtonTooltipMessage: 'Add at root',
              onDeleted: () {
                setState(() => _dismissedStageId = targetStage.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(
    BuildContext context,
    CoimCmmnController ctrl,
    bool isPhone,
  ) {
    final targetStage = _activeTargetStage(ctrl);
    final isConnectMode = ctrl.interaction.activeTool == DiagramToolMode.connect;
    final issues = ctrl.validate();
    return Material(
      elevation: 1,
      child: Row(
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: <Widget>[
                  if (!ctrl.readOnly) ...<Widget>[
                    IconButton(
                      tooltip: 'Undo',
                      icon: const Icon(Icons.undo, size: 18),
                      onPressed: ctrl.canUndo ? ctrl.undo : null,
                    ),
                    IconButton(
                      tooltip: 'Redo',
                      icon: const Icon(Icons.redo, size: 18),
                      onPressed: ctrl.canRedo ? ctrl.redo : null,
                    ),
                    const SizedBox(width: 4),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.workspaces_outlined, size: 16),
                      label: const Text('Stage'),
                      onPressed: () => ctrl.modeling.createStage(
                        name: 'New Stage',
                        parentStageId: targetStage?.id,
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.person_outline, size: 16),
                      label: const Text('Human Task'),
                      onPressed: () => ctrl.modeling.createTask(
                        name: 'Review',
                        taskKind: CmmnTaskKind.human,
                        parentStageId: targetStage?.id,
                      ),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.flag_outlined, size: 16),
                      label: const Text('Milestone'),
                      onPressed: () => ctrl.modeling.createMilestone(
                        name: 'Reached',
                        parentStageId: targetStage?.id,
                      ),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.notifications_none, size: 16),
                      label: const Text('Listener'),
                      onPressed: () => ctrl.modeling.createEventListener(
                        name: 'Event',
                        parentStageId: targetStage?.id,
                      ),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.description_outlined, size: 16),
                      label: const Text('Case File'),
                      onPressed: () => ctrl.modeling.createCaseFileItem(
                        name: 'Document',
                        parentStageId: targetStage?.id,
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      avatar: const Icon(Icons.link, size: 16),
                      label: const Text('Connect (Sentry)'),
                      selected: isConnectMode,
                      onSelected: (selected) {
                        ctrl.interaction.setTool(
                          selected ? DiagramToolMode.connect : DiagramToolMode.select,
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Auto layout',
                      icon: const Icon(Icons.auto_fix_high, size: 18),
                      onPressed: ctrl.runAutoLayout,
                    ),
                  ],
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Fit view',
            icon: const Icon(Icons.fit_screen, size: 18),
            onPressed: ctrl.zoomToFit,
          ),
          if (isPhone && widget.showInspector) ...<Widget>[
            IconButton(
              tooltip: 'Inspector',
              icon: const Icon(Icons.tune, size: 18),
              onPressed: () => _openPhoneSheet(context, ctrl, initialTab: 0),
            ),
            IconButton(
              tooltip: 'Validation',
              icon: Badge.count(
                count: issues.length,
                isLabelVisible: issues.isNotEmpty,
                child: const Icon(Icons.fact_check_outlined, size: 18),
              ),
              onPressed: () => _openPhoneSheet(context, ctrl, initialTab: 1),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInspector(
    BuildContext context,
    CoimCmmnController ctrl, {
    required bool includeValidation,
  }) {
    final bo = ctrl.primarySelection?.businessObject;
    final defs = ctrl.definitions;
    final c = defs?.primaryCase;
    final cp = c?.casePlanModel;
    final issues = ctrl.validate();

    return Material(
      elevation: 1,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: <Widget>[
          Text('Case Inspector', style: Theme.of(context).textTheme.titleSmall),
          const Divider(height: 16),
          if (bo is CmmnPlanItem && cp != null && c != null) ...<Widget>[
            _InspectorTextField(
              key: ValueKey<String>('rename_${bo.id}'),
              label: 'Name',
              value: bo.name,
              readOnly: ctrl.readOnly,
              onCommit: (val) => ctrl.modeling.renameElement(bo.id, val),
            ),
            const SizedBox(height: 8),
            Text(
              'Kind: ${bo.kind.name}${bo.kind == CmmnPlanItemKind.task ? " (${bo.taskKind.name})" : ""}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              key: ValueKey<String>('parent_${bo.id}_${bo.parentStageId}'),
              initialValue: cp.planItems.any((p) => p.id == bo.parentStageId && p.kind == CmmnPlanItemKind.stage)
                  ? bo.parentStageId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Parent Stage',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: <DropdownMenuItem<String?>>[
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Root (Case Plan)'),
                ),
                for (final s in cp.planItems)
                  if (s.kind == CmmnPlanItemKind.stage &&
                      s.id != bo.id &&
                      ctrl.rules.canNestInto(bo.id, s.id))
                    DropdownMenuItem<String?>(
                      value: s.id,
                      child: Text(s.name.isEmpty ? s.id : s.name),
                    ),
              ],
              onChanged: ctrl.readOnly
                  ? null
                  : (v) => ctrl.modeling.reparentPlanItem(bo.id, v),
            ),
            if (bo.kind == CmmnPlanItemKind.stage) ...<Widget>[
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Collapse'),
                value: bo.collapsed,
                onChanged: ctrl.readOnly
                    ? null
                    : (v) => ctrl.modeling.toggleStageCollapsed(bo.id, collapsed: v),
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto-Complete'),
                value: bo.itemControl.autoComplete,
                onChanged: ctrl.readOnly
                    ? null
                    : (v) => ctrl.modeling.updatePlanItem(bo.id, autoComplete: v),
              ),
            ],
            if (bo.kind == CmmnPlanItemKind.task) ...<Widget>[
              const SizedBox(height: 8),
              DropdownButtonFormField<CmmnTaskKind>(
                key: ValueKey<String>('taskKind_${bo.id}_${bo.taskKind.name}'),
                initialValue: bo.taskKind,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Task Kind',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: <DropdownMenuItem<CmmnTaskKind>>[
                  for (final k in CmmnTaskKind.values)
                    DropdownMenuItem<CmmnTaskKind>(value: k, child: Text(k.name)),
                ],
                onChanged: ctrl.readOnly
                    ? null
                    : (v) {
                        if (v != null) {
                          ctrl.modeling.updatePlanItem(bo.id, taskKind: v);
                        }
                      },
              ),
              if (bo.taskKind == CmmnTaskKind.human) ...<Widget>[
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  key: ValueKey<String>('role_${bo.id}_${bo.roleId}_${c.roles.length}'),
                  initialValue: c.roles.any((r) => r.id == bo.roleId)
                      ? bo.roleId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Assigned Role',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Unassigned'),
                    ),
                    for (final r in c.roles)
                      DropdownMenuItem<String?>(
                        value: r.id,
                        child: Text(r.name),
                      ),
                  ],
                  onChanged: ctrl.readOnly
                      ? null
                      : (v) => ctrl.modeling.assignRole(bo.id, v),
                ),
              ],
            ],
            if (bo.kind == CmmnPlanItemKind.eventListener) ...<Widget>[
              const SizedBox(height: 8),
              DropdownButtonFormField<CmmnEventListenerKind>(
                key: ValueKey<String>('listenerKind_${bo.id}_${bo.eventListenerKind.name}'),
                initialValue: bo.eventListenerKind,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Listener Kind',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: <DropdownMenuItem<CmmnEventListenerKind>>[
                  for (final k in CmmnEventListenerKind.values)
                    DropdownMenuItem<CmmnEventListenerKind>(
                      value: k,
                      child: Text(k.name),
                    ),
                ],
                onChanged: ctrl.readOnly
                    ? null
                    : (v) {
                        if (v != null) {
                          ctrl.modeling.updatePlanItem(bo.id, eventListenerKind: v);
                        }
                      },
              ),
            ],
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Discretionary'),
              value: bo.isDiscretionary,
              onChanged: ctrl.readOnly
                  ? null
                  : (v) => ctrl.modeling.updatePlanItem(bo.id, isDiscretionary: v),
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Required (!)'),
              value: bo.itemControl.requiredRule,
              onChanged: ctrl.readOnly
                  ? null
                  : (v) => ctrl.modeling.updatePlanItem(bo.id, requiredRule: v),
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Repetition (#)'),
              value: bo.itemControl.repetitionRule,
              onChanged: ctrl.readOnly
                  ? null
                  : (v) => ctrl.modeling.updatePlanItem(bo.id, repetitionRule: v),
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Manual Activation (▷)'),
              value: bo.itemControl.manualActivationRule,
              onChanged: ctrl.readOnly
                  ? null
                  : (v) => ctrl.modeling.updatePlanItem(
                      bo.id,
                      manualActivationRule: v,
                    ),
            ),
            _buildCriteriaSection(context, ctrl, cp, bo.id),
            if (!ctrl.readOnly)
              TextButton.icon(
                icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                label: const Text(
                  'Delete',
                  style: TextStyle(color: Color(0xFFDC2626)),
                ),
                onPressed: () => ctrl.modeling.deleteElement(bo.id),
              ),
          ] else if (bo is CmmnCaseFileItem) ...<Widget>[
            _InspectorTextField(
              key: ValueKey<String>('rename_${bo.id}'),
              label: 'Name',
              value: bo.name,
              readOnly: ctrl.readOnly,
              onCommit: (val) => ctrl.modeling.renameElement(bo.id, val),
            ),
            const SizedBox(height: 6),
            Text('Case File Item (${bo.definitionType})'),
            if (!ctrl.readOnly)
              TextButton.icon(
                icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                label: const Text('Delete', style: TextStyle(color: Color(0xFFDC2626))),
                onPressed: () => ctrl.modeling.deleteElement(bo.id),
              ),
          ] else if (bo is CmmnTextAnnotation) ...<Widget>[
            _InspectorTextField(
              key: ValueKey<String>('rename_${bo.id}'),
              label: 'Text',
              value: bo.text,
              readOnly: ctrl.readOnly,
              onCommit: (val) => ctrl.modeling.renameElement(bo.id, val),
            ),
            if (!ctrl.readOnly)
              TextButton.icon(
                icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                label: const Text('Delete', style: TextStyle(color: Color(0xFFDC2626))),
                onPressed: () => ctrl.modeling.deleteElement(bo.id),
              ),
          ] else if (bo is CmmnCasePlanModel && cp != null) ...<Widget>[
            _InspectorTextField(
              key: ValueKey<String>('rename_${bo.id}'),
              label: 'Case Plan Name',
              value: bo.name,
              readOnly: ctrl.readOnly,
              onCommit: (val) => ctrl.modeling.renameElement(bo.id, val),
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-Complete'),
              value: bo.autoComplete,
              onChanged: ctrl.readOnly
                  ? null
                  : (v) => ctrl.modeling.updateCasePlanModel(bo.id, autoComplete: v),
            ),
            _buildCriteriaSection(context, ctrl, cp, bo.id),
          ] else if (bo is CmmnCriterion && cp != null) ...<Widget>[
            _buildCriterionDetailEditor(context, ctrl, cp, bo),
          ] else
            const Text(
              'Select a stage, task, milestone, listener, criterion, annotation, or case file item to inspect.',
            ),
          if (c != null) ...<Widget>[
            const Divider(height: 20),
            _buildRolesSection(context, ctrl, c),
          ],
          if (includeValidation) ...<Widget>[
            const Divider(height: 20),
            Text(
              'Validation (${issues.length})',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            for (final i in issues)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${i.severity.name.toUpperCase()}: ${i.message}',
                  style: TextStyle(
                    fontSize: 12,
                    color: i.severity == CmmnIssueSeverity.error
                        ? const Color(0xFFDC2626)
                        : const Color(0xFFD97706),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCriteriaSection(
    BuildContext context,
    CoimCmmnController ctrl,
    CmmnCasePlanModel cp,
    String ownerId,
  ) {
    final canEntry = ctrl.rules.canAttachCriterion(ownerId, CmmnCriterionKind.entry);
    final canExit = ctrl.rules.canAttachCriterion(ownerId, CmmnCriterionKind.exit);
    final attached = cp.criteria.where((cr) => cr.planItemId == ownerId).toList();
    if (!canEntry && !canExit && attached.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Divider(height: 18),
        Text(
          'Entry/Exit Criteria & Sentries',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (!ctrl.readOnly) ...<Widget>[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              if (canEntry)
                OutlinedButton.icon(
                  icon: const Icon(Icons.diamond_outlined, size: 14),
                  label: const Text('Add Entry'),
                  onPressed: () => ctrl.modeling.addCriterion(ownerId, isExit: false),
                ),
              if (canExit)
                OutlinedButton.icon(
                  icon: const Icon(Icons.diamond, size: 14),
                  label: const Text('Add Exit'),
                  onPressed: () => ctrl.modeling.addCriterion(ownerId, isExit: true),
                ),
            ],
          ),
        ],
        for (final cr in attached) ...<Widget>[
          const SizedBox(height: 8),
          _buildSentryCard(context, ctrl, cp, cr),
        ],
      ],
    );
  }

  Widget _buildCriterionDetailEditor(
    BuildContext context,
    CoimCmmnController ctrl,
    CmmnCasePlanModel cp,
    CmmnCriterion cr,
  ) {
    final sentry = cp.sentryById(cr.sentryRef);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _InspectorTextField(
          key: ValueKey<String>('rename_${cr.id}'),
          label: 'Criterion / Sentry Name',
          value: sentry?.name ?? '',
          readOnly: ctrl.readOnly,
          onCommit: (val) => ctrl.modeling.renameElement(cr.id, val),
        ),
        const SizedBox(height: 8),
        Text('Kind: ${cr.kind.name}'),
        const SizedBox(height: 8),
        _buildSentryCard(context, ctrl, cp, cr),
      ],
    );
  }

  Widget _buildSentryCard(
    BuildContext context,
    CoimCmmnController ctrl,
    CmmnCasePlanModel cp,
    CmmnCriterion cr,
  ) {
    final sentry = cp.sentryById(cr.sentryRef);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${cr.kind == CmmnCriterionKind.entry ? 'Entry' : 'Exit'} (${sentry?.id ?? cr.sentryRef})',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
              if (!ctrl.readOnly && sentry != null)
                IconButton(
                  tooltip: 'Delete sentry',
                  icon: const Icon(Icons.delete_outline, size: 16, color: Color(0xFFDC2626)),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => ctrl.modeling.deleteSentry(sentry.id),
                ),
            ],
          ),
          if (sentry != null) ...<Widget>[
            _InspectorTextField(
              key: ValueKey<String>('ifPart_${sentry.id}'),
              label: 'If Condition',
              value: sentry.ifPart ?? '',
              readOnly: ctrl.readOnly,
              onCommit: (val) => ctrl.modeling.updateSentry(
                sentry.id,
                ifPart: val.trim().isEmpty ? null : val,
                clearIfPart: val.trim().isEmpty,
              ),
            ),
            for (final op in sentry.onParts) ...<Widget>[
              const SizedBox(height: 6),
              DropdownButtonFormField<CmmnStandardEvent>(
                key: ValueKey<String>('ev_${op.id}_${op.standardEvent.name}'),
                initialValue: op.standardEvent,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'On ${op.sourceRef}',
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
                items: <DropdownMenuItem<CmmnStandardEvent>>[
                  for (final ev in CmmnStandardEvent.values)
                    DropdownMenuItem<CmmnStandardEvent>(
                      value: ev,
                      child: Text(ev.name),
                    ),
                ],
                onChanged: ctrl.readOnly
                    ? null
                    : (ev) {
                        if (ev != null) {
                          ctrl.modeling.updateSentry(
                            sentry.id,
                            onPartId: op.id,
                            standardEvent: ev,
                          );
                        }
                      },
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildRolesSection(
    BuildContext context,
    CoimCmmnController ctrl,
    CmmnCase c,
  ) {
    return _RolesEditor(
      roles: c.roles,
      readOnly: ctrl.readOnly,
      onAddRole: (name) => ctrl.modeling.addRole(name: name),
      onRemoveRole: (id) => ctrl.modeling.removeRole(id),
    );
  }

  Widget _buildValidationList(
    BuildContext context,
    List<CmmnValidationIssue> issues,
  ) {
    if (issues.isEmpty) {
      return const Center(child: Text('No validation issues.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: issues.length,
      separatorBuilder: (_, _) => const Divider(height: 12),
      itemBuilder: (_, idx) {
        final i = issues[idx];
        return Text(
          '${i.severity.name.toUpperCase()}: ${i.message}',
          style: TextStyle(
            fontSize: 12,
            color: i.severity == CmmnIssueSeverity.error
                ? const Color(0xFFDC2626)
                : const Color(0xFFD97706),
          ),
        );
      },
    );
  }
}

class _InspectorTextField extends StatefulWidget {
  const _InspectorTextField({
    super.key,
    required this.label,
    required this.value,
    required this.readOnly,
    required this.onCommit,
  });

  final String label;
  final String value;
  final bool readOnly;
  final ValueChanged<String> onCommit;

  @override
  State<_InspectorTextField> createState() => _InspectorTextFieldState();
}

class _InspectorTextFieldState extends State<_InspectorTextField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant _InspectorTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      readOnly: widget.readOnly,
      decoration: InputDecoration(
        labelText: widget.label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onSubmitted: widget.readOnly ? null : widget.onCommit,
      onEditingComplete: widget.readOnly
          ? null
          : () {
              widget.onCommit(_controller.text);
              _focusNode.unfocus();
            },
    );
  }
}

class _RolesEditor extends StatefulWidget {
  const _RolesEditor({
    required this.roles,
    required this.readOnly,
    required this.onAddRole,
    required this.onRemoveRole,
  });

  final List<CmmnRole> roles;
  final bool readOnly;
  final ValueChanged<String> onAddRole;
  final ValueChanged<String> onRemoveRole;

  @override
  State<_RolesEditor> createState() => _RolesEditorState();
}

class _RolesEditorState extends State<_RolesEditor> {
  final TextEditingController _newRoleCtrl = TextEditingController();

  @override
  void dispose() {
    _newRoleCtrl.dispose();
    super.dispose();
  }

  void _submitRole() {
    final name = _newRoleCtrl.text.trim();
    if (name.isEmpty) return;
    widget.onAddRole(name);
    _newRoleCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Case Roles (${widget.roles.length})',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 6),
        if (widget.roles.isEmpty)
          const Text('No roles defined.', style: TextStyle(fontSize: 12))
        else
          for (final r in widget.roles)
            Row(
              children: <Widget>[
                Expanded(child: Text(r.name, style: const TextStyle(fontSize: 13))),
                if (!widget.readOnly)
                  IconButton(
                    tooltip: 'Remove role',
                    icon: const Icon(Icons.close, size: 16),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => widget.onRemoveRole(r.id),
                  ),
              ],
            ),
        if (!widget.readOnly) ...<Widget>[
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _newRoleCtrl,
                  decoration: const InputDecoration(
                    hintText: 'New role name',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _submitRole(),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: 'Add role',
                icon: const Icon(Icons.add, size: 18),
                onPressed: _submitRole,
              ),
            ],
          ),
        ],
      ],
    );
  }
}
