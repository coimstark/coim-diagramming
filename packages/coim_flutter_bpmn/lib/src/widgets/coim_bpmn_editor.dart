import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controller/coim_bpmn_controller.dart';
import 'bpmn_context_pad.dart';
import 'bpmn_lint_panel.dart';
import 'bpmn_palette.dart';
import 'bpmn_properties_panel.dart';
import 'bpmn_replace_menu.dart';
import 'bpmn_simulation_controls.dart';

enum _SideTab { properties, lint }

enum _EditorSourceKind {
  controllerOnly,
  xml,
  asset,
  memory,
  file,
  document,
  blank,
}

typedef BpmnChromeBuilder =
    Widget Function(BuildContext context, CoimBpmnController controller);

/// Public responsive native Flutter BPMN 2.0.2 editor widget adapting cleanly
/// across smartphone (< 680px), tablet (680-1079px), and desktop (>= 1080px).
class CoimBpmnEditor extends StatefulWidget {
  const CoimBpmnEditor({
    super.key,
    required CoimBpmnController this.controller,
    this.initialXml,
    this.theme,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.readOnly = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.showSearch = true,
    this.showPalette = true,
    this.showPropertiesPanel = true,
    this.showMinimap = true,
    this.showToolbar = true,
    this.enableLinting = true,
    this.enableTokenSimulation = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.paletteBuilder,
    this.inspectorBuilder,
  }) : _kind = _EditorSourceKind.controllerOnly,
       xml = initialXml,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null,
       diagramId = null;

  const CoimBpmnEditor.xml(
    String this.xml, {
    super.key,
    this.controller,
    this.diagramId,
    this.theme,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.readOnly = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.showSearch = true,
    this.showPalette = true,
    this.showPropertiesPanel = true,
    this.showMinimap = true,
    this.showToolbar = true,
    this.enableLinting = true,
    this.enableTokenSimulation = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.paletteBuilder,
    this.inspectorBuilder,
  }) : _kind = _EditorSourceKind.xml,
       initialXml = xml,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimBpmnEditor.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.diagramId,
    this.controller,
    this.theme,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.readOnly = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.showSearch = true,
    this.showPalette = true,
    this.showPropertiesPanel = true,
    this.showMinimap = true,
    this.showToolbar = true,
    this.enableLinting = true,
    this.enableTokenSimulation = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.paletteBuilder,
    this.inspectorBuilder,
  }) : _kind = _EditorSourceKind.asset,
       xml = null,
       initialXml = null,
       bytes = null,
       file = null,
       definitions = null;

  const CoimBpmnEditor.memory(
    Uint8List this.bytes, {
    super.key,
    this.diagramId,
    this.controller,
    this.theme,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.readOnly = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.showSearch = true,
    this.showPalette = true,
    this.showPropertiesPanel = true,
    this.showMinimap = true,
    this.showToolbar = true,
    this.enableLinting = true,
    this.enableTokenSimulation = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.paletteBuilder,
    this.inspectorBuilder,
  }) : _kind = _EditorSourceKind.memory,
       xml = null,
       initialXml = null,
       assetPath = null,
       assetBundle = null,
       file = null,
       definitions = null;

  const CoimBpmnEditor.file(
    File this.file, {
    super.key,
    this.diagramId,
    this.controller,
    this.theme,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.readOnly = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.showSearch = true,
    this.showPalette = true,
    this.showPropertiesPanel = true,
    this.showMinimap = true,
    this.showToolbar = true,
    this.enableLinting = true,
    this.enableTokenSimulation = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.paletteBuilder,
    this.inspectorBuilder,
  }) : _kind = _EditorSourceKind.file,
       xml = null,
       initialXml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       definitions = null;

  const CoimBpmnEditor.document(
    BpmnDefinitions this.definitions, {
    super.key,
    this.diagramId,
    this.controller,
    this.theme,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.readOnly = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.showSearch = true,
    this.showPalette = true,
    this.showPropertiesPanel = true,
    this.showMinimap = true,
    this.showToolbar = true,
    this.enableLinting = true,
    this.enableTokenSimulation = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.paletteBuilder,
    this.inspectorBuilder,
  }) : _kind = _EditorSourceKind.document,
       xml = null,
       initialXml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimBpmnEditor.blank({
    super.key,
    this.controller,
    this.theme,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
    this.readOnly = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.showSearch = true,
    this.showPalette = true,
    this.showPropertiesPanel = true,
    this.showMinimap = true,
    this.showToolbar = true,
    this.enableLinting = true,
    this.enableTokenSimulation = true,
    this.headerTrailing,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.paletteBuilder,
    this.inspectorBuilder,
  }) : _kind = _EditorSourceKind.blank,
       xml = null,
       initialXml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null,
       definitions = null,
       diagramId = null;

  final _EditorSourceKind _kind;
  final CoimBpmnController? controller;
  final String? initialXml;
  final String? xml;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final BpmnDefinitions? definitions;
  final String? diagramId;
  final BpmnThemeData? theme;
  final void Function(BpmnDocumentChangeEvent event)? onChanged;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> selected)? onSelectionChanged;
  final void Function(Object error)? onError;
  final bool readOnly;
  final List<DiagramElementRenderer> customRenderers;
  final bool showSearch;
  final bool showPalette;
  final bool showPropertiesPanel;
  final bool showMinimap;
  final bool showToolbar;
  final bool enableLinting;
  final bool enableTokenSimulation;
  final Widget? headerTrailing;
  final CustomPainter? canvasForegroundPainter;
  final DiagramOverlayLayerBuilder? canvasOverlayBuilder;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;
  final BpmnChromeBuilder? toolbarBuilder;
  final BpmnChromeBuilder? paletteBuilder;
  final BpmnChromeBuilder? inspectorBuilder;

  @override
  State<CoimBpmnEditor> createState() => _CoimBpmnEditorState();
}

