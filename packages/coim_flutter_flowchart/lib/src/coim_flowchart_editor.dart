import 'dart:async';
import 'dart:io';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_flowchartviewer/flowchartviewer.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_flowchart_controller.dart';

enum _FcEditorSource {
  controllerOnly,
  blank,
  document,
  json,
  mermaid,
  asset,
  memory,
  file,
}

typedef FlowchartToolbarBuilder =
    Widget Function(BuildContext context, CoimFlowchartController controller);

typedef FlowchartInspectorBuilder =
    Widget Function(
      BuildContext context,
      CoimFlowchartController controller,
      List<DiagramElement> selected,
    );

class CoimFlowchartEditor extends StatefulWidget {
  const CoimFlowchartEditor({
    super.key,
    required CoimFlowchartController this.controller,
    this.theme,
    this.catalog,
    this.readOnly = false,
    this.showInspector = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcEditorSource.controllerOnly,
       initialName = 'Flowchart',
       initialDirection = FlowchartDirection.topDown,
       document = null,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimFlowchartEditor.blank({
    super.key,
    this.controller,
    this.initialName = 'Flowchart',
    this.initialDirection = FlowchartDirection.topDown,
    this.theme,
    this.catalog,
    this.readOnly = false,
    this.showInspector = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcEditorSource.blank,
       document = null,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimFlowchartEditor.document(
    FlowchartDocument this.document, {
    super.key,
    this.controller,
    this.theme,
    this.catalog,
    this.readOnly = false,
    this.showInspector = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcEditorSource.document,
       initialName = 'Flowchart',
       initialDirection = FlowchartDirection.topDown,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimFlowchartEditor.json(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.catalog,
    this.readOnly = false,
    this.showInspector = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcEditorSource.json,
       initialName = 'Flowchart',
       initialDirection = FlowchartDirection.topDown,
       document = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimFlowchartEditor.mermaid(
    String this.source, {
    super.key,
    this.controller,
    this.theme,
    this.catalog,
    this.readOnly = false,
    this.showInspector = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcEditorSource.mermaid,
       initialName = 'Flowchart',
       initialDirection = FlowchartDirection.topDown,
       document = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimFlowchartEditor.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.theme,
    this.catalog,
    this.readOnly = false,
    this.showInspector = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcEditorSource.asset,
       initialName = 'Flowchart',
       initialDirection = FlowchartDirection.topDown,
       document = null,
       source = null,
       bytes = null,
       file = null;

  const CoimFlowchartEditor.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.theme,
    this.catalog,
    this.readOnly = false,
    this.showInspector = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcEditorSource.memory,
       initialName = 'Flowchart',
       initialDirection = FlowchartDirection.topDown,
       document = null,
       source = null,
       assetPath = null,
       assetBundle = null,
       file = null;

  const CoimFlowchartEditor.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.catalog,
    this.readOnly = false,
    this.showInspector = true,
    this.showZoomControls = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _FcEditorSource.file,
       initialName = 'Flowchart',
       initialDirection = FlowchartDirection.topDown,
       document = null,
       source = null,
       assetPath = null,
       assetBundle = null,
       bytes = null;

  final _FcEditorSource _kind;
  final String initialName;
  final FlowchartDirection initialDirection;
  final CoimFlowchartController? controller;
  final FlowchartDocument? document;
  final String? source;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final FlowchartThemeData? theme;
  final FlowchartNodeCatalog? catalog;
  final bool readOnly;
  final bool showInspector;
  final bool showZoomControls;
  final bool showMinimap;
  final List<DiagramElementRenderer> customRenderers;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  )? errorBuilder;
  final FlowchartToolbarBuilder? toolbarBuilder;
  final FlowchartInspectorBuilder? inspectorBuilder;
  final CustomPainter? canvasForegroundPainter;
  final DiagramOverlayLayerBuilder? canvasOverlayBuilder;
  final void Function(FlowchartDocument document)? onChanged;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> selected)? onSelectionChanged;
  final void Function(Object error, StackTrace? stackTrace)? onError;

  @override
  State<CoimFlowchartEditor> createState() => _CoimFlowchartEditorState();
}

const List<({String group, List<({String label, FlowchartNodeKind kind})> items})>
_kShapePaletteGroups = [
  (
    group: 'Flow & Core',
    items: [
      (label: 'Start/End', kind: FlowchartNodeKind.terminator),
      (label: 'Process', kind: FlowchartNodeKind.process),
      (label: 'Decision', kind: FlowchartNodeKind.decision),
      (label: 'Subprocess', kind: FlowchartNodeKind.subprocess),
    ],
  ),
  (
    group: 'Data & I/O',
    items: [
      (label: 'I/O', kind: FlowchartNodeKind.io),
      (label: 'Document', kind: FlowchartNodeKind.document),
      (label: 'Multi-Document', kind: FlowchartNodeKind.multiDocument),
      (label: 'Database', kind: FlowchartNodeKind.database),
      (label: 'Display', kind: FlowchartNodeKind.display),
    ],
  ),
  (
    group: 'Operations & Connectors',
    items: [
      (label: 'Manual Op', kind: FlowchartNodeKind.manualOperation),
      (label: 'Manual Input', kind: FlowchartNodeKind.manualInput),
      (label: 'Delay', kind: FlowchartNodeKind.delay),
      (label: 'Preparation', kind: FlowchartNodeKind.preparation),
      (label: 'On-Page Conn', kind: FlowchartNodeKind.onPageConnector),
      (label: 'Off-Page Conn', kind: FlowchartNodeKind.offPageConnector),
    ],
  ),
];

const List<String> _kColorSwatches = <String>[
  '#FFFFFF',
  '#EEF2FF',
  '#DBEAFE',
  '#DCFCE7',
  '#FEF3C7',
  '#FEE2E2',
  '#F3E8FF',
  '#334155',
  '#2563EB',
  '#16A34A',
  '#D97706',
  '#DC2626',
  '#7C3AED',
];

String _kindLabel(FlowchartNodeKind kind) => switch (kind) {
  FlowchartNodeKind.terminator => 'Start/End (Terminator)',
  FlowchartNodeKind.process => 'Process',
  FlowchartNodeKind.subprocess => 'Subprocess',
  FlowchartNodeKind.decision => 'Decision',
  FlowchartNodeKind.io => 'I/O',
  FlowchartNodeKind.document => 'Document',
  FlowchartNodeKind.multiDocument => 'Multi-Document',
  FlowchartNodeKind.database => 'Database',
  FlowchartNodeKind.manualOperation => 'Manual Operation',
  FlowchartNodeKind.manualInput => 'Manual Input',
  FlowchartNodeKind.delay => 'Delay',
  FlowchartNodeKind.preparation => 'Preparation',
  FlowchartNodeKind.onPageConnector => 'On-Page Connector',
  FlowchartNodeKind.offPageConnector => 'Off-Page Connector',
  FlowchartNodeKind.display => 'Display',
  FlowchartNodeKind.custom => 'Custom',
};

class _CoimFlowchartEditorState extends State<CoimFlowchartEditor> {
  late CoimFlowchartController _ctrl;
  bool _owns = false;
  bool _loading = false;
  Object? _error;
  StackTrace? _stackTrace;
  int _loadToken = 0;
  bool _assetStarted = false;
  bool _mobileSheetExpanded = false;
  int _inspectorTab = 0;
  List<String> _lastSelectedIds = const <String>[];
  List<DiagramElementRenderer> _registeredCustom =
      const <DiagramElementRenderer>[];
  StreamSubscription<FlowchartDocument>? _changesSub;
  void Function()? _selectionUnsub;

  @override
  void initState() {
    super.initState();
    _initController();
    if (widget._kind != _FcEditorSource.asset) {
      _loadSource();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget._kind == _FcEditorSource.asset && !_assetStarted) {
      _assetStarted = true;
      _loadSource();
    }
  }

  void _initController() {
    _owns = widget.controller == null;
    _ctrl =
        widget.controller ??
        CoimFlowchartController(
          theme: widget.theme,
          catalog: widget.catalog,
          readOnly: widget.readOnly,
        );
    _syncCustomRenderers(widget.customRenderers);
    _changesSub?.cancel();
    _changesSub = _ctrl.changes.listen((doc) {
      if (mounted) widget.onChanged?.call(doc);
    });
    _selectionUnsub?.call();
    _selectionUnsub = _ctrl.modeler.eventBus.on('selection.changed', (_) {
      if (!mounted) return null;
      final selected = _ctrl.selectedElements;
      final ids = selected.map((e) => e.id).toList(growable: false);
      if (!listEquals(ids, _lastSelectedIds)) {
        _lastSelectedIds = ids;
        widget.onSelectionChanged?.call(selected);
      }
      return null;
    });
  }

  void _syncCustomRenderers(List<DiagramElementRenderer> next) {
    for (final r in _registeredCustom) {
      _ctrl.rendererRegistry.unregister(r);
    }
    _registeredCustom = List<DiagramElementRenderer>.of(next);
    for (final r in _registeredCustom) {
      _ctrl.rendererRegistry.register(r);
    }
  }

  void _setError(Object err, StackTrace st) {
    _error = err;
    _stackTrace = st;
    _loading = false;
    widget.onError?.call(err, st);
  }

  void _loadSource() {
    final token = ++_loadToken;
    _error = null;
    _stackTrace = null;
    switch (widget._kind) {
      case _FcEditorSource.controllerOnly:
        _loading = false;
      case _FcEditorSource.blank:
        _loading = false;
        _ctrl.createBlankFlowchart(
          name: widget.initialName,
          direction: widget.initialDirection,
        );
      case _FcEditorSource.document:
        _loading = false;
        try {
          _ctrl.importDocument(widget.document!);
        } catch (err, st) {
          _setError(err, st);
        }
      case _FcEditorSource.json:
        _loading = false;
        try {
          _ctrl.importJson(widget.source!);
        } catch (err, st) {
          _setError(err, st);
        }
      case _FcEditorSource.mermaid:
        _loading = false;
        try {
          _ctrl.importMermaid(widget.source!);
        } catch (err, st) {
          _setError(err, st);
        }
      case _FcEditorSource.memory:
        _loading = false;
        try {
          _ctrl.importBytes(widget.bytes!);
        } catch (err, st) {
          _setError(err, st);
        }
      case _FcEditorSource.asset:
        _loading = true;
        final bundle = widget.assetBundle ?? DefaultAssetBundle.of(context);
        bundle.load(widget.assetPath!).then((data) {
          if (!mounted || token != _loadToken) return;
          try {
            final bytes = data.buffer.asUint8List(
              data.offsetInBytes,
              data.lengthInBytes,
            );
            _ctrl.importBytes(bytes);
            setState(() {
              _loading = false;
              _error = null;
              _stackTrace = null;
            });
          } catch (err, st) {
            setState(() => _setError(err, st));
          }
        }, onError: (Object err, StackTrace st) {
          if (!mounted || token != _loadToken) return;
          setState(() => _setError(err, st));
        });
      case _FcEditorSource.file:
        _loading = true;
        widget.file!.readAsBytes().then((bytes) {
          if (!mounted || token != _loadToken) return;
          try {
            _ctrl.importBytes(bytes);
            setState(() {
              _loading = false;
              _error = null;
              _stackTrace = null;
            });
          } catch (err, st) {
            setState(() => _setError(err, st));
          }
        }, onError: (Object err, StackTrace st) {
          if (!mounted || token != _loadToken) return;
          setState(() => _setError(err, st));
        });
    }
  }

  @override
  void didUpdateWidget(covariant CoimFlowchartEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerChanged = widget.controller != oldWidget.controller;
    if (controllerChanged) {
      _changesSub?.cancel();
      _changesSub = null;
      _selectionUnsub?.call();
      _selectionUnsub = null;
      _syncCustomRenderers(const <DiagramElementRenderer>[]);
      if (_owns) _ctrl.dispose();
      _lastSelectedIds = const <String>[];
      _initController();
    } else {
      if (!listEquals(widget.customRenderers, oldWidget.customRenderers)) {
        _syncCustomRenderers(widget.customRenderers);
        _ctrl.scene.renderCache.clear();
        _ctrl.scene.rebuildScene();
      }
      if (widget.readOnly != oldWidget.readOnly) {
        _ctrl.readOnly = widget.readOnly;
      }
    }

    if (widget.theme != null &&
        widget.theme != oldWidget.theme &&
        widget.theme != _ctrl.theme) {
      _ctrl.updateTheme(widget.theme!);
    }

    final sourceChanged =
        widget._kind != oldWidget._kind ||
        widget.document != oldWidget.document ||
        widget.source != oldWidget.source ||
        widget.assetPath != oldWidget.assetPath ||
        widget.assetBundle != oldWidget.assetBundle ||
        !listEquals(widget.bytes, oldWidget.bytes) ||
        widget.file?.path != oldWidget.file?.path;
    if (sourceChanged ||
        (controllerChanged &&
            widget._kind != _FcEditorSource.controllerOnly)) {
      _assetStarted = widget._kind == _FcEditorSource.asset;
      _loadSource();
    }
  }

  @override
  void dispose() {
    _loadToken++;
    _changesSub?.cancel();
    _changesSub = null;
    _selectionUnsub?.call();
    _selectionUnsub = null;
    if (_owns) {
      _ctrl.dispose();
    } else {
      for (final r in _registeredCustom) {
        _ctrl.rendererRegistry.unregister(r);
      }
    }
    super.dispose();
  }

  void _deleteElements(List<DiagramElement> elements) {
    if (_ctrl.readOnly || elements.isEmpty || !_ctrl.hasDocument) return;
    _ctrl.modeler.commandStack.runTransaction(() {
      for (final el in elements) {
        _ctrl.modeling.deleteElement(el.id);
      }
    });
  }

  void _commitDirectEdit(DiagramElement el, String nextText) {
    if (_ctrl.readOnly || !_ctrl.hasDocument) return;
    final bo = el.businessObject;
    if (bo is FlowchartNode) {
      _ctrl.modeling.updateNode(el.id, label: nextText);
    } else if (bo is FlowchartSwimlane) {
      _ctrl.modeling.updateSwimlane(el.id, name: nextText);
    } else if (bo is FlowchartGroup) {
      _ctrl.modeling.updateGroup(el.id, name: nextText);
    } else if (bo is FlowchartEdge) {
      _ctrl.modeling.updateEdge(el.id, label: nextText);
    }
  }

  void _toggleConnectTool() {
    if (_ctrl.readOnly) return;
    if (_ctrl.interaction.activeTool == DiagramToolMode.connect) {
      _ctrl.interaction.cancelTool();
      return;
    }
    final sel = _ctrl.selectedElements;
    if (sel.length == 1 && sel.first.businessObject is FlowchartNode) {
      _ctrl.interaction.startConnect(sel.first);
    } else {
      _ctrl.interaction.setTool(DiagramToolMode.connect);
    }
  }

  void _toggleDirection() {
    final doc = _ctrl.document;
    if (_ctrl.readOnly || doc == null) return;
    final next = doc.direction == FlowchartDirection.topDown
        ? FlowchartDirection.leftRight
        : FlowchartDirection.topDown;
    _ctrl.modeling.setDirection(next);
    _ctrl.viewport.zoomToFit();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _ctrl,
        _ctrl.interaction,
        _ctrl.viewport,
      ]),
      builder: (context, _) {
        if (_loading) {
          return widget.loadingBuilder?.call(context) ??
              const Center(child: CircularProgressIndicator());
        }
        if (_error != null) {
          return widget.errorBuilder?.call(context, _error!, _stackTrace) ??
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Failed to load flowchart: $_error',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
        }
        if (!_ctrl.hasDocument) {
          return widget.emptyBuilder?.call(context) ??
              const Center(child: Text('No flowchart loaded'));
        }

        final theme = widget.theme ?? _ctrl.theme;
        final selected = _ctrl.selectedElements;
        final issues = _ctrl.validate();

        return LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 680;
            final toolbar =
                widget.toolbarBuilder?.call(context, _ctrl) ??
                _buildDefaultToolbar(
                  context,
                  selected: selected,
                  isNarrow: isNarrow,
                );

            final canvasArea = Stack(
              fit: StackFit.expand,
              children: <Widget>[
                DiagramCanvasWidget(
                  diagram: _ctrl.modeler.diagram,
                  viewportController: _ctrl.viewport,
                  sceneController: _ctrl.scene,
                  interactionController: _ctrl.interaction,
                  rendererRegistry: _ctrl.rendererRegistry,
                  overlayController: _ctrl.overlays,
                  theme: theme.diagramTheme,
                  readOnly: _ctrl.readOnly,
                  enableClipboardShortcuts: false,
                  labelResolver: HeadlessFlowchartViewer.resolveLabel,
                  directEditInitialText: HeadlessFlowchartViewer.resolveLabel,
                  onCommitDirectEdit: _commitDirectEdit,
                  onElementTap: widget.onElementTap,
                  onDeleteElements: _deleteElements,
                  onConnectElements: (src, tgt) {
                    _ctrl.modeling.connect(src.id, tgt.id);
                  },
                  canConnectPredicate: (src, tgt) =>
                      _ctrl.modeler.flowchartRules.canConnect(src.id, tgt.id),
                  foregroundPainter: widget.canvasForegroundPainter,
                  overlayBuilder: widget.canvasOverlayBuilder,
                ),
                if (widget.showMinimap)
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: DiagramMinimap(
                      scene: _ctrl.scene,
                      viewport: _ctrl.viewport,
                    ),
                  ),
                if (widget.showZoomControls)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: _EditorZoomControls(
                      onZoomIn: _ctrl.zoomIn,
                      onZoomOut: _ctrl.zoomOut,
                      onZoomToFit: _ctrl.zoomToFit,
                    ),
                  ),
              ],
            );

            Widget? inspectorContent;
            if (widget.showInspector) {
              inspectorContent =
                  widget.inspectorBuilder?.call(context, _ctrl, selected) ??
                  _FlowchartInspectorPanel(
                    controller: _ctrl,
                    selected: selected,
                    issues: issues,
                    activeTab: _inspectorTab,
                    onTabChanged: (idx) => setState(() => _inspectorTab = idx),
                    onDeleteElements: _deleteElements,
                  );
            }

            if (isNarrow) {
              final sheetHeight = (constraints.maxHeight * 0.42).clamp(
                140.0,
                280.0,
              );
              return Column(
                children: <Widget>[
                  toolbar,
                  Expanded(child: canvasArea),
                  if (inspectorContent != null)
                    Material(
                      elevation: 6,
                      color: Theme.of(context).colorScheme.surface,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          InkWell(
                            onTap: () => setState(
                              () => _mobileSheetExpanded = !_mobileSheetExpanded,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Text(
                                    'Inspector & Validation (${issues.length})',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  Icon(
                                    _mobileSheetExpanded
                                        ? Icons.keyboard_arrow_down
                                        : Icons.keyboard_arrow_up,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_mobileSheetExpanded)
                            SizedBox(height: sheetHeight, child: inspectorContent),
                        ],
                      ),
                    ),
                ],
              );
            }

            return Column(
              children: <Widget>[
                toolbar,
                Expanded(
                  child: Row(
                    children: <Widget>[
                      Expanded(child: canvasArea),
                      if (inspectorContent != null) ...[
                        const VerticalDivider(width: 1),
                        SizedBox(width: 280, child: inspectorContent),
                      ],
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

  Widget _buildDefaultToolbar(
    BuildContext context, {
    required List<DiagramElement> selected,
    required bool isNarrow,
  }) {
    final doc = _ctrl.document!;
    final isConnecting =
        _ctrl.interaction.activeTool == DiagramToolMode.connect;
    final dirLabel = doc.direction == FlowchartDirection.leftRight ? 'LR' : 'TD';
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      elevation: 1,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: <Widget>[
            if (!_ctrl.readOnly) ...[
              IconButton(
                tooltip: 'Undo',
                icon: const Icon(Icons.undo, size: 18),
                onPressed: _ctrl.canUndo ? _ctrl.undo : null,
              ),
              IconButton(
                tooltip: 'Redo',
                icon: const Icon(Icons.redo, size: 18),
                onPressed: _ctrl.canRedo ? _ctrl.redo : null,
              ),
              const SizedBox(width: 4),
              for (final quick in const [
                ('Start/End', FlowchartNodeKind.terminator),
                ('Process', FlowchartNodeKind.process),
                ('Decision', FlowchartNodeKind.decision),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: OutlinedButton(
                    onPressed: () => _ctrl.modeling.createNode(
                      label: quick.$1,
                      kind: quick.$2,
                    ),
                    child: Text(quick.$1, style: const TextStyle(fontSize: 12)),
                  ),
                ),
              PopupMenuButton<Object>(
                tooltip: 'All shapes',
                onSelected: (value) {
                  if (value is FlowchartNodeKind) {
                    _ctrl.modeling.createNode(
                      label: _kindLabel(value).split(' (').first,
                      kind: value,
                    );
                  } else if (value is FlowchartCustomNodeDefinition) {
                    _ctrl.modeling.createNode(
                      label: value.displayName,
                      kind: FlowchartNodeKind.custom,
                      customTypeKey: value.typeKey,
                    );
                  }
                },
                itemBuilder: (context) {
                  final items = <PopupMenuEntry<Object>>[];
                  for (final group in _kShapePaletteGroups) {
                    items.add(
                      PopupMenuItem<Object>(
                        enabled: false,
                        height: 28,
                        child: Text(
                          group.group,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                    for (final entry in group.items) {
                      items.add(
                        PopupMenuItem<Object>(
                          value: entry.kind,
                          child: Text(entry.label),
                        ),
                      );
                    }
                    items.add(const PopupMenuDivider());
                  }
                  final customDefs = _ctrl.catalog.all;
                  if (customDefs.isNotEmpty) {
                    items.add(
                      const PopupMenuItem<Object>(
                        enabled: false,
                        height: 28,
                        child: Text(
                          'Custom Nodes',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                    for (final def in customDefs) {
                      items.add(
                        PopupMenuItem<Object>(
                          value: def,
                          child: Text('${def.displayName} (${def.category})'),
                        ),
                      );
                    }
                  }
                  return items;
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.add_box_outlined, size: 17),
                      SizedBox(width: 4),
                      Text('Shapes', style: TextStyle(fontSize: 12)),
                      Icon(Icons.arrow_drop_down, size: 16),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              TextButton.icon(
                onPressed: () => _ctrl.modeling.createSwimlane(
                  name: 'Lane ${doc.swimlanes.length + 1}',
                ),
                icon: const Icon(Icons.view_stream_outlined, size: 16),
                label: const Text('Swimlane', style: TextStyle(fontSize: 12)),
              ),
              TextButton.icon(
                onPressed: () => _ctrl.modeling.createGroup(
                  name: 'Group ${doc.groups.length + 1}',
                ),
                icon: const Icon(Icons.select_all, size: 16),
                label: const Text('Group', style: TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 4),
              Tooltip(
                message: isConnecting
                    ? 'Cancel Connect tool'
                    : 'Connect nodes',
                child: FilledButton.tonalIcon(
                  style: isConnecting
                      ? FilledButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                        )
                      : null,
                  onPressed: _toggleConnectTool,
                  icon: const Icon(Icons.trending_flat, size: 16),
                  label: const Text('Connect', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 4),
              Tooltip(
                message: 'Toggle direction (TD/LR)',
                child: OutlinedButton.icon(
                  onPressed: _toggleDirection,
                  icon: Icon(
                    doc.direction == FlowchartDirection.leftRight
                        ? Icons.arrow_forward
                        : Icons.arrow_downward,
                    size: 16,
                  ),
                  label: Text(dirLabel, style: const TextStyle(fontSize: 12)),
                ),
              ),
              IconButton(
                tooltip: 'Auto layout',
                icon: const Icon(Icons.auto_fix_high, size: 18),
                onPressed: _ctrl.runAutoLayout,
              ),
              IconButton(
                tooltip: 'Delete selected',
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: selected.isEmpty
                    ? null
                    : () => _deleteElements(selected),
              ),
            ],
            IconButton(
              tooltip: 'Fit view',
              icon: const Icon(Icons.fit_screen, size: 18),
              onPressed: _ctrl.viewport.zoomToFit,
            ),
            if (isNarrow && widget.showInspector)
              IconButton(
                tooltip: 'Toggle inspector',
                icon: const Icon(Icons.tune, size: 18),
                onPressed: () => setState(
                  () => _mobileSheetExpanded = !_mobileSheetExpanded,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EditorZoomControls extends StatelessWidget {
  const _EditorZoomControls({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onZoomToFit,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onZoomToFit;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(8),
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            tooltip: 'Zoom out',
            icon: const Icon(Icons.remove, size: 18),
            onPressed: onZoomOut,
          ),
          IconButton(
            tooltip: 'Fit view',
            icon: const Icon(Icons.fit_screen, size: 18),
            onPressed: onZoomToFit,
          ),
          IconButton(
            tooltip: 'Zoom in',
            icon: const Icon(Icons.add, size: 18),
            onPressed: onZoomIn,
          ),
        ],
      ),
    );
  }
}

class _FlowchartInspectorPanel extends StatefulWidget {
  const _FlowchartInspectorPanel({
    required this.controller,
    required this.selected,
    required this.issues,
    required this.activeTab,
    required this.onTabChanged,
    required this.onDeleteElements,
  });

  final CoimFlowchartController controller;
  final List<DiagramElement> selected;
  final List<FlowchartValidationIssue> issues;
  final int activeTab;
  final ValueChanged<int> onTabChanged;
  final void Function(List<DiagramElement>) onDeleteElements;

  @override
  State<_FlowchartInspectorPanel> createState() =>
      _FlowchartInspectorPanelState();
}

class _FlowchartInspectorPanelState extends State<_FlowchartInspectorPanel> {
  final TextEditingController _labelCtrl = TextEditingController();
  final TextEditingController _fillHexCtrl = TextEditingController();
  final TextEditingController _strokeHexCtrl = TextEditingController();
  String? _syncedElementId;

  @override
  void dispose() {
    _labelCtrl.dispose();
    _fillHexCtrl.dispose();
    _strokeHexCtrl.dispose();
    super.dispose();
  }

  void _syncControllers(DiagramElement? el) {
    final nextId = el?.id;
    final bo = el?.businessObject;
    final nextLabel = switch (bo) {
      final FlowchartNode n => n.label,
      final FlowchartEdge e => e.label,
      final FlowchartSwimlane s => s.name,
      final FlowchartGroup g => g.name,
      _ => '',
    };
    final nextFill = bo is FlowchartNode ? (bo.fillHex ?? '') : '';
    final nextStroke = bo is FlowchartNode ? (bo.strokeHex ?? '') : '';
    if (nextId != _syncedElementId) {
      _syncedElementId = nextId;
      _labelCtrl.text = nextLabel;
      _fillHexCtrl.text = nextFill;
      _strokeHexCtrl.text = nextStroke;
    } else {
      if (_labelCtrl.text != nextLabel && !_labelCtrl.selection.isValid) {
        _labelCtrl.text = nextLabel;
      }
      if (_fillHexCtrl.text != nextFill && !_fillHexCtrl.selection.isValid) {
        _fillHexCtrl.text = nextFill;
      }
      if (_strokeHexCtrl.text != nextStroke &&
          !_strokeHexCtrl.selection.isValid) {
        _strokeHexCtrl.text = nextStroke;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final doc = ctrl.document;
    final primary = widget.selected.length == 1 ? widget.selected.first : null;
    _syncControllers(primary);

    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(6),
            child: SegmentedButton<int>(
              segments: <ButtonSegment<int>>[
                const ButtonSegment<int>(
                  value: 0,
                  label: Text('Inspector', style: TextStyle(fontSize: 12)),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: Text(
                    'Validation (${widget.issues.length})',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
              selected: <int>{widget.activeTab},
              onSelectionChanged: (set) => widget.onTabChanged(set.first),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: widget.activeTab == 1
                ? _buildValidationTab()
                : doc == null
                ? const Center(child: Text('No flowchart'))
                : _buildInspectorTab(doc, primary),
          ),
        ],
      ),
    );
  }

  Widget _buildValidationTab() {
    if (widget.issues.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No validation issues', style: TextStyle(fontSize: 12)),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(8),
      itemCount: widget.issues.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, idx) {
        final issue = widget.issues[idx];
        final isError = issue.severity == FlowchartIssueSeverity.error;
        return Material(
          color: isError
              ? Colors.red.withValues(alpha: 0.08)
              : Colors.amber.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          child: ListTile(
            dense: true,
            leading: Icon(
              isError ? Icons.error_outline : Icons.warning_amber_outlined,
              size: 18,
              color: isError ? Colors.red : Colors.orange.shade800,
            ),
            title: Text(issue.message, style: const TextStyle(fontSize: 12)),
            subtitle: Text(issue.ruleId, style: const TextStyle(fontSize: 10)),
            onTap: issue.elementId == null
                ? null
                : () {
                    widget.controller.selectElement(issue.elementId!);
                    widget.controller.focusElement(issue.elementId!);
                  },
          ),
        );
      },
    );
  }

  Widget _buildInspectorTab(FlowchartDocument doc, DiagramElement? primary) {
    final ctrl = widget.controller;
    if (widget.selected.length > 1) {
      return ListView(
        padding: const EdgeInsets.all(12),
        children: <Widget>[
          Text(
            '${widget.selected.length} elements selected',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          if (!ctrl.readOnly)
            OutlinedButton.icon(
              onPressed: () => widget.onDeleteElements(widget.selected),
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('Delete selected'),
            ),
        ],
      );
    }
    if (primary == null) {
      return _buildDiagramInspector(doc);
    }
    final bo = primary.businessObject;
    if (bo is FlowchartNode) return _buildNodeInspector(doc, bo);
    if (bo is FlowchartEdge) return _buildEdgeInspector(doc, bo);
    if (bo is FlowchartSwimlane) return _buildSwimlaneInspector(bo);
    if (bo is FlowchartGroup) return _buildGroupInspector(bo);
    return _buildDiagramInspector(doc);
  }

  Widget _buildDiagramInspector(FlowchartDocument doc) {
    final ctrl = widget.controller;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        Text(doc.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(
          '${doc.nodes.length} nodes · ${doc.edges.length} edges · '
          '${doc.swimlanes.length} lanes · ${doc.groups.length} groups',
          style: const TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 16),
        const Text('Direction', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        SegmentedButton<FlowchartDirection>(
          segments: const <ButtonSegment<FlowchartDirection>>[
            ButtonSegment(value: FlowchartDirection.topDown, label: Text('TD')),
            ButtonSegment(
              value: FlowchartDirection.leftRight,
              label: Text('LR'),
            ),
          ],
          selected: <FlowchartDirection>{doc.direction},
          onSelectionChanged: ctrl.readOnly
              ? null
              : (s) {
                  ctrl.modeling.setDirection(s.first);
                  ctrl.viewport.zoomToFit();
                },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<FlowchartRoutingStyle>(
          isExpanded: true,
          initialValue: doc.defaultRouting,
          decoration: const InputDecoration(
            labelText: 'Default routing',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: FlowchartRoutingStyle.values
              .map(
                (r) => DropdownMenuItem(
                  value: r,
                  child: Text(r.name, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: ctrl.readOnly
              ? null
              : (v) {
                  if (v != null) ctrl.modeling.setDefaultRoutingStyle(v);
                },
        ),
      ],
    );
  }

  Widget _buildNodeInspector(FlowchartDocument doc, FlowchartNode node) {
    final ctrl = widget.controller;
    final readOnly = ctrl.readOnly;
    final connectTargets = doc.nodes
        .where((n) => n.id != node.id && ctrl.modeler.flowchartRules.canConnect(node.id, n.id))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        Text(
          'Node: ${node.id}',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _labelCtrl,
          readOnly: readOnly,
          decoration: const InputDecoration(
            labelText: 'Label',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onChanged: (v) => ctrl.modeling.updateNode(node.id, label: v),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<FlowchartNodeKind>(
          key: ValueKey('kind_${node.id}_${node.kind.name}'),
          isExpanded: true,
          initialValue: node.kind,
          decoration: const InputDecoration(
            labelText: 'Kind',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: FlowchartNodeKind.values
              .map(
                (k) => DropdownMenuItem(
                  value: k,
                  child: Text(
                    _kindLabel(k),
                    style: const TextStyle(fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: readOnly
              ? null
              : (k) {
                  if (k != null) ctrl.modeling.updateNode(node.id, kind: k);
                },
        ),
        const SizedBox(height: 12),
        const Text('Fill color', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            ActionChip(
              label: const Text('Default', style: TextStyle(fontSize: 10)),
              visualDensity: VisualDensity.compact,
              onPressed: readOnly
                  ? null
                  : () {
                      _fillHexCtrl.text = '';
                      ctrl.modeling.updateNode(node.id, clearFillHex: true);
                    },
            ),
            for (final hex in _kColorSwatches)
              _ColorSwatchDot(
                hex: hex,
                selected: node.fillHex?.toUpperCase() == hex,
                onTap: readOnly
                    ? null
                    : () {
                        _fillHexCtrl.text = hex;
                        ctrl.modeling.updateNode(node.id, fillHex: hex);
                      },
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _fillHexCtrl,
          readOnly: readOnly,
          decoration: const InputDecoration(
            labelText: 'Fill hex (e.g. #DBEAFE)',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => ctrl.modeling.updateNode(node.id, fillHex: v),
        ),
        const SizedBox(height: 12),
        const Text('Stroke color', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            ActionChip(
              label: const Text('Default', style: TextStyle(fontSize: 10)),
              visualDensity: VisualDensity.compact,
              onPressed: readOnly
                  ? null
                  : () {
                      _strokeHexCtrl.text = '';
                      ctrl.modeling.updateNode(node.id, clearStrokeHex: true);
                    },
            ),
            for (final hex in _kColorSwatches)
              _ColorSwatchDot(
                hex: hex,
                selected: node.strokeHex?.toUpperCase() == hex,
                onTap: readOnly
                    ? null
                    : () {
                        _strokeHexCtrl.text = hex;
                        ctrl.modeling.updateNode(node.id, strokeHex: hex);
                      },
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _strokeHexCtrl,
          readOnly: readOnly,
          decoration: const InputDecoration(
            labelText: 'Stroke hex (e.g. #2563EB)',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => ctrl.modeling.updateNode(node.id, strokeHex: v),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          key: ValueKey('lane_${node.id}_${node.laneId ?? ''}'),
          isExpanded: true,
          initialValue: doc.swimlanes.any((l) => l.id == node.laneId)
              ? node.laneId
              : null,
          decoration: const InputDecoration(
            labelText: 'Swimlane',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: <DropdownMenuItem<String?>>[
            const DropdownMenuItem<String?>(value: null, child: Text('None')),
            for (final lane in doc.swimlanes)
              DropdownMenuItem<String?>(
                value: lane.id,
                child: Text(lane.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: readOnly
              ? null
              : (v) => v == null
                    ? ctrl.modeling.updateNode(node.id, clearSwimlaneId: true)
                    : ctrl.modeling.updateNode(node.id, swimlaneId: v),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          key: ValueKey('group_${node.id}_${node.groupId ?? ''}'),
          isExpanded: true,
          initialValue: doc.groups.any((g) => g.id == node.groupId)
              ? node.groupId
              : null,
          decoration: const InputDecoration(
            labelText: 'Group',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: <DropdownMenuItem<String?>>[
            const DropdownMenuItem<String?>(value: null, child: Text('None')),
            for (final g in doc.groups)
              DropdownMenuItem<String?>(
                value: g.id,
                child: Text(g.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: readOnly
              ? null
              : (v) => v == null
                    ? ctrl.modeling.updateNode(node.id, clearGroupId: true)
                    : ctrl.modeling.updateNode(node.id, groupId: v),
        ),
        if (!readOnly && connectTargets.isNotEmpty) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('connect_${node.id}_${doc.edges.length}'),
            isExpanded: true,
            initialValue: null,
            decoration: const InputDecoration(
              labelText: 'Connect to...',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: connectTargets
                .map(
                  (t) => DropdownMenuItem<String>(
                    value: t.id,
                    child: Text(
                      t.label.isEmpty ? t.id : t.label,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (targetId) {
              if (targetId != null) {
                ctrl.modeling.connect(node.id, targetId);
              }
            },
          ),
        ],
        if (!readOnly) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => ctrl.modeling.deleteElement(node.id),
            icon: const Icon(Icons.delete_outline, size: 16),
            label: const Text('Delete node'),
          ),
        ],
      ],
    );
  }

  Widget _buildEdgeInspector(FlowchartDocument doc, FlowchartEdge edge) {
    final ctrl = widget.controller;
    final readOnly = ctrl.readOnly;
    final srcLabel = doc.nodeById(edge.sourceId)?.label ?? edge.sourceId;
    final tgtLabel = doc.nodeById(edge.targetId)?.label ?? edge.targetId;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        Text(
          'Edge: $srcLabel → $tgtLabel',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _labelCtrl,
          readOnly: readOnly,
          decoration: const InputDecoration(
            labelText: 'Label',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onChanged: (v) => ctrl.modeling.updateEdge(edge.id, label: v),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<FlowchartRoutingStyle>(
          key: ValueKey('routing_${edge.id}_${edge.routing.name}'),
          isExpanded: true,
          initialValue: edge.routing,
          decoration: const InputDecoration(
            labelText: 'Routing style',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: FlowchartRoutingStyle.values
              .map(
                (r) => DropdownMenuItem(
                  value: r,
                  child: Text(r.name, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: readOnly
              ? null
              : (r) {
                  if (r != null) {
                    ctrl.modeling.updateEdge(edge.id, routingStyle: r);
                  }
                },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<FlowchartEdgeStyle>(
          key: ValueKey('linestyle_${edge.id}_${edge.lineStyle.name}'),
          isExpanded: true,
          initialValue: edge.lineStyle,
          decoration: const InputDecoration(
            labelText: 'Line style',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: FlowchartEdgeStyle.values
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(s.name, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: readOnly
              ? null
              : (s) {
                  if (s != null) {
                    ctrl.modeling.updateEdge(edge.id, lineStyle: s);
                  }
                },
        ),
        if (!readOnly) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => ctrl.modeling.deleteElement(edge.id),
            icon: const Icon(Icons.delete_outline, size: 16),
            label: const Text('Delete edge'),
          ),
        ],
      ],
    );
  }

  Widget _buildSwimlaneInspector(FlowchartSwimlane lane) {
    final ctrl = widget.controller;
    final readOnly = ctrl.readOnly;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        Text(
          'Swimlane: ${lane.id}',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _labelCtrl,
          readOnly: readOnly,
          decoration: const InputDecoration(
            labelText: 'Name',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onChanged: (v) => ctrl.modeling.updateSwimlane(lane.id, name: v),
        ),
        const SizedBox(height: 8),
        Text(
          'Size: ${lane.width.round()} × ${lane.height.round()}',
          style: const TextStyle(fontSize: 12),
        ),
        if (!readOnly) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => ctrl.modeling.deleteElement(lane.id),
            icon: const Icon(Icons.delete_outline, size: 16),
            label: const Text('Delete swimlane'),
          ),
        ],
      ],
    );
  }

  Widget _buildGroupInspector(FlowchartGroup group) {
    final ctrl = widget.controller;
    final readOnly = ctrl.readOnly;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        Text(
          'Group: ${group.id}',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _labelCtrl,
          readOnly: readOnly,
          decoration: const InputDecoration(
            labelText: 'Name',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onChanged: (v) => ctrl.modeling.updateGroup(group.id, name: v),
        ),
        const SizedBox(height: 8),
        Text(
          'Size: ${group.width.round()} × ${group.height.round()}',
          style: const TextStyle(fontSize: 12),
        ),
        if (!readOnly) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => ctrl.modeling.deleteElement(group.id),
            icon: const Icon(Icons.delete_outline, size: 16),
            label: const Text('Delete group'),
          ),
        ],
      ],
    );
  }
}

class _ColorSwatchDot extends StatelessWidget {
  const _ColorSwatchDot({
    required this.hex,
    required this.selected,
    this.onTap,
  });

  final String hex;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = FlowchartElementRenderer.parseHexColor(hex) ?? Colors.white;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Colors.black26,
            width: selected ? 2.2 : 1.0,
          ),
        ),
      ),
    );
  }
}
