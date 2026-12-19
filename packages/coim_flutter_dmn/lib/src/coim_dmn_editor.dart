import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_dmnviewer/dmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_dmn_controller.dart';
import 'dmn_decision_table_editor.dart';
import 'dmn_evaluator_panel.dart';

enum _DmnEditorKind { controllerOnly, xml, asset, memory, file, document, blank }
enum _DmnSideTab { properties, evaluate, validate }

typedef DmnChromeBuilder =
    Widget Function(BuildContext context, CoimDmnController controller);

/// Responsive full native Flutter DMN 1.3 editor adapting across smartphone,
/// tablet, and desktop with DRD canvas, decision table editor, FEEL expression
/// editor, BKM encapsulated logic editor, validation, properties inspector, and
/// interactive evaluator runner.
class CoimDmnEditor extends StatefulWidget {
  const CoimDmnEditor({
    super.key,
    required CoimDmnController this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showSidePanel = true,
    this.showMinimap = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.onChanged,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnEditorKind.controllerOnly,
       xml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimDmnEditor.xml(
    String this.xml, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showSidePanel = true,
    this.showMinimap = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.onChanged,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnEditorKind.xml,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimDmnEditor.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showSidePanel = true,
    this.showMinimap = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.onChanged,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnEditorKind.asset,
       xml = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimDmnEditor.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showSidePanel = true,
    this.showMinimap = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.onChanged,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnEditorKind.memory,
       xml = null,
       assetPath = null,
       assetBundle = null,
       file = null,
       definitions = null;

  const CoimDmnEditor.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showSidePanel = true,
    this.showMinimap = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.onChanged,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnEditorKind.file,
       xml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       definitions = null;

  const CoimDmnEditor.document(
    DmnDefinitions this.definitions, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showSidePanel = true,
    this.showMinimap = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.onChanged,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnEditorKind.document,
       xml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimDmnEditor.blank({
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showSidePanel = true,
    this.showMinimap = true,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.onChanged,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : _kind = _DmnEditorKind.blank,
       xml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  final _DmnEditorKind _kind;
  final CoimDmnController? controller;
  final String? xml;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final DmnDefinitions? definitions;
  final DmnThemeData? theme;
  final bool readOnly;
  final bool showToolbar;
  final bool showSidePanel;
  final bool showMinimap;
  final List<DiagramElementRenderer> customRenderers;
  final CustomPainter? canvasForegroundPainter;
  final DiagramOverlayLayerBuilder? canvasOverlayBuilder;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> selected)? onSelectionChanged;
  final void Function(Object error)? onError;
  final void Function(DmnDocumentChangeEvent event)? onChanged;
  final DmnChromeBuilder? toolbarBuilder;
  final DmnChromeBuilder? inspectorBuilder;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  @override
  State<CoimDmnEditor> createState() => _CoimDmnEditorState();
}

class _CoimDmnEditorState extends State<CoimDmnEditor> {
  late CoimDmnController _controller;
  bool _ownsController = false;
  StreamSubscription<DmnDocumentChangeEvent>? _changeSub;
  void Function()? _selUnsub;
  List<String> _lastSelectedIds = const <String>[];
  _DmnSideTab _sideTab = _DmnSideTab.evaluate;
  bool _isLoading = false;
  Object? _error;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _initController();
    _loadSource();
  }

  void _initController() {
    _changeSub?.cancel();
    _selUnsub?.call();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        CoimDmnController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          readOnly: widget.readOnly,
        );
    if (widget.theme != null && widget.theme != _controller.theme) {
      _controller.updateTheme(widget.theme!, notify: false);
    }
    _controller.setReadOnly(widget.readOnly, notify: false);
    _changeSub = _controller.changes.listen((e) => widget.onChanged?.call(e));
    _lastSelectedIds = _controller.selectedElements
        .map((e) => e.id)
        .toList(growable: false);
    _selUnsub = _controller.modeler.eventBus.on('selection.changed', (_) {
      final selected = _controller.selectedElements;
      final ids = selected.map((e) => e.id).toList(growable: false);
      if (_sameIds(_lastSelectedIds, ids)) return null;
      _lastSelectedIds = ids;
      widget.onSelectionChanged?.call(selected);
      return null;
    });
  }

  @override
  void didUpdateWidget(covariant CoimDmnEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerChanged = oldWidget.controller != widget.controller;
    final sourceChanged =
        oldWidget._kind != widget._kind ||
        oldWidget.xml != widget.xml ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.assetBundle != widget.assetBundle ||
        !identical(oldWidget.bytes, widget.bytes) ||
        oldWidget.file?.path != widget.file?.path ||
        !identical(oldWidget.definitions, widget.definitions);

    if (controllerChanged) {
      final prevOwned = _ownsController ? _controller : null;
      _initController();
      prevOwned?.dispose();
      if (widget._kind != _DmnEditorKind.controllerOnly) {
        _loadSource();
      }
      return;
    }

    if (widget.theme != null && widget.theme != oldWidget.theme) {
      _controller.updateTheme(widget.theme!, notify: false);
    }
    if (oldWidget.readOnly != widget.readOnly) {
      _controller.setReadOnly(widget.readOnly, notify: false);
    }
    if (sourceChanged) {
      _loadSource();
    }
  }

  void _loadSource() {
    final token = ++_loadToken;
    _error = null;
    _isLoading = false;
    try {
      switch (widget._kind) {
        case _DmnEditorKind.controllerOnly:
        case _DmnEditorKind.blank:
          if (_controller.definitions == null) _controller.createBlankDiagram();
        case _DmnEditorKind.xml:
          _controller.importXml(widget.xml!);
        case _DmnEditorKind.memory:
          _controller.importBytes(widget.bytes!);
        case _DmnEditorKind.document:
          _controller.importDefinitions(widget.definitions!);
        case _DmnEditorKind.file:
          _isLoading = true;
          widget.file!
              .readAsBytes()
              .then((raw) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _controller.importBytes(raw);
                });
              })
              .catchError((Object err) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _error = err;
                });
                widget.onError?.call(err);
              });
        case _DmnEditorKind.asset:
          _isLoading = true;
          final bundle = widget.assetBundle ?? rootBundle;
          bundle
              .loadString(widget.assetPath!)
              .then((text) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _controller.importBytes(
                    Uint8List.fromList(utf8.encode(text)),
                  );
                });
              })
              .catchError((Object err) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _error = err;
                });
                widget.onError?.call(err);
              });
      }
    } catch (err) {
      _error = err;
      widget.onError?.call(err);
    }
  }

  bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _loadToken++;
    _selUnsub?.call();
    _changeSub?.cancel();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _deleteElements(CoimDmnController ctrl, List<DiagramElement> elements) {
    if (ctrl.readOnly || elements.isEmpty) return;
    final ids = elements.map((e) => e.id).toSet();
    ctrl.modeling.mutate('deleteElement', (d) {
      d.decisions.removeWhere((e) => ids.contains(e.id));
      d.inputData.removeWhere((e) => ids.contains(e.id));
      d.businessKnowledgeModels.removeWhere((e) => ids.contains(e.id));
      d.knowledgeSources.removeWhere((e) => ids.contains(e.id));
      d.decisionServices.removeWhere((e) => ids.contains(e.id));
      d.textAnnotations.removeWhere((e) => ids.contains(e.id));
      d.requirements.removeWhere(
        (r) =>
            ids.contains(r.id) ||
            ids.contains(r.sourceId) ||
            ids.contains(r.targetId),
      );
      for (final ds in d.decisionServices) {
        ds.outputDecisionIds.removeWhere(ids.contains);
        ds.encapsulatedDecisionIds.removeWhere(ids.contains);
        ds.inputDecisionIds.removeWhere(ids.contains);
        ds.inputDataIds.removeWhere(ids.contains);
      }
    }, elementId: ids.length == 1 ? ids.first : null);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator.adaptive());
    }
    if (_error != null) {
      return widget.errorBuilder?.call(context, _error!) ??
          Center(child: Text('Failed to load DMN: $_error'));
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
                Expanded(
                  child:
                      ctrl.activeView == DmnActiveView.decisionLogic &&
                          ctrl.hasActiveLogic
                      ? DmnDecisionLogicEditor(
                          controller: ctrl,
                          decision: ctrl.activeDecision,
                          bkm: ctrl.activeBkm,
                        )
                      : Row(
                          children: <Widget>[
                            Expanded(
                              child: Stack(
                                fit: StackFit.expand,
                                children: <Widget>[
                                  DiagramCanvasWidget(
                                    diagram: ctrl.modeler.diagram,
                                    viewportController: ctrl.viewport,
                                    sceneController: ctrl.scene,
                                    interactionController: ctrl.interaction,
                                    rendererRegistry: ctrl.rendererRegistry,
                                    overlayController: ctrl.overlays,
                                    theme: theme.diagramTheme,
                                    readOnly: ctrl.readOnly,
                                    enableClipboardShortcuts: false,
                                    labelResolver:
                                        HeadlessDmnViewer.resolveLabel,
                                    directEditInitialText:
                                        HeadlessDmnViewer.resolveLabel,
                                    onCommitDirectEdit: (el, nextValue) {
                                      if (ctrl.readOnly) return;
                                      final trimmed = nextValue.trim();
                                      if (trimmed.isEmpty) return;
                                      if (el.businessObject
                                          is DmnTextAnnotation) {
                                        ctrl.modeling.updateNode(
                                          el.id,
                                          text: trimmed,
                                        );
                                      } else {
                                        ctrl.modeling.updateNode(
                                          el.id,
                                          name: trimmed,
                                        );
                                      }
                                    },
                                    onDeleteElements: (els) =>
                                        _deleteElements(ctrl, els),
                                    onConnectElements: (source, target) {
                                      if (ctrl.readOnly) return;
                                      final req = ctrl.modeling.connect(
                                        source.id,
                                        target.id,
                                      );
                                      if (req != null) {
                                        ctrl.selectElement(req.id);
                                      }
                                    },
                                    canConnectPredicate: (source, target) =>
                                        ctrl.rules.allowedRequirementKind(
                                          source.id,
                                          target.id,
                                        ) !=
                                        null,
                                    foregroundPainter:
                                        widget.canvasForegroundPainter,
                                    overlayBuilder: widget.canvasOverlayBuilder,
                                    onElementTap: widget.onElementTap,
                                    onElementDoubleTap: (el) {
                                      if (el.businessObject is DmnDecision ||
                                          el.businessObject
                                              is DmnBusinessKnowledgeModel) {
                                        ctrl.openLogic(el.id);
                                      }
                                    },
                                  ),
                                  if (widget.showMinimap && !isPhone)
                                    Positioned(
                                      left: 12,
                                      bottom: 12,
                                      child: DiagramMinimap(
                                        scene: ctrl.scene,
                                        viewport: ctrl.viewport,
                                        width: 156,
                                        height: 104,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (widget.showSidePanel && !isPhone)
                              SizedBox(
                                width: 320,
                                child:
                                    widget.inspectorBuilder?.call(
                                      context,
                                      ctrl,
                                    ) ??
                                    Material(
                                      elevation: 1,
                                      child: _DmnTabbedInspector(
                                        controller: ctrl,
                                        activeTab: _sideTab,
                                        onTabChanged: (t) =>
                                            setState(() => _sideTab = t),
                                      ),
                                    ),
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

  Widget _buildToolbar(
    BuildContext context,
    CoimDmnController ctrl,
    bool isPhone,
  ) {
    final sel = ctrl.primarySelection;
    final isConnectMode = ctrl.interaction.activeTool == DiagramToolMode.connect;
    final compactStyle = TextButton.styleFrom(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      minimumSize: const Size(0, 34),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return Material(
      elevation: 2,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          children: <Widget>[
            IconButton(
              tooltip: 'Undo',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.undo, size: 18),
              onPressed: !ctrl.readOnly && ctrl.canUndo ? ctrl.undo : null,
            ),
            IconButton(
              tooltip: 'Redo',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.redo, size: 18),
              onPressed: !ctrl.readOnly && ctrl.canRedo ? ctrl.redo : null,
            ),
            if (isPhone)
              IconButton(
                tooltip: 'Inspector',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.tune, size: 18),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => _DmnMobileInspectorSheet(
                    controller: ctrl,
                    initialTab: _sideTab,
                  ),
                ),
              ),
            if (!ctrl.readOnly) ...<Widget>[
              TextButton.icon(
                style: compactStyle,
                icon: const Icon(Icons.grid_on, size: 15),
                label: const Text('Decision'),
                onPressed: () {
                  final n = (ctrl.definitions?.decisions.length ?? 0) + 1;
                  final d = ctrl.modeling.createDecision(
                    name: 'Decision $n',
                    x: 160 + (n - 1) * 40,
                    y: 100 + (n - 1) * 30,
                  );
                  ctrl.selectElement(d.id);
                },
              ),
              TextButton.icon(
                style: compactStyle,
                icon: const Icon(Icons.input, size: 15),
                label: const Text('Input'),
                onPressed: () {
                  final n = (ctrl.definitions?.inputData.length ?? 0) + 1;
                  final i = ctrl.modeling.createInputData(
                    name: 'Input $n',
                    x: 140 + (n - 1) * 40,
                    y: 260,
                  );
                  ctrl.selectElement(i.id);
                },
              ),
              TextButton.icon(
                style: compactStyle,
                icon: const Icon(Icons.menu_book_outlined, size: 15),
                label: const Text('BKM'),
                onPressed: () {
                  final n =
                      (ctrl.definitions?.businessKnowledgeModels.length ?? 0) +
                      1;
                  final b = ctrl.modeling.createBkm(
                    name: n == 1 ? 'Helper BKM' : 'BKM $n',
                    x: 160 + (n - 1) * 40,
                    y: 380,
                  );
                  ctrl.selectElement(b.id);
                },
              ),
              TextButton.icon(
                style: compactStyle,
                icon: const Icon(Icons.policy_outlined, size: 15),
                label: const Text('Knowledge Source'),
                onPressed: () {
                  final n =
                      (ctrl.definitions?.knowledgeSources.length ?? 0) + 1;
                  final ks = ctrl.modeling.createKnowledgeSource(
                    name: 'Knowledge Source $n',
                    x: 420 + (n - 1) * 30,
                    y: 260,
                  );
                  ctrl.selectElement(ks.id);
                },
              ),
              TextButton.icon(
                style: compactStyle,
                icon: const Icon(Icons.workspaces_outline, size: 15),
                label: const Text('Decision Service'),
                onPressed: () {
                  final n =
                      (ctrl.definitions?.decisionServices.length ?? 0) + 1;
                  final ds = ctrl.modeling.createDecisionService(
                    name: 'Decision Service $n',
                    x: 100 + (n - 1) * 30,
                    y: 60 + (n - 1) * 30,
                  );
                  ctrl.selectElement(ds.id);
                },
              ),
              TextButton.icon(
                style: compactStyle,
                icon: const Icon(Icons.sticky_note_2_outlined, size: 15),
                label: const Text('Annotation'),
                onPressed: () {
                  final n = (ctrl.definitions?.textAnnotations.length ?? 0) + 1;
                  final ann = ctrl.modeling.createAnnotation(
                    text: 'Annotation $n',
                    x: 420 + (n - 1) * 24,
                    y: 120 + (n - 1) * 24,
                  );
                  ctrl.selectElement(ann.id);
                },
              ),
              const SizedBox(width: 4),
              FilterChip(
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                avatar: const Icon(Icons.alt_route, size: 15),
                label: const Text('Connect'),
                selected: isConnectMode,
                onSelected: (next) {
                  ctrl.interaction.setTool(
                    next ? DiagramToolMode.connect : DiagramToolMode.select,
                  );
                },
              ),
              const SizedBox(width: 4),
              TextButton.icon(
                style: compactStyle,
                icon: const Icon(Icons.auto_awesome_mosaic_outlined, size: 15),
                label: const Text('Layout'),
                onPressed: ctrl.runAutoLayout,
              ),
            ],
            if (sel?.businessObject is DmnDecision)
              TextButton.icon(
                style: compactStyle,
                icon: const Icon(Icons.edit_note, size: 15),
                label: const Text('Open Table'),
                onPressed: () => ctrl.openLogic(sel!.id),
              ),
            if (sel?.businessObject is DmnBusinessKnowledgeModel)
              TextButton.icon(
                style: compactStyle,
                icon: const Icon(Icons.functions, size: 15),
                label: const Text('Open Logic'),
                onPressed: () => ctrl.openLogic(sel!.id),
              ),
            if (!ctrl.readOnly && sel != null)
              IconButton(
                tooltip: 'Delete selected',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () => ctrl.modeling.deleteElement(sel.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _DmnMobileInspectorSheet extends StatefulWidget {
  const _DmnMobileInspectorSheet({
    required this.controller,
    required this.initialTab,
  });

  final CoimDmnController controller;
  final _DmnSideTab initialTab;

  @override
  State<_DmnMobileInspectorSheet> createState() =>
      _DmnMobileInspectorSheetState();
}

class _DmnMobileInspectorSheetState extends State<_DmnMobileInspectorSheet> {
  late _DmnSideTab _tab;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 480,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) => _DmnTabbedInspector(
          controller: widget.controller,
          activeTab: _tab,
          onTabChanged: (t) => setState(() => _tab = t),
        ),
      ),
    );
  }
}

class _DmnTabbedInspector extends StatelessWidget {
  const _DmnTabbedInspector({
    required this.controller,
    required this.activeTab,
    required this.onTabChanged,
  });

  final CoimDmnController controller;
  final _DmnSideTab activeTab;
  final ValueChanged<_DmnSideTab> onTabChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(6),
          child: SegmentedButton<_DmnSideTab>(
            segments: const <ButtonSegment<_DmnSideTab>>[
              ButtonSegment(
                value: _DmnSideTab.properties,
                label: Text('Props'),
                icon: Icon(Icons.tune, size: 15),
              ),
              ButtonSegment(
                value: _DmnSideTab.evaluate,
                label: Text('Eval'),
                icon: Icon(Icons.play_arrow, size: 15),
              ),
              ButtonSegment(
                value: _DmnSideTab.validate,
                label: Text('Lint'),
                icon: Icon(Icons.rule, size: 15),
              ),
            ],
            selected: <_DmnSideTab>{activeTab},
            onSelectionChanged: (s) => onTabChanged(s.first),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: switch (activeTab) {
            _DmnSideTab.properties => _DmnPropertiesPanel(
              controller: controller,
            ),
            _DmnSideTab.evaluate => DmnEvaluatorPanel(controller: controller),
            _DmnSideTab.validate => _ValidationList(controller: controller),
          },
        ),
      ],
    );
  }
}

class _DmnPropertiesPanel extends StatelessWidget {
  const _DmnPropertiesPanel({required this.controller});
  final CoimDmnController controller;

  @override
  Widget build(BuildContext context) {
    final sel = controller.primarySelection;
    final defs = controller.definitions;
    if (sel == null || defs == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Select a DRD node or requirement to inspect and edit its properties.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final bo = sel.businessObject;
    if (bo is DmnRequirement) {
      final srcName = _nodeLabel(defs, bo.sourceId);
      final tgtName = _nodeLabel(defs, bo.targetId);
      return ListView(
        padding: const EdgeInsets.all(12),
        children: <Widget>[
          Text('Requirement', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Kind'),
            subtitle: Text(bo.kind.name),
          ),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Source'),
            subtitle: Text(srcName),
          ),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Target'),
            subtitle: Text(tgtName),
          ),
          if (!controller.readOnly)
            OutlinedButton.icon(
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('Delete Requirement'),
              onPressed: () => controller.modeling.deleteElement(bo.id),
            ),
        ],
      );
    }
    return _NodePropertiesForm(
      key: ValueKey<String>(sel.id),
      controller: controller,
      definitions: defs,
      elementId: sel.id,
      businessObject: bo,
    );
  }

  static String _nodeLabel(DmnDefinitions defs, String id) {
    return switch (defs.elementById(id)) {
      final DmnDecision d => d.name.isEmpty ? d.id : d.name,
      final DmnInputData i => i.name.isEmpty ? i.id : i.name,
      final DmnBusinessKnowledgeModel b => b.name.isEmpty ? b.id : b.name,
      final DmnKnowledgeSource k => k.name.isEmpty ? k.id : k.name,
      final DmnDecisionService s => s.name.isEmpty ? s.id : s.name,
      final DmnTextAnnotation a => a.text.isEmpty ? a.id : a.text,
      _ => id,
    };
  }
}

class _NodePropertiesForm extends StatefulWidget {
  const _NodePropertiesForm({
    super.key,
    required this.controller,
    required this.definitions,
    required this.elementId,
    required this.businessObject,
  });

  final CoimDmnController controller;
  final DmnDefinitions definitions;
  final String elementId;
  final Object? businessObject;

  @override
  State<_NodePropertiesForm> createState() => _NodePropertiesFormState();
}

class _NodePropertiesFormState extends State<_NodePropertiesForm> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _varCtrl;
  late final TextEditingController _typeCtrl;
  late final TextEditingController _descCtrl;

  bool get _hasVariable =>
      widget.businessObject is DmnDecision ||
      widget.businessObject is DmnInputData ||
      widget.businessObject is DmnBusinessKnowledgeModel;

  bool get _hasDescription => widget.businessObject is! DmnTextAnnotation;

  bool get _hasLogic =>
      widget.businessObject is DmnDecision ||
      widget.businessObject is DmnBusinessKnowledgeModel;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: _readName(widget.businessObject));
    _varCtrl = TextEditingController(text: _readVarName(widget.businessObject));
    _typeCtrl = TextEditingController(
      text: _readTypeRef(widget.businessObject),
    );
    _descCtrl = TextEditingController(
      text: _readDescription(widget.businessObject),
    );
  }

  @override
  void didUpdateWidget(covariant _NodePropertiesForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextName = _readName(widget.businessObject);
    if (_nameCtrl.text != nextName &&
        oldWidget.businessObject != widget.businessObject) {
      _nameCtrl.text = nextName;
    }
    final nextVar = _readVarName(widget.businessObject);
    if (_varCtrl.text != nextVar &&
        oldWidget.businessObject != widget.businessObject) {
      _varCtrl.text = nextVar;
    }
    final nextType = _readTypeRef(widget.businessObject);
    if (_typeCtrl.text != nextType &&
        oldWidget.businessObject != widget.businessObject) {
      _typeCtrl.text = nextType;
    }
    final nextDesc = _readDescription(widget.businessObject);
    if (_descCtrl.text != nextDesc &&
        oldWidget.businessObject != widget.businessObject) {
      _descCtrl.text = nextDesc;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _varCtrl.dispose();
    _typeCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  String _readName(Object? bo) => switch (bo) {
    final DmnDecision d => d.name,
    final DmnInputData i => i.name,
    final DmnBusinessKnowledgeModel b => b.name,
    final DmnKnowledgeSource k => k.name,
    final DmnDecisionService s => s.name,
    final DmnTextAnnotation a => a.text,
    _ => '',
  };

  String _readVarName(Object? bo) => switch (bo) {
    final DmnDecision d => d.variable.name,
    final DmnInputData i => i.variable.name,
    final DmnBusinessKnowledgeModel b => b.variable.name,
    _ => '',
  };

  String _readTypeRef(Object? bo) => switch (bo) {
    final DmnDecision d => d.variable.typeRef ?? '',
    final DmnInputData i => i.variable.typeRef ?? '',
    final DmnBusinessKnowledgeModel b => b.variable.typeRef ?? '',
    _ => '',
  };

  String _readDescription(Object? bo) => switch (bo) {
    final DmnDecision d => d.description ?? '',
    final DmnInputData i => i.description ?? '',
    final DmnBusinessKnowledgeModel b => b.description ?? '',
    final DmnKnowledgeSource k => k.description ?? '',
    final DmnDecisionService s => s.description ?? '',
    _ => '',
  };

  String _typeLabel(Object? bo) => switch (bo) {
    DmnDecision() => 'Decision',
    DmnInputData() => 'Input Data',
    DmnBusinessKnowledgeModel() => 'Business Knowledge Model',
    DmnKnowledgeSource() => 'Knowledge Source',
    DmnDecisionService() => 'Decision Service',
    DmnTextAnnotation() => 'Text Annotation',
    _ => 'DRD Node',
  };

  void _apply() {
    widget.controller.modeling.updateNodeDetails(
      widget.elementId,
      name: _nameCtrl.text,
      variableName: _hasVariable ? _varCtrl.text : null,
      typeRef: _hasVariable ? _typeCtrl.text : null,
      description: _hasDescription ? _descCtrl.text : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = widget.controller.readOnly;
    final reqs = widget.definitions.requirements
        .where(
          (r) =>
              r.sourceId == widget.elementId || r.targetId == widget.elementId,
        )
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        Text(
          _typeLabel(widget.businessObject),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text(
          widget.elementId,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nameCtrl,
          readOnly: readOnly,
          maxLines: widget.businessObject is DmnTextAnnotation ? 3 : 1,
          decoration: InputDecoration(
            labelText: widget.businessObject is DmnTextAnnotation
                ? 'Annotation Text'
                : 'Name',
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
        if (_hasVariable) ...<Widget>[
          const SizedBox(height: 10),
          TextField(
            controller: _varCtrl,
            readOnly: readOnly,
            decoration: const InputDecoration(
              labelText: 'Variable Name',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _typeCtrl,
            readOnly: readOnly,
            decoration: const InputDecoration(
              labelText: 'Type Ref',
              hintText: 'string, number, boolean, date',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ],
        if (_hasDescription) ...<Widget>[
          const SizedBox(height: 10),
          TextField(
            controller: _descCtrl,
            readOnly: readOnly,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Description',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: <Widget>[
            if (!readOnly)
              FilledButton.icon(
                icon: const Icon(Icons.check, size: 16),
                label: const Text('Apply'),
                onPressed: _apply,
              ),
            if (_hasLogic)
              OutlinedButton.icon(
                icon: const Icon(Icons.edit_note, size: 16),
                label: const Text('Edit Logic'),
                onPressed: () => widget.controller.openLogic(widget.elementId),
              ),
          ],
        ),
        const Divider(height: 24),
        Text(
          'Requirements (${reqs.length})',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        if (reqs.isEmpty)
          const Text('No connected requirements.')
        else
          for (final r in reqs)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                r.targetId == widget.elementId
                    ? Icons.arrow_downward
                    : Icons.arrow_upward,
                size: 16,
              ),
              title: Text(
                r.targetId == widget.elementId
                    ? 'From ${_DmnPropertiesPanel._nodeLabel(widget.definitions, r.sourceId)}'
                    : 'To ${_DmnPropertiesPanel._nodeLabel(widget.definitions, r.targetId)}',
              ),
              subtitle: Text(r.kind.name),
              trailing: readOnly
                  ? null
                  : IconButton(
                      tooltip: 'Delete requirement',
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () =>
                          widget.controller.modeling.deleteElement(r.id),
                    ),
            ),
      ],
    );
  }
}

class _ValidationList extends StatelessWidget {
  const _ValidationList({required this.controller});
  final CoimDmnController controller;

  @override
  Widget build(BuildContext context) {
    final issues = controller.validate();
    if (issues.isEmpty) {
      return const Center(child: Text('No DMN validation issues.'));
    }
    return ListView.builder(
      itemCount: issues.length,
      itemBuilder: (_, i) {
        final issue = issues[i];
        return ListTile(
          dense: true,
          leading: Icon(
            issue.severity == DmnValidationSeverity.error
                ? Icons.error_outline
                : Icons.warning_amber,
            color: issue.severity == DmnValidationSeverity.error
                ? const Color(0xFFDC2626)
                : const Color(0xFFD97706),
          ),
          title: Text(issue.message),
          subtitle: Text(issue.ruleId),
          onTap: issue.elementId == null
              ? null
              : () => controller.focusElement(issue.elementId!),
        );
      },
    );
  }
}
