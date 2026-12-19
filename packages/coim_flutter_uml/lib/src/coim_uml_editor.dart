import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_umlviewer/umlviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_uml_controller.dart';

enum _UmlEditorKind { controllerOnly, blank, json, xmi, asset, memory, file, document }

const Set<UmlElementKind> _classifierKinds = <UmlElementKind>{
  UmlElementKind.umlClass,
  UmlElementKind.abstractClass,
  UmlElementKind.umlInterface,
  UmlElementKind.enumeration,
  UmlElementKind.dataType,
  UmlElementKind.objectInstance,
  UmlElementKind.component,
  UmlElementKind.artifact,
  UmlElementKind.stereotype,
  UmlElementKind.metaclass,
  UmlElementKind.part,
  UmlElementKind.collaboration,
};

const List<String> _fragmentOperators = <String>['alt', 'opt', 'loop', 'par', 'break', 'ref'];

const List<UmlRelationshipKind> _sequenceMessageKinds = <UmlRelationshipKind>[
  UmlRelationshipKind.syncMessage,
  UmlRelationshipKind.asyncMessage,
  UmlRelationshipKind.replyMessage,
  UmlRelationshipKind.createMessage,
  UmlRelationshipKind.destroyMessage,
];

/// Adaptive native Flutter UML 2.5 editor covering all 14 diagram types with
/// diagram-kind-aware palette, interactive connect tool, shared semantic
/// repository browser, and domain-specific inspectors.
class CoimUmlEditor extends StatefulWidget {
  const CoimUmlEditor({
    super.key,
    required CoimUmlController this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _UmlEditorKind.controllerOnly,
       modelName = 'UML Model',
       initialKind = UmlDiagramKind.classDiagram,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlEditor.blank({
    super.key,
    this.modelName = 'UML Model',
    this.initialKind = UmlDiagramKind.classDiagram,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _UmlEditorKind.blank,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlEditor.json(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _UmlEditorKind.json,
       modelName = 'UML Model',
       initialKind = UmlDiagramKind.classDiagram,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlEditor.xmi(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _UmlEditorKind.xmi,
       modelName = 'UML Model',
       initialKind = UmlDiagramKind.classDiagram,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlEditor.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _UmlEditorKind.asset,
       modelName = 'UML Model',
       initialKind = UmlDiagramKind.classDiagram,
       source = null,
       bytes = null,
       file = null,
       model = null;

  const CoimUmlEditor.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _UmlEditorKind.memory,
       modelName = 'UML Model',
       initialKind = UmlDiagramKind.classDiagram,
       source = null,
       assetPath = null,
       assetBundle = null,
       file = null,
       model = null;

  const CoimUmlEditor.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _UmlEditorKind.file,
       modelName = 'UML Model',
       initialKind = UmlDiagramKind.classDiagram,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       model = null;

  const CoimUmlEditor.document(
    UmlModel this.model, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _UmlEditorKind.document,
       modelName = 'UML Model',
       initialKind = UmlDiagramKind.classDiagram,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  final _UmlEditorKind _kind;
  final String modelName;
  final UmlDiagramKind initialKind;
  final String? source;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final UmlModel? model;
  final CoimUmlController? controller;
  final UmlThemeData? theme;
  final bool readOnly;
  final bool showToolbar;
  final bool showInspector;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;
  final Widget Function(BuildContext context, CoimUmlController controller)? toolbarBuilder;
  final Widget Function(BuildContext context, CoimUmlController controller)? inspectorBuilder;
  final List<DiagramElementRenderer> customRenderers;
  final CustomPainter? canvasForegroundPainter;
  final DiagramOverlayLayerBuilder? canvasOverlayBuilder;
  final void Function(UmlDocumentChangeEvent event)? onChanged;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> elements)? onSelectionChanged;
  final void Function(Object error)? onError;

  @override
  State<CoimUmlEditor> createState() => _CoimUmlEditorState();
}

class _CoimUmlEditorState extends State<CoimUmlEditor> {
  late CoimUmlController _controller;
  bool _ownsController = false;
  bool _loading = false;
  Object? _error;
  int _loadEpoch = 0;
  StreamSubscription<UmlDocumentChangeEvent>? _changesSub;
  VoidCallback? _selectionUnsub;
  List<String> _lastSelectionIds = const <String>[];

  UmlRelationshipKind? _connectKind;
  final TextEditingController _browserSearchCtrl = TextEditingController();
  String _browserQuery = '';

  // Sequence quick "+ Message" draft state.
  String? _msgSourceId;
  String? _msgTargetId;
  UmlRelationshipKind _msgKind = UmlRelationshipKind.syncMessage;
  final TextEditingController _msgLabelCtrl = TextEditingController(text: 'call()');
  final TextEditingController _msgYCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        CoimUmlController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          readOnly: widget.readOnly,
        );
    if (widget.controller != null) {
      if (widget.theme != null) _controller.updateTheme(widget.theme!);
      if (widget.readOnly != _controller.readOnly) _controller.readOnly = widget.readOnly;
    }
    _attachListeners();
    _loadSource(inInitState: true);
    _browserSearchCtrl.addListener(() {
      if (_browserQuery != _browserSearchCtrl.text) {
        setState(() => _browserQuery = _browserSearchCtrl.text);
      }
    });
  }

  void _attachListeners() {
    _changesSub?.cancel();
    _changesSub = _controller.changes.listen((ev) => widget.onChanged?.call(ev));
    _selectionUnsub?.call();
    _lastSelectionIds = _controller.selectedElements.map((e) => e.id).toList(growable: false);
    _selectionUnsub = _controller.modeler.eventBus.on('selection.changed', (_) {
      final sel = _controller.selectedElements;
      final ids = sel.map((e) => e.id).toList(growable: false);
      if (!_stringListsEqual(ids, _lastSelectionIds)) {
        _lastSelectionIds = ids;
        widget.onSelectionChanged?.call(sel);
      }
      return null;
    });
  }

  static bool _stringListsEqual(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _loadSource({required bool inInitState}) {
    final epoch = ++_loadEpoch;
    _error = null;
    _loading = false;
    try {
      switch (widget._kind) {
        case _UmlEditorKind.controllerOnly:
          break;
        case _UmlEditorKind.blank:
          _controller.createBlankModel(name: widget.modelName, initialKind: widget.initialKind);
        case _UmlEditorKind.json:
          _controller.importJson(widget.source!);
        case _UmlEditorKind.xmi:
          _controller.importXmi(widget.source!);
        case _UmlEditorKind.memory:
          _controller.importBytes(widget.bytes!);
        case _UmlEditorKind.document:
          _controller.importModel(widget.model!);
        case _UmlEditorKind.file:
          _loading = true;
          widget.file!.readAsBytes().then((b) {
            if (!mounted || epoch != _loadEpoch) return;
            setState(() {
              _loading = false;
              try {
                _controller.importBytes(b);
              } catch (e) {
                _error = e;
                widget.onError?.call(e);
              }
            });
          }).catchError((Object e) {
            if (!mounted || epoch != _loadEpoch) return;
            widget.onError?.call(e);
            setState(() {
              _loading = false;
              _error = e;
            });
          });
        case _UmlEditorKind.asset:
          _loading = true;
          final bundle = widget.assetBundle ?? rootBundle;
          bundle.loadString(widget.assetPath!).then((s) {
            if (!mounted || epoch != _loadEpoch) return;
            setState(() {
              _loading = false;
              try {
                _controller.importBytes(Uint8List.fromList(utf8.encode(s)));
              } catch (e) {
                _error = e;
                widget.onError?.call(e);
              }
            });
          }).catchError((Object e) {
            if (!mounted || epoch != _loadEpoch) return;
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
    if (!inInitState && mounted) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant CoimUmlEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerChanged = widget.controller != oldWidget.controller;
    if (controllerChanged) {
      _changesSub?.cancel();
      _selectionUnsub?.call();
      _selectionUnsub = null;
      if (_ownsController) _controller.dispose();
      _ownsController = widget.controller == null;
      _controller = widget.controller ??
          CoimUmlController(
            theme: widget.theme,
            customRenderers: widget.customRenderers,
            readOnly: widget.readOnly,
          );
      _attachListeners();
    }

    if (widget.readOnly != oldWidget.readOnly) {
      _controller.readOnly = widget.readOnly;
    }
    if (widget.theme != oldWidget.theme && widget.theme != null) {
      _controller.updateTheme(widget.theme!);
    }

    final sourceChanged =
        widget._kind != oldWidget._kind ||
        widget.modelName != oldWidget.modelName ||
        widget.initialKind != oldWidget.initialKind ||
        widget.source != oldWidget.source ||
        widget.assetPath != oldWidget.assetPath ||
        widget.assetBundle != oldWidget.assetBundle ||
        widget.bytes != oldWidget.bytes ||
        widget.file != oldWidget.file ||
        widget.model != oldWidget.model;
    if (sourceChanged || (controllerChanged && widget._kind != _UmlEditorKind.controllerOnly)) {
      _loadSource(inInitState: false);
    }
  }

  @override
  void dispose() {
    _loadEpoch++;
    _changesSub?.cancel();
    _selectionUnsub?.call();
    _selectionUnsub = null;
    _browserSearchCtrl.dispose();
    _msgLabelCtrl.dispose();
    _msgYCtrl.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  UmlRelationshipKind _activeConnectKind(UmlDiagram diag) {
    final allowedRels = _controller.rules.allowedRelationshipKinds(diag.kind);
    final current = _connectKind;
    if (current != null && allowedRels.contains(current)) return current;
    return allowedRels.first;
  }

  void _handleDeleteElements(List<DiagramElement> elements) {
    for (final el in elements) {
      final bo = el.businessObject;
      if (bo is UmlElement) {
        _controller.modeling.deleteElement(bo.id);
      } else if (bo is UmlRelationship) {
        _controller.modeling.deleteRelationship(bo.id);
      }
    }
  }

  void _handleDirectEdit(DiagramElement el, String nextValue) {
    final trimmed = nextValue.trim();
    if (trimmed.isEmpty) return;
    final bo = el.businessObject;
    if (bo is UmlElement) {
      _controller.modeling.renameElement(bo.id, trimmed);
    } else if (bo is UmlRelationship) {
      _controller.modeling.updateRelationship(bo.id, label: trimmed);
    }
  }

  Future<void> _showRenameDiagramDialog(BuildContext context, UmlDiagram diag) async {
    final ctrl = TextEditingController(text: diag.name);
    final next = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename diagram'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()), child: const Text('Rename')),
        ],
      ),
    );
    ctrl.dispose();
    if (next != null && next.isNotEmpty) {
      _controller.modeling.renameDiagram(diag.id, next);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return widget.errorBuilder?.call(context, _error!) ??
          Center(child: Text('Failed to load UML: $_error'));
    }
    if (_loading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator());
    }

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
            final allowedRels = diag == null
                ? const <UmlRelationshipKind>[]
                : ctrl.rules.allowedRelationshipKinds(diag.kind);
            final activeRelKind = diag == null || allowedRels.isEmpty
                ? null
                : _activeConnectKind(diag);
            final connectActive = ctrl.interaction.activeTool == DiagramToolMode.connect;

            return Column(
              children: <Widget>[
                // Diagram tab bar + Rename/Delete + "+ New Diagram" across all 14 kinds.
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
                        if (!ctrl.readOnly && diag != null) ...<Widget>[
                          IconButton(
                            tooltip: 'Rename diagram',
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            onPressed: () => _showRenameDiagramDialog(context, diag),
                          ),
                          IconButton(
                            tooltip: 'Delete diagram',
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () => ctrl.modeling.deleteDiagram(diag.id),
                          ),
                        ],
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
                // Diagram-kind-aware palette toolbar (untruncated).
                if (widget.showToolbar)
                  widget.toolbarBuilder != null
                      ? widget.toolbarBuilder!(context, ctrl)
                      : SingleChildScrollView(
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
                                const VerticalDivider(width: 12),
                                for (final k in allowed)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: OutlinedButton(
                                      onPressed: () => ctrl.modeling.createElement(name: k.name, kind: k),
                                      child: Text(k.name, style: const TextStyle(fontSize: 11.5)),
                                    ),
                                  ),
                                if (allowedRels.isNotEmpty && activeRelKind != null) ...<Widget>[
                                  const SizedBox(width: 6),
                                  FilterChip(
                                    label: const Text('Connect', style: TextStyle(fontSize: 11.5)),
                                    avatar: const Icon(Icons.call_made, size: 16),
                                    selected: connectActive,
                                    onSelected: (on) => ctrl.interaction.setTool(
                                      on ? DiagramToolMode.connect : DiagramToolMode.select,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  DropdownButton<UmlRelationshipKind>(
                                    value: activeRelKind,
                                    isDense: true,
                                    underline: const SizedBox.shrink(),
                                    items: <DropdownMenuItem<UmlRelationshipKind>>[
                                      for (final rk in allowedRels)
                                        DropdownMenuItem(
                                          value: rk,
                                          child: Text(rk.name, style: const TextStyle(fontSize: 11.5)),
                                        ),
                                    ],
                                    onChanged: (rk) {
                                      if (rk == null) return;
                                      setState(() => _connectKind = rk);
                                      ctrl.interaction.setTool(DiagramToolMode.connect);
                                    },
                                  ),
                                ],
                                IconButton(
                                  tooltip: 'Auto layout',
                                  icon: const Icon(Icons.auto_fix_high, size: 18),
                                  onPressed: ctrl.runAutoLayout,
                                ),
                              ],
                              IconButton(
                                tooltip: 'Fit view',
                                icon: const Icon(Icons.fit_screen, size: 18),
                                onPressed: ctrl.zoomToFit,
                              ),
                              if (isPhone && widget.showInspector)
                                IconButton(
                                  tooltip: 'Inspector',
                                  icon: const Icon(Icons.tune, size: 18),
                                  onPressed: () => showModalBottomSheet<void>(
                                    context: context,
                                    isScrollControlled: true,
                                    builder: (_) => AnimatedBuilder(
                                      animation: Listenable.merge(<Listenable>[ctrl, ctrl.interaction]),
                                      builder: (sheetCtx, _) => SizedBox(
                                        height: MediaQuery.of(sheetCtx).size.height * 0.72,
                                        child: widget.inspectorBuilder != null
                                            ? widget.inspectorBuilder!(sheetCtx, ctrl)
                                            : _buildInspector(sheetCtx, ctrl),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                Expanded(
                  child: !ctrl.hasDocument
                      ? (widget.emptyBuilder?.call(context) ??
                            const Center(child: Text('No UML diagram loaded')))
                      : Row(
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
                                labelResolver: HeadlessUmlViewer.resolveLabel,
                                directEditInitialText: HeadlessUmlViewer.resolveLabel,
                                onCommitDirectEdit: _handleDirectEdit,
                                onDeleteElements: _handleDeleteElements,
                                onElementTap: widget.onElementTap,
                                onConnectElements: (src, tgt) {
                                  if (diag == null || allowedRels.isEmpty) return;
                                  final relKind = _activeConnectKind(diag);
                                  ctrl.modeling.connect(
                                    kind: relKind,
                                    sourceId: src.id,
                                    targetId: tgt.id,
                                  );
                                },
                                canConnectPredicate: (src, tgt) {
                                  if (diag == null || allowedRels.isEmpty) return false;
                                  final sBo = src.businessObject;
                                  final tBo = tgt.businessObject;
                                  if (sBo is! UmlElement || tBo is! UmlElement) return false;
                                  return ctrl.rules.canConnect(
                                    diag.kind,
                                    _activeConnectKind(diag),
                                    sBo,
                                    tBo,
                                  );
                                },
                                foregroundPainter: widget.canvasForegroundPainter,
                                overlayBuilder: widget.canvasOverlayBuilder,
                              ),
                            ),
                            if (widget.showInspector && !isPhone)
                              SizedBox(
                                width: 320,
                                child: widget.inspectorBuilder != null
                                    ? widget.inspectorBuilder!(context, ctrl)
                                    : _buildInspector(context, ctrl),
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

  Widget _buildInspector(BuildContext context, CoimUmlController ctrl) {
    final bo = ctrl.primarySelection?.businessObject;
    final diag = ctrl.activeDiagram;
    final shared = ctrl.model?.elements ?? const <UmlElement>[];
    final q = _browserQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? shared
        : shared
              .where((e) => e.name.toLowerCase().contains(q) || e.kind.name.toLowerCase().contains(q))
              .toList(growable: false);

    return Material(
      elevation: 1,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: <Widget>[
          Text('UML Inspector', style: Theme.of(context).textTheme.titleSmall),
          const Divider(height: 16),
          if (bo is UmlElement)
            ..._buildElementInspector(context, ctrl, bo, diag)
          else if (bo is UmlRelationship)
            ..._buildRelationshipInspector(context, ctrl, bo, diag)
          else
            const Text('Select a UML element or relationship to inspect or reuse.'),
          if (diag != null && diag.kind == UmlDiagramKind.sequenceDiagram && !ctrl.readOnly) ...<Widget>[
            const Divider(height: 20),
            _buildSequenceMessageCreator(context, ctrl, diag),
          ],
          const Divider(height: 20),
          Text('Model Browser (${filtered.length}/${shared.length})', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          TextField(
            controller: _browserSearchCtrl,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Filter elements…',
              prefixIcon: const Icon(Icons.search, size: 16),
              suffixIcon: _browserQuery.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => _browserSearchCtrl.clear(),
                    ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 6),
          for (final el in filtered)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(el.name),
              subtitle: Text('${el.kind.name} · ${ctrl.model!.diagramsUsing(el.id).length} view(s)'),
              onTap: () => ctrl.focusElement(el.id),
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

  List<Widget> _buildElementInspector(
    BuildContext context,
    CoimUmlController ctrl,
    UmlElement bo,
    UmlDiagram? diag,
  ) {
    final isClassifier = _classifierKinds.contains(bo.kind);
    final isEnum = bo.kind == UmlElementKind.enumeration;
    final isState = bo.kind == UmlElementKind.state || bo.kind == UmlElementKind.compositeState;
    final isFragment = bo.kind == UmlElementKind.combinedFragment;
    final isTiming = bo.kind == UmlElementKind.timingTimeline;

    return <Widget>[
      Text('Kind: ${bo.kind.name}', style: Theme.of(context).textTheme.bodySmall),
      Text('Used in ${ctrl.model?.diagramsUsing(bo.id).length ?? 0} diagram(s)', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 8),
      _UmlTextField(
        key: ValueKey('el_name_${bo.id}'),
        label: 'Name',
        value: bo.name,
        enabled: !ctrl.readOnly,
        onCommit: (v) {
          if (v.isNotEmpty && v != bo.name) ctrl.modeling.renameElement(bo.id, v);
        },
      ),
      const SizedBox(height: 6),
      _UmlTextField(
        key: ValueKey('el_stereo_${bo.id}'),
        label: 'Stereotype',
        value: bo.stereotype ?? '',
        enabled: !ctrl.readOnly,
        onCommit: (v) => ctrl.modeling.updateElement(bo.id, stereotype: v),
      ),
      if (isFragment) ...<Widget>[
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: ValueKey('frag_op_${bo.id}_${bo.fragmentOperator}'),
          initialValue: _fragmentOperators.contains(bo.fragmentOperator) ? bo.fragmentOperator : 'alt',
          decoration: const InputDecoration(labelText: 'Operator', isDense: true, border: OutlineInputBorder()),
          items: <DropdownMenuItem<String>>[
            for (final op in _fragmentOperators) DropdownMenuItem(value: op, child: Text(op)),
          ],
          onChanged: ctrl.readOnly
              ? null
              : (op) {
                  if (op != null) ctrl.modeling.updateElement(bo.id, fragmentOperator: op);
                },
        ),
      ],
      if (isState) ...<Widget>[
        const SizedBox(height: 8),
        _UmlTextField(
          key: ValueKey('el_entry_${bo.id}'),
          label: 'Entry action',
          value: bo.entryAction ?? '',
          enabled: !ctrl.readOnly,
          onCommit: (v) => ctrl.modeling.updateElement(bo.id, entryAction: v),
        ),
        const SizedBox(height: 6),
        _UmlTextField(
          key: ValueKey('el_do_${bo.id}'),
          label: 'Do activity',
          value: bo.doActivity ?? '',
          enabled: !ctrl.readOnly,
          onCommit: (v) => ctrl.modeling.updateElement(bo.id, doActivity: v),
        ),
        const SizedBox(height: 6),
        _UmlTextField(
          key: ValueKey('el_exit_${bo.id}'),
          label: 'Exit action',
          value: bo.exitAction ?? '',
          enabled: !ctrl.readOnly,
          onCommit: (v) => ctrl.modeling.updateElement(bo.id, exitAction: v),
        ),
      ],
      if (isClassifier) ...<Widget>[
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: <Widget>[
            Text('Attributes (${bo.attributes.length})', style: Theme.of(context).textTheme.labelLarge),
            if (!ctrl.readOnly)
              OutlinedButton(
                onPressed: () => ctrl.modeling.addAttribute(
                  bo.id,
                  UmlAttribute(name: 'field${bo.attributes.length + 1}', type: 'String'),
                ),
                child: const Text('+ Attr'),
              ),
          ],
        ),
        for (var i = 0; i < bo.attributes.length; i++)
          _AttributeRow(
            key: ValueKey('attr_${bo.id}_$i'),
            attribute: bo.attributes[i],
            readOnly: ctrl.readOnly,
            onChanged: (next) => ctrl.modeling.updateAttribute(bo.id, i, next),
            onDelete: () => ctrl.modeling.removeAttribute(bo.id, i),
          ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: <Widget>[
            Text('Operations (${bo.operations.length})', style: Theme.of(context).textTheme.labelLarge),
            if (!ctrl.readOnly)
              OutlinedButton(
                onPressed: () => ctrl.modeling.addOperation(
                  bo.id,
                  UmlOperation(name: 'op${bo.operations.length + 1}', returnType: 'void'),
                ),
                child: const Text('+ Op'),
              ),
          ],
        ),
        for (var i = 0; i < bo.operations.length; i++)
          _OperationRow(
            key: ValueKey('op_${bo.id}_$i'),
            operation: bo.operations[i],
            readOnly: ctrl.readOnly,
            onChanged: (next) => ctrl.modeling.updateOperation(bo.id, i, next),
            onDelete: () => ctrl.modeling.removeOperation(bo.id, i),
          ),
      ],
      if (isEnum) ...<Widget>[
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: <Widget>[
            Text('Literals (${bo.literals.length})', style: Theme.of(context).textTheme.labelLarge),
            if (!ctrl.readOnly)
              OutlinedButton(
                onPressed: () => ctrl.modeling.addEnumLiteral(bo.id, 'VALUE_${bo.literals.length + 1}'),
                child: const Text('+ Literal'),
              ),
          ],
        ),
        for (var i = 0; i < bo.literals.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              children: <Widget>[
                Expanded(child: Text(bo.literals[i], style: const TextStyle(fontSize: 12))),
                if (!ctrl.readOnly)
                  IconButton(
                    tooltip: 'Remove literal',
                    icon: const Icon(Icons.delete_outline, size: 16),
                    onPressed: () => ctrl.modeling.removeEnumLiteral(bo.id, i),
                  ),
              ],
            ),
          ),
      ],
      if (isTiming) ...<Widget>[
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: <Widget>[
            Text('Timing Intervals (${bo.timingIntervals.length})', style: Theme.of(context).textTheme.labelLarge),
            if (!ctrl.readOnly)
              OutlinedButton(
                onPressed: () {
                  final lastEnd = bo.timingIntervals.isEmpty ? 0.0 : bo.timingIntervals.last.endTick;
                  ctrl.modeling.addTimingInterval(
                    bo.id,
                    UmlTimingInterval(stateName: 'State${bo.timingIntervals.length + 1}', startTick: lastEnd, endTick: lastEnd + 2),
                  );
                },
                child: const Text('+ Interval'),
              ),
          ],
        ),
        for (var i = 0; i < bo.timingIntervals.length; i++)
          _TimingIntervalRow(
            key: ValueKey('ti_${bo.id}_$i'),
            interval: bo.timingIntervals[i],
            readOnly: ctrl.readOnly,
            onChanged: (next) => ctrl.modeling.updateTimingInterval(bo.id, i, next),
            onDelete: () => ctrl.modeling.removeTimingInterval(bo.id, i),
          ),
      ],
      if (!ctrl.readOnly) ...<Widget>[
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: <Widget>[
            if (diag != null)
              OutlinedButton(
                onPressed: () => ctrl.modeling.removeFromDiagram(bo.id, diag.id),
                child: const Text('Remove from diagram'),
              ),
            TextButton(
              onPressed: () => ctrl.modeling.deleteElement(bo.id),
              child: const Text('Delete from model', style: TextStyle(color: Color(0xFFDC2626))),
            ),
          ],
        ),
      ],
    ];
  }

  List<Widget> _buildRelationshipInspector(
    BuildContext context,
    CoimUmlController ctrl,
    UmlRelationship rel,
    UmlDiagram? diag,
  ) {
    final allowed = diag == null
        ? <UmlRelationshipKind>[rel.kind]
        : <UmlRelationshipKind>{rel.kind, ...ctrl.rules.allowedRelationshipKinds(diag.kind)}.toList();
    return <Widget>[
      Text('Relationship: ${rel.id}', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 8),
      DropdownButtonFormField<UmlRelationshipKind>(
        key: ValueKey('rel_kind_${rel.id}_${rel.kind.name}'),
        initialValue: rel.kind,
        decoration: const InputDecoration(labelText: 'Kind', isDense: true, border: OutlineInputBorder()),
        items: <DropdownMenuItem<UmlRelationshipKind>>[
          for (final rk in allowed) DropdownMenuItem(value: rk, child: Text(rk.name, style: const TextStyle(fontSize: 12))),
        ],
        onChanged: ctrl.readOnly
            ? null
            : (rk) {
                if (rk != null) ctrl.modeling.updateRelationship(rel.id, kind: rk);
              },
      ),
      const SizedBox(height: 6),
      _UmlTextField(
        key: ValueKey('rel_label_${rel.id}'),
        label: 'Label',
        value: rel.label,
        enabled: !ctrl.readOnly,
        onCommit: (v) => ctrl.modeling.updateRelationship(rel.id, label: v),
      ),
      const SizedBox(height: 6),
      Row(
        children: <Widget>[
          Expanded(
            child: _UmlTextField(
              key: ValueKey('rel_sm_${rel.id}'),
              label: 'Src mult',
              value: rel.sourceMultiplicity ?? '',
              enabled: !ctrl.readOnly,
              onCommit: (v) => ctrl.modeling.updateRelationship(rel.id, sourceMultiplicity: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _UmlTextField(
              key: ValueKey('rel_tm_${rel.id}'),
              label: 'Tgt mult',
              value: rel.targetMultiplicity ?? '',
              enabled: !ctrl.readOnly,
              onCommit: (v) => ctrl.modeling.updateRelationship(rel.id, targetMultiplicity: v),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Row(
        children: <Widget>[
          Expanded(
            child: _UmlTextField(
              key: ValueKey('rel_sr_${rel.id}'),
              label: 'Src role',
              value: rel.sourceRole ?? '',
              enabled: !ctrl.readOnly,
              onCommit: (v) => ctrl.modeling.updateRelationship(rel.id, sourceRole: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _UmlTextField(
              key: ValueKey('rel_tr_${rel.id}'),
              label: 'Tgt role',
              value: rel.targetRole ?? '',
              enabled: !ctrl.readOnly,
              onCommit: (v) => ctrl.modeling.updateRelationship(rel.id, targetRole: v),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      _UmlTextField(
        key: ValueKey('rel_trig_${rel.id}'),
        label: 'Trigger',
        value: rel.trigger ?? '',
        enabled: !ctrl.readOnly,
        onCommit: (v) => ctrl.modeling.updateRelationship(rel.id, trigger: v),
      ),
      const SizedBox(height: 6),
      _UmlTextField(
        key: ValueKey('rel_guard_${rel.id}'),
        label: 'Guard',
        value: rel.guard ?? '',
        enabled: !ctrl.readOnly,
        onCommit: (v) => ctrl.modeling.updateRelationship(rel.id, guard: v),
      ),
      const SizedBox(height: 6),
      _UmlTextField(
        key: ValueKey('rel_effect_${rel.id}'),
        label: 'Effect',
        value: rel.effect ?? '',
        enabled: !ctrl.readOnly,
        onCommit: (v) => ctrl.modeling.updateRelationship(rel.id, effect: v),
      ),
      if (!ctrl.readOnly) ...<Widget>[
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => ctrl.modeling.deleteRelationship(rel.id),
          child: const Text('Delete relationship', style: TextStyle(color: Color(0xFFDC2626))),
        ),
      ],
    ];
  }

  Widget _buildSequenceMessageCreator(
    BuildContext context,
    CoimUmlController ctrl,
    UmlDiagram diag,
  ) {
    final lifelines = <UmlElement>[
      for (final n in diag.nodes)
        if (ctrl.model?.elementById(n.elementId) case final el?)
          if (el.kind == UmlElementKind.lifeline) el,
    ];
    if (lifelines.isEmpty) {
      return const Text('Add lifelines to create sequence messages.', style: TextStyle(fontSize: 12));
    }
    final ids = lifelines.map((e) => e.id).toSet();
    final srcId = ids.contains(_msgSourceId) ? _msgSourceId! : lifelines.first.id;
    final tgtId = ids.contains(_msgTargetId)
        ? _msgTargetId!
        : (lifelines.length > 1 ? lifelines[1].id : lifelines.first.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Sequence Message', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('seq_src_$srcId'),
                initialValue: srcId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'From', isDense: true, border: OutlineInputBorder()),
                items: <DropdownMenuItem<String>>[
                  for (final ll in lifelines)
                    DropdownMenuItem(value: ll.id, child: Text(ll.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                ],
                onChanged: (v) => setState(() => _msgSourceId = v),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('seq_tgt_$tgtId'),
                initialValue: tgtId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'To', isDense: true, border: OutlineInputBorder()),
                items: <DropdownMenuItem<String>>[
                  for (final ll in lifelines)
                    DropdownMenuItem(value: ll.id, child: Text(ll.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                ],
                onChanged: (v) => setState(() => _msgTargetId = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<UmlRelationshipKind>(
          initialValue: _msgKind,
          decoration: const InputDecoration(labelText: 'Message kind', isDense: true, border: OutlineInputBorder()),
          items: <DropdownMenuItem<UmlRelationshipKind>>[
            for (final k in _sequenceMessageKinds)
              DropdownMenuItem(value: k, child: Text(k.name, style: const TextStyle(fontSize: 12))),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _msgKind = v);
          },
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              flex: 2,
              child: TextField(
                controller: _msgLabelCtrl,
                decoration: const InputDecoration(labelText: 'Label', isDense: true, border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                controller: _msgYCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Y (opt)', isDense: true, border: OutlineInputBorder()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          icon: const Icon(Icons.add, size: 16),
          label: const Text('Add Message'),
          onPressed: () {
            final parsedY = double.tryParse(_msgYCtrl.text.trim());
            ctrl.modeling.connect(
              kind: _msgKind,
              sourceId: srcId,
              targetId: tgtId,
              label: _msgLabelCtrl.text.trim(),
              messageY: parsedY,
              diagramId: diag.id,
            );
          },
        ),
      ],
    );
  }
}

class _UmlTextField extends StatefulWidget {
  const _UmlTextField({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onCommit,
  });

  final String label;
  final String value;
  final bool enabled;
  final ValueChanged<String> onCommit;

  @override
  State<_UmlTextField> createState() => _UmlTextFieldState();
}

class _UmlTextFieldState extends State<_UmlTextField> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _UmlTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _ctrl.text) {
      _ctrl.text = widget.value;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      enabled: widget.enabled,
      decoration: InputDecoration(
        labelText: widget.label,
        isDense: true,
        border: const OutlineInputBorder(),
        suffixIcon: widget.enabled
            ? IconButton(
                tooltip: 'Apply ${widget.label}',
                icon: const Icon(Icons.check, size: 16),
                onPressed: () => widget.onCommit(_ctrl.text.trim()),
              )
            : null,
      ),
      onSubmitted: (v) => widget.onCommit(v.trim()),
    );
  }
}

class _AttributeRow extends StatefulWidget {
  const _AttributeRow({
    super.key,
    required this.attribute,
    required this.readOnly,
    required this.onChanged,
    required this.onDelete,
  });

  final UmlAttribute attribute;
  final bool readOnly;
  final ValueChanged<UmlAttribute> onChanged;
  final VoidCallback onDelete;

  @override
  State<_AttributeRow> createState() => _AttributeRowState();
}

class _AttributeRowState extends State<_AttributeRow> {
  late final TextEditingController _name = TextEditingController(text: widget.attribute.name);
  late final TextEditingController _type = TextEditingController(text: widget.attribute.type);
  late final TextEditingController _mult = TextEditingController(text: widget.attribute.multiplicity ?? '');
  late UmlVisibility _vis = widget.attribute.visibility;

  @override
  void didUpdateWidget(covariant _AttributeRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.attribute.name != _name.text) _name.text = widget.attribute.name;
    if (widget.attribute.type != _type.text) _type.text = widget.attribute.type;
    final m = widget.attribute.multiplicity ?? '';
    if (m != _mult.text) _mult.text = m;
    _vis = widget.attribute.visibility;
  }

  void _emit() {
    widget.onChanged(
      UmlAttribute(
        name: _name.text.trim(),
        type: _type.text.trim().isEmpty ? 'String' : _type.text.trim(),
        visibility: _vis,
        multiplicity: _mult.text.trim().isEmpty ? null : _mult.text.trim(),
        defaultValue: widget.attribute.defaultValue,
        isStatic: widget.attribute.isStatic,
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _type.dispose();
    _mult.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: <Widget>[
          DropdownButton<UmlVisibility>(
            value: _vis,
            isDense: true,
            items: <DropdownMenuItem<UmlVisibility>>[
              for (final v in UmlVisibility.values) DropdownMenuItem(value: v, child: Text(v.symbol)),
            ],
            onChanged: widget.readOnly
                ? null
                : (v) {
                    if (v == null) return;
                    setState(() => _vis = v);
                    _emit();
                  },
          ),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: _name,
              enabled: !widget.readOnly,
              decoration: const InputDecoration(hintText: 'name', isDense: true, border: OutlineInputBorder()),
              onSubmitted: (_) => _emit(),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: _type,
              enabled: !widget.readOnly,
              decoration: const InputDecoration(hintText: 'type', isDense: true, border: OutlineInputBorder()),
              onSubmitted: (_) => _emit(),
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 46,
            child: TextField(
              controller: _mult,
              enabled: !widget.readOnly,
              decoration: const InputDecoration(hintText: '1..*', isDense: true, border: OutlineInputBorder()),
              onSubmitted: (_) => _emit(),
            ),
          ),
          if (!widget.readOnly)
            IconButton(
              tooltip: 'Remove attribute',
              icon: const Icon(Icons.delete_outline, size: 16),
              onPressed: widget.onDelete,
            ),
        ],
      ),
    );
  }
}

class _OperationRow extends StatefulWidget {
  const _OperationRow({
    super.key,
    required this.operation,
    required this.readOnly,
    required this.onChanged,
    required this.onDelete,
  });

  final UmlOperation operation;
  final bool readOnly;
  final ValueChanged<UmlOperation> onChanged;
  final VoidCallback onDelete;

  @override
  State<_OperationRow> createState() => _OperationRowState();
}

class _OperationRowState extends State<_OperationRow> {
  late final TextEditingController _name = TextEditingController(text: widget.operation.name);
  late final TextEditingController _ret = TextEditingController(text: widget.operation.returnType);
  late UmlVisibility _vis = widget.operation.visibility;

  @override
  void didUpdateWidget(covariant _OperationRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.operation.name != _name.text) _name.text = widget.operation.name;
    if (widget.operation.returnType != _ret.text) _ret.text = widget.operation.returnType;
    _vis = widget.operation.visibility;
  }

  void _emit() {
    widget.onChanged(
      UmlOperation(
        name: _name.text.trim(),
        parameters: widget.operation.parameters,
        returnType: _ret.text.trim().isEmpty ? 'void' : _ret.text.trim(),
        visibility: _vis,
        isAbstract: widget.operation.isAbstract,
        isStatic: widget.operation.isStatic,
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _ret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: <Widget>[
          DropdownButton<UmlVisibility>(
            value: _vis,
            isDense: true,
            items: <DropdownMenuItem<UmlVisibility>>[
              for (final v in UmlVisibility.values) DropdownMenuItem(value: v, child: Text(v.symbol)),
            ],
            onChanged: widget.readOnly
                ? null
                : (v) {
                    if (v == null) return;
                    setState(() => _vis = v);
                    _emit();
                  },
          ),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: _name,
              enabled: !widget.readOnly,
              decoration: const InputDecoration(hintText: 'op', isDense: true, border: OutlineInputBorder()),
              onSubmitted: (_) => _emit(),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: _ret,
              enabled: !widget.readOnly,
              decoration: const InputDecoration(hintText: 'return', isDense: true, border: OutlineInputBorder()),
              onSubmitted: (_) => _emit(),
            ),
          ),
          if (!widget.readOnly)
            IconButton(
              tooltip: 'Remove operation',
              icon: const Icon(Icons.delete_outline, size: 16),
              onPressed: widget.onDelete,
            ),
        ],
      ),
    );
  }
}

class _TimingIntervalRow extends StatefulWidget {
  const _TimingIntervalRow({
    super.key,
    required this.interval,
    required this.readOnly,
    required this.onChanged,
    required this.onDelete,
  });

  final UmlTimingInterval interval;
  final bool readOnly;
  final ValueChanged<UmlTimingInterval> onChanged;
  final VoidCallback onDelete;

  @override
  State<_TimingIntervalRow> createState() => _TimingIntervalRowState();
}

class _TimingIntervalRowState extends State<_TimingIntervalRow> {
  late final TextEditingController _state = TextEditingController(text: widget.interval.stateName);
  late final TextEditingController _start = TextEditingController(text: '${widget.interval.startTick}');
  late final TextEditingController _end = TextEditingController(text: '${widget.interval.endTick}');

  @override
  void didUpdateWidget(covariant _TimingIntervalRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.interval.stateName != _state.text) _state.text = widget.interval.stateName;
    final s = '${widget.interval.startTick}';
    if (s != _start.text) _start.text = s;
    final e = '${widget.interval.endTick}';
    if (e != _end.text) _end.text = e;
  }

  void _emit() {
    widget.onChanged(
      UmlTimingInterval(
        stateName: _state.text.trim(),
        startTick: double.tryParse(_start.text.trim()) ?? widget.interval.startTick,
        endTick: double.tryParse(_end.text.trim()) ?? widget.interval.endTick,
      ),
    );
  }

  @override
  void dispose() {
    _state.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 2,
            child: TextField(
              controller: _state,
              enabled: !widget.readOnly,
              decoration: const InputDecoration(hintText: 'state', isDense: true, border: OutlineInputBorder()),
              onSubmitted: (_) => _emit(),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: _start,
              enabled: !widget.readOnly,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'start', isDense: true, border: OutlineInputBorder()),
              onSubmitted: (_) => _emit(),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: _end,
              enabled: !widget.readOnly,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'end', isDense: true, border: OutlineInputBorder()),
              onSubmitted: (_) => _emit(),
            ),
          ),
          if (!widget.readOnly)
            IconButton(
              tooltip: 'Remove interval',
              icon: const Icon(Icons.delete_outline, size: 16),
              onPressed: widget.onDelete,
            ),
        ],
      ),
    );
  }
}
