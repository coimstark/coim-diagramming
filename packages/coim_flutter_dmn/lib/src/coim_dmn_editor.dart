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
enum _DmnSideTab { evaluate, validate }

typedef DmnChromeBuilder =
    Widget Function(BuildContext context, CoimDmnController controller);

/// Responsive full native Flutter DMN 1.3 editor adapting across smartphone,
/// tablet, and desktop with DRD canvas, decision table editor, FEEL expression
/// editor, validation, and interactive evaluator runner.
class CoimDmnEditor extends StatefulWidget {
  const CoimDmnEditor({
    super.key,
    required CoimDmnController this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showSidePanel = true,
    this.showMinimap = true,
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
  _DmnSideTab _sideTab = _DmnSideTab.evaluate;
  bool _isLoading = false;
  Object? _error;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        CoimDmnController(theme: widget.theme, readOnly: widget.readOnly);
    if (widget.theme != null && widget.theme != _controller.theme) {
      _controller.updateTheme(widget.theme!, notify: false);
    }
    _changeSub = _controller.changes.listen((e) => widget.onChanged?.call(e));
    _loadSource();
  }

  void _loadSource() {
    final token = ++_loadToken;
    _error = null;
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
                _controller.importBytes(Uint8List.fromList(utf8.encode(text)));
              });
            })
            .catchError((Object err) {
              if (!mounted || token != _loadToken) return;
              setState(() {
                _isLoading = false;
                _error = err;
              });
            });
    }
  }

  @override
  void dispose() {
    _loadToken++;
    _changeSub?.cancel();
    if (_ownsController) _controller.dispose();
    super.dispose();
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
                  child: ctrl.activeView == DmnActiveView.decisionLogic &&
                          ctrl.activeDecision != null
                      ? DmnDecisionLogicEditor(
                          controller: ctrl,
                          decision: ctrl.activeDecision!,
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
                                    labelResolver: HeadlessDmnViewer.resolveLabel,
                                    onElementDoubleTap: (el) {
                                      if (el.businessObject is DmnDecision) {
                                        ctrl.openDecision(el.id);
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
                                width: 300,
                                child: widget.inspectorBuilder?.call(context, ctrl) ??
                                    Material(
                                      elevation: 1,
                                      child: Column(
                                        children: <Widget>[
                                          Padding(
                                            padding: const EdgeInsets.all(6),
                                            child: SegmentedButton<_DmnSideTab>(
                                              segments: const <ButtonSegment<_DmnSideTab>>[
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
                                              selected: <_DmnSideTab>{_sideTab},
                                              onSelectionChanged: (s) =>
                                                  setState(() => _sideTab = s.first),
                                            ),
                                          ),
                                          Expanded(
                                            child: _sideTab == _DmnSideTab.evaluate
                                                ? DmnEvaluatorPanel(controller: ctrl)
                                                : _ValidationList(controller: ctrl),
                                          ),
                                        ],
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
    return Material(
      elevation: 2,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: <Widget>[
            IconButton(
              tooltip: 'Undo',
              icon: const Icon(Icons.undo, size: 18),
              onPressed: !ctrl.readOnly && ctrl.canUndo ? ctrl.undo : null,
            ),
            IconButton(
              tooltip: 'Redo',
              icon: const Icon(Icons.redo, size: 18),
              onPressed: !ctrl.readOnly && ctrl.canRedo ? ctrl.redo : null,
            ),
            if (!ctrl.readOnly) ...<Widget>[
              TextButton.icon(
                icon: const Icon(Icons.grid_on, size: 16),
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
                icon: const Icon(Icons.input, size: 16),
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
                icon: const Icon(Icons.menu_book_outlined, size: 16),
                label: const Text('BKM'),
                onPressed: () {
                  final b = ctrl.modeling.createBkm(name: 'Helper BKM');
                  ctrl.selectElement(b.id);
                },
              ),
              TextButton.icon(
                icon: const Icon(Icons.auto_awesome_mosaic_outlined, size: 16),
                label: const Text('Layout'),
                onPressed: ctrl.runAutoLayout,
              ),
            ],
            if (sel?.businessObject is DmnDecision)
              TextButton.icon(
                icon: const Icon(Icons.edit_note, size: 16),
                label: const Text('Open Table'),
                onPressed: () => ctrl.openDecision(sel!.id),
              ),
            if (!ctrl.readOnly && sel != null)
              IconButton(
                tooltip: 'Delete selected',
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () => ctrl.modeling.deleteElement(sel.id),
              ),
            if (isPhone)
              IconButton(
                tooltip: 'Evaluate',
                icon: const Icon(Icons.play_arrow, size: 18),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => SizedBox(
                    height: 460,
                    child: DmnEvaluatorPanel(controller: ctrl),
                  ),
                ),
              ),
          ],
        ),
      ),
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