class _CoimBpmnEditorState extends State<CoimBpmnEditor> {
  late CoimBpmnController _controller;
  bool _ownsController = false;
  StreamSubscription<BpmnDocumentChangeEvent>? _changeSub;
  void Function()? _selUnsub;
  bool _showSearch = false;
  bool _showRightDrawer = true;
  bool _expandTabletPalette = false;
  bool _isLoading = false;
  Object? _loadError;
  int _loadToken = 0;
  double _paletteWidth = 220.0;
  double _inspectorWidth = 310.0;
  _SideTab _sideTab = _SideTab.properties;

  @override
  void initState() {
    super.initState();
    _initController();
    _bindChangeStream();
    _loadInitialSource();
  }

  void _initController() {
    _selUnsub?.call();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        CoimBpmnController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          readOnly: widget.readOnly,
        );
    if (!_ownsController) {
      if (widget.theme != null && widget.theme != _controller.theme) {
        _controller.updateTheme(widget.theme!, notify: false);
      }
      _controller.readOnly = widget.readOnly;
      for (final r in widget.customRenderers) {
        if (!_controller.rendererRegistry.renderers.contains(r)) {
          _controller.rendererRegistry.register(r);
        }
      }
    }
    _selUnsub = _controller.modeler.eventBus.on('selection.changed', (_) {
      widget.onSelectionChanged?.call(_controller.selectedElements);
      return null;
    });
  }

  void _loadInitialSource() {
    final token = ++_loadToken;
    _loadError = null;
    try {
      switch (widget._kind) {
        case _EditorSourceKind.controllerOnly:
          if (widget.xml != null && _controller.definitions == null) {
            _controller.importXmlSync(widget.xml!, diagramId: widget.diagramId);
          } else if (_controller.definitions == null) {
            _controller.createDiagram();
          }
        case _EditorSourceKind.xml:
          _controller.importXmlSync(widget.xml!, diagramId: widget.diagramId);
        case _EditorSourceKind.blank:
          if (_controller.definitions == null) {
            _controller.createDiagram();
          }
        case _EditorSourceKind.memory:
          _controller.importXmlSync(
            utf8.decode(widget.bytes!),
            diagramId: widget.diagramId,
          );
        case _EditorSourceKind.document:
          final defs = widget.definitions!;
          BpmndiBpmnDiagram? target;
          if (widget.diagramId != null) {
            target = defs.diagrams.cast<BpmndiBpmnDiagram?>().firstWhere(
              (d) => d?.id == widget.diagramId,
              orElse: () => null,
            );
          }
          _controller.importDefinitions(defs, diagram: target);
        case _EditorSourceKind.file:
          _isLoading = true;
          widget.file!
              .readAsBytes()
              .then((content) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  try {
                    _controller.importXmlSync(
                      utf8.decode(content),
                      diagramId: widget.diagramId,
                    );
                  } catch (err) {
                    _loadError = err;
                    widget.onError?.call(err);
                  }
                });
              })
              .catchError((Object err) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _loadError = err;
                });
                widget.onError?.call(err);
              });
        case _EditorSourceKind.asset:
          _isLoading = true;
          final bundle = widget.assetBundle ?? rootBundle;
          bundle
              .loadString(widget.assetPath!)
              .then((content) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  try {
                    _controller.importXmlSync(
                      content,
                      diagramId: widget.diagramId,
                    );
                  } catch (err) {
                    _loadError = err;
                    widget.onError?.call(err);
                  }
                });
              })
              .catchError((Object err) {
                if (!mounted || token != _loadToken) return;
                setState(() {
                  _isLoading = false;
                  _loadError = err;
                });
                widget.onError?.call(err);
              });
      }
    } catch (err) {
      _loadError = err;
      widget.onError?.call(err);
    }
  }

  void _bindChangeStream() {
    _changeSub?.cancel();
    _changeSub = _controller.changes.listen((evt) {
      widget.onChanged?.call(evt);
    });
  }

  @override
  void didUpdateWidget(covariant CoimBpmnEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _changeSub?.cancel();
      if (_ownsController) _controller.dispose();
      _initController();
      _bindChangeStream();
      _loadInitialSource();
      return;
    } else if (oldWidget.onChanged != widget.onChanged) {
      _bindChangeStream();
    }
    if (widget.theme != null && widget.theme != _controller.theme) {
      _controller.updateTheme(widget.theme!, notify: false);
    }
    if (oldWidget.readOnly != widget.readOnly) {
      _controller.readOnly = widget.readOnly;
    }
    final sourceChanged =
        oldWidget._kind != widget._kind ||
        oldWidget.xml != widget.xml ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.bytes != widget.bytes ||
        oldWidget.file?.path != widget.file?.path ||
        !identical(oldWidget.definitions, widget.definitions) ||
        oldWidget.diagramId != widget.diagramId;
    if (sourceChanged) {
      _loadInitialSource();
    }
  }

  @override
  void dispose() {
    _loadToken++;
    _changeSub?.cancel();
    _selUnsub?.call();
    _selUnsub = null;
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator.adaptive());
    }
    if (_loadError != null) {
      return widget.errorBuilder?.call(context, _loadError!) ??
          Center(child: Text('Failed to load BPMN: $_loadError'));
    }
    final ctrl = _controller;
    final theme = widget.theme ?? ctrl.theme;
    final l10n = BpmnLocalizations.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isPhone = width < 680;
        final isDesktop = width >= 1080;
        final isTablet = !isPhone && !isDesktop;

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
            final sidePanel = widget.inspectorBuilder != null
                ? widget.inspectorBuilder!(context, ctrl)
                : (_sideTab == _SideTab.lint && widget.enableLinting
                      ? BpmnLintPanel(controller: ctrl)
                      : BpmnPropertiesPanel(controller: ctrl));

            final palettePanelWidth = isDesktop
                ? _paletteWidth
                : (_expandTabletPalette
                      ? math.min(240.0, _paletteWidth)
                      : 56.0);
            final inspectorPanelWidth = isDesktop
                ? _inspectorWidth
                : math.min(296.0, _inspectorWidth);

            return Column(
              children: <Widget>[
                if (widget.showToolbar)
                  widget.toolbarBuilder?.call(context, ctrl) ??
                      _buildToolbar(context, ctrl, l10n, isPhone, isDesktop),
                Expanded(
                  child: Row(
                    children: <Widget>[
                      if (widget.showPalette && !isPhone) ...<Widget>[
                        SizedBox(
                          width: palettePanelWidth,
                          child:
                              widget.paletteBuilder?.call(context, ctrl) ??
                              BpmnPalette(
                                controller: ctrl,
                                compact: isTablet && !_expandTabletPalette,
                              ),
                        ),
                        if (isDesktop)
                          _VerticalSplitter(
                            onDelta: (dx) => setState(
                              () => _paletteWidth = (_paletteWidth + dx).clamp(
                                180.0,
                                340.0,
                              ),
                            ),
                          ),
                      ],
                      Expanded(
                        key: ValueKey<CoimBpmnController>(ctrl),
                        child: Stack(
                          fit: StackFit.expand,
                          clipBehavior: Clip.hardEdge,
                          children: <Widget>[
                            Builder(
                              builder: (canvasCtx) => DiagramCanvasWidget(
                                diagram: ctrl.modeler.diagram,
                                viewportController: ctrl.viewport,
                                sceneController: ctrl.scene,
                                interactionController: ctrl.interaction,
                                rendererRegistry: ctrl.rendererRegistry,
                                overlayController: ctrl.overlays,
                                theme: theme.diagramTheme,
                                readOnly: ctrl.readOnly,
                                labelResolver: getLabel,
                                directEditInitialText: (el) => getLabel(el),
                                onCommitDirectEdit: (el, next) =>
                                    ctrl.updateLabel(el, next),
                                onElementTap: (el) {
                                  if (ctrl.isSimulating &&
                                      ctrl.handleSimulationTap(el)) {
                                    return;
                                  }
                                  widget.onElementTap?.call(el);
                                },
                                onElementDoubleTap: (el) {
                                  if (el is DiagramShape &&
                                      ctrl.canDrillInto(el)) {
                                    ctrl.drillInto(el);
                                  }
                                },
                                onElementContextMenu: (el, screenPos) {
                                  if (isPhone) {
                                    _openPropertiesSheet(context, ctrl);
                                  } else if (!ctrl.readOnly) {
                                    _showDesktopContextMenu(
                                      canvasCtx,
                                      l10n,
                                      ctrl,
                                      el,
                                      screenPos,
                                    );
                                  }
                                },
                                onRequestSearch: () =>
                                    setState(() => _showSearch = !_showSearch),
                                canResizePredicate:
                                    ctrl.interaction.canResizePredicate,
                                canMovePredicate:
                                    ctrl.interaction.canMovePredicate,
                                foregroundPainter:
                                    widget.canvasForegroundPainter,
                                overlayBuilder: widget.canvasOverlayBuilder,
                              ),
                            ),
                            if (!isPhone)
                              AnimatedBuilder(
                                animation: ctrl.viewport,
                                builder: (_, _) =>
                                    _buildFloatingContextPad(ctrl),
                              ),
                            if (ctrl.breadcrumbs.length > 1)
                              Positioned(
                                left: 12,
                                top: 12,
                                child: _ModelerBreadcrumbs(controller: ctrl),
                              ),
                            if (widget.showSearch && _showSearch)
                              Positioned(
                                top: 12,
                                right: 12,
                                child: CoimBpmnSearchOverlay(
                                  target: ctrl,
                                  onClose: () =>
                                      setState(() => _showSearch = false),
                                ),
                              ),
                            if (ctrl.isSimulating &&
                                widget.enableTokenSimulation)
                              Positioned(
                                top: 12,
                                left: 12,
                                right: 12,
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child: BpmnSimulationControls(
                                    controller: ctrl,
                                  ),
                                ),
                              )
                            else if (ctrl.interaction.activeTool !=
                                DiagramToolMode.select)
                              Positioned(
                                top: 12,
                                left: 12,
                                right: 12,
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child: _ActiveToolBanner(
                                    l10n: l10n,
                                    tool: ctrl.interaction.activeTool,
                                    onCancel: ctrl.interaction.cancelTool,
                                  ),
                                ),
                              ),
                            if (widget.showMinimap && !isPhone)
                              Positioned(
                                right: 12,
                                bottom: 12,
                                child: DiagramMinimap(
                                  scene: ctrl.scene,
                                  viewport: ctrl.viewport,
                                ),
                              ),
                            if (isPhone && ctrl.selectedElements.isNotEmpty)
                              Positioned(
                                left: 10,
                                right: 10,
                                bottom: 10,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: BpmnContextPad(
                                    controller: ctrl,
                                    mobileBar: true,
                                    onOpenProperties: () =>
                                        _openPropertiesSheet(context, ctrl),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (widget.showPropertiesPanel &&
                          !isPhone &&
                          (isDesktop || _showRightDrawer)) ...<Widget>[
                        if (isDesktop)
                          _VerticalSplitter(
                            onDelta: (dx) => setState(
                              () => _inspectorWidth = (_inspectorWidth - dx)
                                  .clamp(240.0, 440.0),
                            ),
                          ),
                        SizedBox(
                          width: inspectorPanelWidth,
                          child: Column(
                            children: <Widget>[
                              if (widget.enableLinting)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    6,
                                    8,
                                    4,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: SegmentedButton<_SideTab>(
                                      style: SegmentedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      segments: <ButtonSegment<_SideTab>>[
                                        ButtonSegment<_SideTab>(
                                          value: _SideTab.properties,
                                          label: Text(l10n.properties),
                                          icon: const Icon(
                                            Icons.tune,
                                            size: 16,
                                          ),
                                        ),
                                        ButtonSegment<_SideTab>(
                                          value: _SideTab.lint,
                                          label: Text(l10n.validate),
                                          icon: const Icon(
                                            Icons.rule,
                                            size: 16,
                                          ),
                                        ),
                                      ],
                                      selected: <_SideTab>{_sideTab},
                                      onSelectionChanged: (s) =>
                                          setState(() => _sideTab = s.first),
                                    ),
                                  ),
                                ),
                              Expanded(child: sidePanel),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isPhone) _buildPhoneBottomBar(context, ctrl, l10n),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildFloatingContextPad(CoimBpmnController ctrl) {
    final selected = ctrl.selectedElements;
    if (selected.isEmpty || ctrl.readOnly) return const SizedBox.shrink();
    final b = selected.first.bounds;
    final topRight = ctrl.viewport.diagramToScreen(
      DiagramPoint(b.right, b.top),
    );
    final vp = ctrl.viewport.viewportSize;
    final left = (topRight.dx + 10)
        .clamp(8.0, math.max(8.0, vp.width - 360))
        .toDouble();
    final top = (topRight.dy - 4)
        .clamp(8.0, math.max(8.0, vp.height - 80))
        .toDouble();

    return Positioned(
      left: left,
      top: top,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: math.max(120.0, vp.width - left - 8.0),
        ),
        child: BpmnContextPad(controller: ctrl),
      ),
    );
  }

  Future<void> _showDesktopContextMenu(
    BuildContext canvasContext,
    BpmnLocalizations l10n,
    CoimBpmnController ctrl,
    DiagramElement el,
    Offset localScreenPos,
  ) async {
    final box = canvasContext.findRenderObject() as RenderBox?;
    final global = box != null
        ? box.localToGlobal(localScreenPos)
        : localScreenPos;
    final overlayBox =
        Overlay.of(canvasContext).context.findRenderObject() as RenderBox?;
    final overlaySize = overlayBox?.size ?? const Size(1280, 800);

    final action = await showMenu<String>(
      context: canvasContext,
      position: RelativeRect.fromLTRB(
        global.dx,
        global.dy,
        overlaySize.width - global.dx,
        overlaySize.height - global.dy,
      ),
      items: <PopupMenuEntry<String>>[
        PopupMenuItem<String>(value: 'edit_label', child: Text(l10n.editLabel)),
        if (resolveReplaceOptionsForElement(el).isNotEmpty)
          PopupMenuItem<String>(value: 'replace', child: Text(l10n.changeType)),
        PopupMenuItem<String>(value: 'connect', child: Text(l10n.connectTool)),
        PopupMenuItem<String>(value: 'duplicate', child: Text(l10n.duplicate)),
        PopupMenuItem<String>(
          value: 'properties',
          child: Text(l10n.properties),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'delete',
          child: Text(
            l10n.delete,
            style: TextStyle(color: Theme.of(canvasContext).colorScheme.error),
          ),
        ),
      ],
    );

    if (!canvasContext.mounted || action == null) return;
    switch (action) {
      case 'edit_label':
        ctrl.interaction.onRequestDirectEdit?.call(el);
      case 'replace':
        await showModalBottomSheet<void>(
          context: canvasContext,
          isScrollControlled: true,
          builder: (sheetCtx) => SafeArea(
            child: SizedBox(
              height: 360,
              child: BpmnReplaceMenu(
                controller: ctrl,
                target: el,
                onReplaced: () => Navigator.of(sheetCtx).pop(),
              ),
            ),
          ),
        );
      case 'connect':
        ctrl.interaction.startConnect(el);
      case 'duplicate':
        ctrl.duplicateSelected();
      case 'properties':
        setState(() {
          _sideTab = _SideTab.properties;
          _showRightDrawer = true;
        });
      case 'delete':
        ctrl.modeling.removeElements(<DiagramElement>[el]);
    }
  }

  Widget _buildToolbar(
    BuildContext context,
    CoimBpmnController ctrl,
    BpmnLocalizations l10n,
    bool isPhone,
    bool isDesktop,
  ) {
    return Material(
      elevation: 1,
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      child: SizedBox(
        height: 44,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: <Widget>[
              if (!isPhone && widget.showPalette && !isDesktop)
                IconButton(
                  tooltip: l10n.togglePaletteLabels,
                  icon: const Icon(Icons.menu_open, size: 18),
                  onPressed: () => setState(
                    () => _expandTabletPalette = !_expandTabletPalette,
                  ),
                ),
              IconButton(
                tooltip: l10n.undo,
                icon: const Icon(Icons.undo, size: 18),
                onPressed: ctrl.canUndo ? ctrl.undo : null,
              ),
              IconButton(
                tooltip: l10n.redo,
                icon: const Icon(Icons.redo, size: 18),
                onPressed: ctrl.canRedo ? ctrl.redo : null,
              ),
              const VerticalDivider(width: 12),
              if (!isPhone) ...<Widget>[
                IconButton(
                  tooltip: l10n.alignLeft,
                  icon: const Icon(Icons.align_horizontal_left, size: 18),
                  onPressed: ctrl.selectedElements.length >= 2
                      ? () => ctrl.alignSelected(AlignDirection.left)
                      : null,
                ),
                IconButton(
                  tooltip: l10n.alignCenterVertical,
                  icon: const Icon(Icons.align_vertical_center, size: 18),
                  onPressed: ctrl.selectedElements.length >= 2
                      ? () => ctrl.alignSelected(AlignDirection.middle)
                      : null,
                ),
                IconButton(
                  tooltip: l10n.distributeHorizontally,
                  icon: const Icon(Icons.horizontal_distribute, size: 18),
                  onPressed: ctrl.selectedElements.length >= 3
                      ? () => ctrl.distributeSelected(DistributeAxis.horizontal)
                      : null,
                ),
                const VerticalDivider(width: 12),
              ],
              IconButton(
                tooltip: l10n.autoLayout,
                icon: const Icon(Icons.account_tree_outlined, size: 18),
                onPressed: ctrl.readOnly ? null : () => ctrl.runAutoLayout(),
              ),
              if (widget.enableLinting)
                IconButton(
                  tooltip: l10n.validateBpmn,
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  onPressed: () {
                    ctrl.lint();
                    if (isPhone) {
                      _openLintSheet(context, ctrl);
                    } else {
                      setState(() {
                        _sideTab = _SideTab.lint;
                        _showRightDrawer = true;
                      });
                    }
                  },
                ),
              if (widget.enableTokenSimulation)
                IconButton(
                  tooltip: l10n.tokenSimulation,
                  icon: Icon(
                    ctrl.isSimulating ? Icons.stop_circle : Icons.play_arrow,
                    size: 18,
                  ),
                  onPressed: ctrl.toggleSimulation,
                ),
              IconButton(
                tooltip: l10n.search,
                icon: const Icon(Icons.search, size: 18),
                onPressed: () => setState(() => _showSearch = !_showSearch),
              ),
              const VerticalDivider(width: 12),
              IconButton(
                tooltip: l10n.zoomIn,
                icon: const Icon(Icons.zoom_in, size: 18),
                onPressed: () => ctrl.viewport.zoomByFactor(1.2),
              ),
              Text('${(ctrl.viewport.zoom * 100).round()}%'),
              IconButton(
                tooltip: l10n.zoomOut,
                icon: const Icon(Icons.zoom_out, size: 18),
                onPressed: () => ctrl.viewport.zoomByFactor(1 / 1.2),
              ),
              IconButton(
                tooltip: l10n.zoomToFit,
                icon: const Icon(Icons.fit_screen, size: 18),
                onPressed: ctrl.viewport.zoomToFit,
              ),
              if (widget.headerTrailing != null) ...<Widget>[
                const VerticalDivider(width: 12),
                widget.headerTrailing!,
              ],
              if (!isPhone && widget.showPropertiesPanel)
                IconButton(
                  tooltip: l10n.toggleInspector,
                  icon: const Icon(Icons.view_sidebar_outlined, size: 18),
                  onPressed: () =>
                      setState(() => _showRightDrawer = !_showRightDrawer),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneBottomBar(
    BuildContext context,
    CoimBpmnController ctrl,
    BpmnLocalizations l10n,
  ) {
    final active = ctrl.interaction.activeTool;
    final isHand = active == DiagramToolMode.hand;
    final isLasso = active == DiagramToolMode.lasso;
    return Material(
      elevation: 4,
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: <Widget>[
              if (widget.showPalette && !ctrl.readOnly)
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: FilledButton.tonalIcon(
                      icon: const Icon(Icons.add_box_outlined, size: 18),
                      label: Text(l10n.elements),
                      onPressed: () => _openPaletteSheet(context, ctrl),
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: isHand ? l10n.selectTool : l10n.handTool,
                icon: Icon(isHand ? Icons.near_me : Icons.pan_tool_outlined),
                onPressed: () => ctrl.interaction.setTool(
                  isHand ? DiagramToolMode.select : DiagramToolMode.hand,
                ),
              ),
              if (!ctrl.readOnly)
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  tooltip: l10n.lassoTool,
                  icon: Icon(
                    Icons.select_all,
                    color: isLasso
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
                  onPressed: () => ctrl.interaction.setTool(
                    isLasso ? DiagramToolMode.select : DiagramToolMode.lasso,
                  ),
                ),
              const Spacer(),
              if (widget.showPropertiesPanel)
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.tune, size: 18),
                      label: Text(l10n.properties),
                      onPressed: () => _openPropertiesSheet(context, ctrl),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPaletteSheet(BuildContext context, CoimBpmnController ctrl) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => SafeArea(
        child: SizedBox(
          height: 440,
          child: BpmnPalette(
            controller: ctrl,
            onEntryTriggered: () => Navigator.of(sheetCtx).pop(),
          ),
        ),
      ),
    );
  }

  void _openPropertiesSheet(BuildContext context, CoimBpmnController ctrl) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SizedBox(
          height: 460,
          child: BpmnPropertiesPanel(controller: ctrl),
        ),
      ),
    );
  }

  void _openLintSheet(BuildContext context, CoimBpmnController ctrl) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SizedBox(height: 420, child: BpmnLintPanel(controller: ctrl)),
      ),
    );
  }
}

class _VerticalSplitter extends StatelessWidget {
  const _VerticalSplitter({required this.onDelta});

  final void Function(double dx) onDelta;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (d) => onDelta(d.delta.dx),
        child: SizedBox(
          width: 5,
          child: Center(
            child: VerticalDivider(
              width: 1,
              thickness: 1,
              color: Theme.of(context).dividerColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveToolBanner extends StatelessWidget {
  const _ActiveToolBanner({
    required this.l10n,
    required this.tool,
    required this.onCancel,
  });

  final BpmnLocalizations l10n;
  final DiagramToolMode tool;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final hint = switch (tool) {
      DiagramToolMode.create => l10n.activeCreateHint,
      DiagramToolMode.connect => l10n.activeConnectHint,
      DiagramToolMode.lasso => l10n.activeLassoHint,
      DiagramToolMode.space => l10n.activeSpaceHint,
      DiagramToolMode.hand => l10n.activeHandHint,
      DiagramToolMode.select => '',
    };
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(20),
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              hint,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: onCancel,
              child: Text(l10n.cancel),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelerBreadcrumbs extends StatelessWidget {
  const _ModelerBreadcrumbs({required this.controller});

  final CoimBpmnController controller;

  @override
  Widget build(BuildContext context) {
    final crumbs = controller.breadcrumbs;
    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(8),
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < crumbs.length; i++) ...<Widget>[
              if (i > 0) const Icon(Icons.chevron_right, size: 16),
              TextButton(
                onPressed: i == crumbs.length - 1
                    ? null
                    : () => controller.drillToRoot(crumbs[i]),
                child: Text(
                  getLabel(crumbs[i]).isNotEmpty
                      ? getLabel(crumbs[i])
                      : crumbs[i].id,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
