import 'dart:async';
import 'dart:io';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_mindmapviewer/mindmapviewer.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_mindmap_controller.dart';

typedef MindMapChromeBuilder =
    Widget Function(BuildContext context, CoimMindMapController controller);

enum _MmEditorKind {
  controllerOnly,
  blank,
  document,
  json,
  markdown,
  opml,
  freemind,
  asset,
  memory,
  file,
}

class CoimMindMapEditor extends StatefulWidget {
  const CoimMindMapEditor({
    super.key,
    required CoimMindMapController this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmEditorKind.controllerOnly,
       rootTitle = 'Central Topic',
       layoutMode = MindMapLayoutMode.balancedTree,
       document = null,
       json = null,
       markdown = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapEditor.blank({
    super.key,
    this.rootTitle = 'Central Topic',
    this.layoutMode = MindMapLayoutMode.balancedTree,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmEditorKind.blank,
       document = null,
       json = null,
       markdown = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapEditor.document(
    MindMapDocument this.document, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmEditorKind.document,
       rootTitle = 'Central Topic',
       layoutMode = MindMapLayoutMode.balancedTree,
       json = null,
       markdown = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapEditor.json(
    String this.json, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmEditorKind.json,
       rootTitle = 'Central Topic',
       layoutMode = MindMapLayoutMode.balancedTree,
       document = null,
       markdown = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapEditor.markdown(
    String this.markdown, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmEditorKind.markdown,
       rootTitle = 'Central Topic',
       layoutMode = MindMapLayoutMode.balancedTree,
       document = null,
       json = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapEditor.opml(
    String this.opml, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmEditorKind.opml,
       rootTitle = 'Central Topic',
       layoutMode = MindMapLayoutMode.balancedTree,
       document = null,
       json = null,
       markdown = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapEditor.freemind(
    String this.freemind, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmEditorKind.freemind,
       rootTitle = 'Central Topic',
       layoutMode = MindMapLayoutMode.balancedTree,
       document = null,
       json = null,
       markdown = null,
       opml = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimMindMapEditor.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmEditorKind.asset,
       rootTitle = 'Central Topic',
       layoutMode = MindMapLayoutMode.balancedTree,
       document = null,
       json = null,
       markdown = null,
       opml = null,
       freemind = null,
       bytes = null,
       file = null;

  const CoimMindMapEditor.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmEditorKind.memory,
       rootTitle = 'Central Topic',
       layoutMode = MindMapLayoutMode.balancedTree,
       document = null,
       json = null,
       markdown = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       file = null;

  const CoimMindMapEditor.file(
    File this.file, {
    super.key,
    this.controller,
    this.theme,
    this.readOnly = false,
    this.showToolbar = true,
    this.showInspector = true,
    this.showMinimap = false,
    this.customRenderers = const <DiagramElementRenderer>[],
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _kind = _MmEditorKind.file,
       rootTitle = 'Central Topic',
       layoutMode = MindMapLayoutMode.balancedTree,
       document = null,
       json = null,
       markdown = null,
       opml = null,
       freemind = null,
       assetPath = null,
       assetBundle = null,
       bytes = null;

  final _MmEditorKind _kind;
  final CoimMindMapController? controller;
  final String rootTitle;
  final MindMapLayoutMode layoutMode;
  final MindMapDocument? document;
  final String? json;
  final String? markdown;
  final String? opml;
  final String? freemind;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final MindMapThemeData? theme;
  final bool readOnly;
  final bool showToolbar;
  final bool showInspector;
  final bool showMinimap;
  final List<DiagramElementRenderer> customRenderers;
  final CustomPainter? canvasForegroundPainter;
  final DiagramOverlayLayerBuilder? canvasOverlayBuilder;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;
  final MindMapChromeBuilder? toolbarBuilder;
  final MindMapChromeBuilder? inspectorBuilder;
  final void Function(MindMapDocument document)? onChanged;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> selection)? onSelectionChanged;
  final void Function(Object error, StackTrace stackTrace)? onError;

  @override
  State<CoimMindMapEditor> createState() => _CoimMindMapEditorState();
}

class _CoimMindMapEditorState extends State<CoimMindMapEditor> {
  static const double _phoneBreakpoint = 680.0;

  late CoimMindMapController _ctrl;
  bool _owns = false;
  bool _loading = false;
  bool _inspectorOpen = true;
  Object? _error;
  int _loadGeneration = 0;
  StreamSubscription<MindMapDocument>? _changesSub;
  VoidCallback? _selectionUnsub;
  String _lastSelectionKey = '';
  List<DiagramElementRenderer> _registeredCustom = const [];
  final FocusNode _outlineFocusNode = FocusNode(debugLabel: 'mm_outline');

  @override
  void initState() {
    super.initState();
    _attachController(widget.controller);
    _loadSource();
  }

  void _attachController(CoimMindMapController? external) {
    _owns = external == null;
    _ctrl =
        external ??
        CoimMindMapController(
          theme: widget.theme,
          customRenderers: widget.customRenderers,
          readOnly: widget.readOnly,
        );
    if (external != null) {
      if (widget.theme != null && _ctrl.theme != widget.theme) {
        _ctrl.updateTheme(widget.theme!);
      }
      _ctrl.readOnly = widget.readOnly;
      _syncCustomRenderers(const [], widget.customRenderers);
    } else {
      _registeredCustom = List<DiagramElementRenderer>.of(
        widget.customRenderers,
      );
    }
    _bindListeners();
  }

  void _detachController({required bool disposeOwned}) {
    unawaited(_changesSub?.cancel());
    _changesSub = null;
    _selectionUnsub?.call();
    _selectionUnsub = null;
    if (!_owns) {
      for (final r in _registeredCustom) {
        _ctrl.rendererRegistry.unregister(r);
      }
    }
    _registeredCustom = const [];
    if (disposeOwned && _owns) {
      _ctrl.dispose();
    }
  }

  void _syncCustomRenderers(
    List<DiagramElementRenderer> oldList,
    List<DiagramElementRenderer> newList,
  ) {
    if (listEquals(oldList, newList)) return;
    for (final r in _registeredCustom) {
      if (!newList.contains(r)) _ctrl.rendererRegistry.unregister(r);
    }
    for (final r in newList) {
      if (!_ctrl.rendererRegistry.renderers.contains(r)) {
        _ctrl.rendererRegistry.register(r);
      }
    }
    _registeredCustom = List<DiagramElementRenderer>.of(newList);
    _ctrl.scene.renderCache.clear();
    _ctrl.scene.sceneRevision.value++;
  }

  void _bindListeners() {
    unawaited(_changesSub?.cancel());
    _changesSub = _ctrl.changes.listen((doc) {
      widget.onChanged?.call(doc);
    });
    _selectionUnsub?.call();
    _lastSelectionKey = _ctrl.selection.selectedElements
        .map((e) => e.id)
        .join('\x00');
    _selectionUnsub = _ctrl.modeler.eventBus.on('selection.changed', (_) {
      final sel = _ctrl.selection.selectedElements;
      final key = sel.map((e) => e.id).join('\x00');
      if (key == _lastSelectionKey) return null;
      _lastSelectionKey = key;
      widget.onSelectionChanged?.call(sel);
      return null;
    });
  }

  @override
  void didUpdateWidget(covariant CoimMindMapEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerSwapped = oldWidget.controller != widget.controller;
    if (controllerSwapped) {
      _detachController(disposeOwned: true);
      _attachController(widget.controller);
    } else {
      if (widget.theme != null && widget.theme != oldWidget.theme) {
        _ctrl.updateTheme(widget.theme!);
      }
      if (widget.readOnly != oldWidget.readOnly) {
        _ctrl.readOnly = widget.readOnly;
      }
      _syncCustomRenderers(oldWidget.customRenderers, widget.customRenderers);
    }

    final sourceChanged =
        oldWidget._kind != widget._kind ||
        oldWidget.rootTitle != widget.rootTitle ||
        oldWidget.layoutMode != widget.layoutMode ||
        oldWidget.document != widget.document ||
        oldWidget.json != widget.json ||
        oldWidget.markdown != widget.markdown ||
        oldWidget.opml != widget.opml ||
        oldWidget.freemind != widget.freemind ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.assetBundle != widget.assetBundle ||
        !listEquals(oldWidget.bytes, widget.bytes) ||
        oldWidget.file?.path != widget.file?.path;

    if (sourceChanged ||
        (controllerSwapped && widget._kind != _MmEditorKind.controllerOnly)) {
      _loadSource();
    }
  }

  void _reportError(Object err, StackTrace st) {
    if (mounted) {
      setState(() {
        _loading = false;
        _error = err;
      });
    }
    widget.onError?.call(err, st);
  }

  void _loadSource() {
    final gen = ++_loadGeneration;
    _error = null;
    switch (widget._kind) {
      case _MmEditorKind.controllerOnly:
        _loading = false;
      case _MmEditorKind.blank:
        _loading = false;
        _ctrl.createBlankMindMap(
          rootTitle: widget.rootTitle,
          mode: widget.layoutMode,
        );
      case _MmEditorKind.document:
        _loading = false;
        try {
          _ctrl.importDocument(widget.document!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmEditorKind.json:
        _loading = false;
        try {
          _ctrl.importJson(widget.json!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmEditorKind.markdown:
        _loading = false;
        try {
          _ctrl.importMarkdown(widget.markdown!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmEditorKind.opml:
        _loading = false;
        try {
          _ctrl.importOpml(widget.opml!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmEditorKind.freemind:
        _loading = false;
        try {
          _ctrl.importFreeMind(widget.freemind!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmEditorKind.memory:
        _loading = false;
        try {
          _ctrl.importBytes(widget.bytes!);
        } catch (e, st) {
          _reportError(e, st);
        }
      case _MmEditorKind.asset:
        _loading = true;
        unawaited(_loadAsset(gen));
      case _MmEditorKind.file:
        _loading = true;
        unawaited(_loadFile(gen));
    }
  }

  Future<void> _loadAsset(int gen) async {
    try {
      final bundle = widget.assetBundle ?? rootBundle;
      final data = await bundle.load(widget.assetPath!);
      if (!mounted || gen != _loadGeneration) return;
      _ctrl.importBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (e, st) {
      if (!mounted || gen != _loadGeneration) return;
      _reportError(e, st);
    }
  }

  Future<void> _loadFile(int gen) async {
    try {
      final bytes = await widget.file!.readAsBytes();
      if (!mounted || gen != _loadGeneration) return;
      _ctrl.importBytes(bytes);
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (e, st) {
      if (!mounted || gen != _loadGeneration) return;
      _reportError(e, st);
    }
  }

  void _addChildAndSelect([String? parentId]) {
    if (_ctrl.readOnly || _ctrl.document == null) return;
    final created = _ctrl.modeling.addChildTopic(
      parentId ?? _ctrl.selectedTopicId,
      title: 'New Topic',
    );
    if (created != null) {
      _ctrl.selectElement(created.id);
      if (!_ctrl.outlineMode) {
        _ctrl.focusElement(created.id);
      }
    }
  }

  void _addSiblingAndSelect([String? topicId]) {
    if (_ctrl.readOnly || _ctrl.document == null) return;
    final created = _ctrl.modeling.addSiblingTopic(
      topicId ?? _ctrl.selectedTopicId,
      title: 'New Topic',
    );
    if (created != null) {
      _ctrl.selectElement(created.id);
      if (!_ctrl.outlineMode) {
        _ctrl.focusElement(created.id);
      }
    }
  }

  void _deleteElements(List<DiagramElement> elements) {
    final doc = _ctrl.document;
    if (_ctrl.readOnly || doc == null) return;
    String? fallbackSelectId;
    for (final el in elements) {
      if (doc.relationships.any((r) => r.id == el.id)) {
        _ctrl.modeling.deleteRelationship(el.id);
        fallbackSelectId ??= doc.root.id;
      } else if (el.id != doc.root.id && doc.root.findById(el.id) != null) {
        final parent = doc.root.findParentOf(el.id);
        fallbackSelectId ??= parent?.id ?? doc.root.id;
        _ctrl.modeling.deleteTopic(el.id);
      }
    }
    if (fallbackSelectId != null) {
      _ctrl.selectElement(fallbackSelectId);
    }
  }

  void _deleteSelected() {
    final sel = _ctrl.selection.selectedElements;
    if (sel.isEmpty) return;
    _deleteElements(List<DiagramElement>.of(sel));
  }

  bool _canDeleteSelected() {
    final doc = _ctrl.document;
    if (_ctrl.readOnly || doc == null) return false;
    final sel = _ctrl.selection.selectedElements;
    if (sel.isEmpty) return false;
    return sel.any(
      (el) =>
          (el.id != doc.root.id && doc.root.findById(el.id) != null) ||
          doc.relationships.any((r) => r.id == el.id),
    );
  }

  void _toggleConnectMode() {
    if (_ctrl.readOnly || _ctrl.document == null) return;
    if (_ctrl.interaction.activeTool == DiagramToolMode.connect) {
      _ctrl.interaction.cancelTool();
      return;
    }
    final srcEl = _ctrl.modeler.elementRegistry.get(_ctrl.selectedTopicId);
    if (srcEl is DiagramShape) {
      _ctrl.interaction.startConnect(srcEl);
    }
  }

  bool _isEditableTextFocused() {
    return FocusManager.instance.primaryFocus?.context?.widget is EditableText;
  }

  KeyEventResult _handleMindMapKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (_isEditableTextFocused()) {
      return KeyEventResult.ignored;
    }
    final doc = _ctrl.document;
    if (doc == null) return KeyEventResult.ignored;

    final key = event.logicalKey;
    final shift = HardwareKeyboard.instance.isShiftPressed;

    if (key == LogicalKeyboardKey.tab && !shift && !_ctrl.readOnly) {
      _addChildAndSelect();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter && !_ctrl.readOnly) {
      _addSiblingAndSelect();
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.delete ||
            key == LogicalKeyboardKey.backspace) &&
        !_ctrl.readOnly) {
      if (_canDeleteSelected()) {
        _deleteSelected();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      final parent = doc.root.findParentOf(_ctrl.selectedTopicId);
      if (parent != null) {
        _ctrl.selectElement(parent.id);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      final current = doc.root.findById(_ctrl.selectedTopicId);
      if (current != null && !current.collapsed && current.children.isNotEmpty) {
        _ctrl.selectElement(current.children.first.id);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      final parent = doc.root.findParentOf(_ctrl.selectedTopicId);
      if (parent != null) {
        final idx = parent.children.indexWhere(
          (c) => c.id == _ctrl.selectedTopicId,
        );
        if (idx > 0) {
          _ctrl.selectElement(parent.children[idx - 1].id);
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      final parent = doc.root.findParentOf(_ctrl.selectedTopicId);
      if (parent != null) {
        final idx = parent.children.indexWhere(
          (c) => c.id == _ctrl.selectedTopicId,
        );
        if (idx >= 0 && idx < parent.children.length - 1) {
          _ctrl.selectElement(parent.children[idx + 1].id);
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    }

    return KeyEventResult.ignored;
  }

  void _openInspectorSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.35,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) => widget.inspectorBuilder != null
              ? widget.inspectorBuilder!(sheetCtx, _ctrl)
              : _TopicInspector(
                  controller: _ctrl,
                  scrollController: scrollCtrl,
                  onDeleted: () => Navigator.of(sheetCtx).maybePop(),
                ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _loadGeneration++;
    _outlineFocusNode.dispose();
    _detachController(disposeOwned: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme ?? _ctrl.theme;
    return AnimatedBuilder(
      animation: Listenable.merge([_ctrl, _ctrl.interaction, _ctrl.viewport]),
      builder: (context, _) {
        if (_loading) {
          return widget.loadingBuilder?.call(context) ??
              const Center(child: CircularProgressIndicator());
        }
        if (_error != null) {
          return widget.errorBuilder?.call(context, _error!) ??
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Failed to load mind map: $_error'),
                ),
              );
        }
        final doc = _ctrl.document;
        if (doc == null || !_ctrl.hasDocument) {
          return widget.emptyBuilder?.call(context) ??
              const Center(child: Text('No mind map loaded.'));
        }

        final selectedTopic = doc.root.findById(_ctrl.selectedTopicId);
        final isConnecting =
            _ctrl.interaction.activeTool == DiagramToolMode.connect;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isPhone = constraints.maxWidth < _phoneBreakpoint;
            final mainContent = _ctrl.outlineMode
                ? Focus(
                    focusNode: _outlineFocusNode,
                    autofocus: true,
                    onKeyEvent: (_, e) => _handleMindMapKeyEvent(e),
                    child: _OutlineView(
                      controller: _ctrl,
                      root: doc.root,
                      onAddChild: _addChildAndSelect,
                      onAddSibling: _addSiblingAndSelect,
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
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
                        labelResolver: HeadlessMindMapViewer.resolveLabel,
                        directEditInitialText:
                            HeadlessMindMapViewer.resolveLabel,
                        onCommitDirectEdit: (el, nextValue) {
                          final trimmed = nextValue.trim();
                          if (trimmed.isEmpty) return;
                          if (el.businessObject is MindMapTopic) {
                            _ctrl.modeling.updateTopic(el.id, title: trimmed);
                          } else if (el.businessObject is MindMapRelationship) {
                            _ctrl.modeling.updateRelationship(
                              el.id,
                              label: trimmed,
                            );
                          }
                        },
                        onDeleteElements: _deleteElements,
                        canConnectPredicate: (src, tgt) =>
                            src.id != tgt.id &&
                            src.businessObject is MindMapTopic &&
                            tgt.businessObject is MindMapTopic,
                        onConnectElements: (src, tgt) {
                          if (_ctrl.readOnly ||
                              src.id == tgt.id ||
                              src.businessObject is! MindMapTopic ||
                              tgt.businessObject is! MindMapTopic) {
                            return;
                          }
                          final rel = _ctrl.modeling.addRelationship(
                            src.id,
                            tgt.id,
                          );
                          _ctrl.selectElement(rel.id);
                        },
                        onCustomKeyEvent: _handleMindMapKeyEvent,
                        onElementTap: widget.onElementTap,
                        foregroundPainter: widget.canvasForegroundPainter,
                        overlayBuilder: widget.canvasOverlayBuilder,
                      ),
                      if (widget.showMinimap && !isPhone)
                        Positioned(
                          left: 12,
                          bottom: 12,
                          child: DiagramMinimap(
                            scene: _ctrl.scene,
                            viewport: _ctrl.viewport,
                            width: 164,
                            height: 108,
                          ),
                        ),
                    ],
                  );

            return Column(
              children: [
                if (widget.showToolbar)
                  widget.toolbarBuilder != null
                      ? widget.toolbarBuilder!(context, _ctrl)
                      : Material(
                          elevation: 1,
                          child: Row(
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      if (!_ctrl.readOnly) ...[
                                        IconButton(
                                          tooltip: 'Undo',
                                          icon: const Icon(Icons.undo, size: 18),
                                          onPressed: _ctrl.canUndo
                                              ? _ctrl.undo
                                              : null,
                                        ),
                                        IconButton(
                                          tooltip: 'Redo',
                                          icon: const Icon(Icons.redo, size: 18),
                                          onPressed: _ctrl.canRedo
                                              ? _ctrl.redo
                                              : null,
                                        ),
                                        FilledButton.tonalIcon(
                                          icon: const Icon(
                                            Icons.subdirectory_arrow_right,
                                            size: 16,
                                          ),
                                          label: const Text('Child'),
                                          onPressed: () => _addChildAndSelect(),
                                        ),
                                        const SizedBox(width: 6),
                                        OutlinedButton.icon(
                                          icon: const Icon(Icons.add, size: 16),
                                          label: const Text('Sibling'),
                                          onPressed: () => _addSiblingAndSelect(),
                                        ),
                                        const SizedBox(width: 6),
                                        IconButton(
                                          tooltip:
                                              (selectedTopic?.collapsed ?? false)
                                              ? 'Expand'
                                              : 'Collapse',
                                          icon: Icon(
                                            (selectedTopic?.collapsed ?? false)
                                                ? Icons.unfold_more
                                                : Icons.unfold_less,
                                            size: 18,
                                          ),
                                          onPressed:
                                              (selectedTopic != null &&
                                                  selectedTopic.children.isNotEmpty)
                                              ? () => _ctrl.modeling.toggleCollapse(
                                                  selectedTopic.id,
                                                )
                                              : null,
                                        ),
                                        IconButton(
                                          tooltip: isConnecting
                                              ? 'Cancel Cross-Link'
                                              : 'Connect (Cross-Link)',
                                          isSelected: isConnecting,
                                          icon: Icon(
                                            Icons.timeline,
                                            size: 18,
                                            color: isConnecting
                                                ? Theme.of(
                                                    context,
                                                  ).colorScheme.primary
                                                : null,
                                          ),
                                          onPressed: _ctrl.outlineMode
                                              ? null
                                              : _toggleConnectMode,
                                        ),
                                        IconButton(
                                          tooltip: 'Delete',
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                          ),
                                          onPressed: _canDeleteSelected()
                                              ? _deleteSelected
                                              : null,
                                        ),
                                      ],
                                      IconButton(
                                        tooltip: _ctrl.outlineMode
                                            ? 'Canvas View'
                                            : 'Outline View',
                                        icon: Icon(
                                          _ctrl.outlineMode
                                              ? Icons.account_tree_outlined
                                              : Icons.format_list_bulleted,
                                          size: 18,
                                        ),
                                        onPressed: () =>
                                            _ctrl.outlineMode = !_ctrl.outlineMode,
                                      ),
                                      DropdownButton<MindMapLayoutMode>(
                                        value: doc.layoutMode,
                                        underline: const SizedBox.shrink(),
                                        onChanged: _ctrl.readOnly
                                            ? null
                                            : (m) {
                                                if (m != null) {
                                                  _ctrl.modeling.setLayoutMode(m);
                                                }
                                              },
                                        items: [
                                          for (final m in MindMapLayoutMode.values)
                                            DropdownMenuItem(
                                              value: m,
                                              child: Text(m.name),
                                            ),
                                        ],
                                      ),
                                      IconButton(
                                        tooltip: 'Fit view',
                                        icon: const Icon(Icons.fit_screen, size: 18),
                                        onPressed: _ctrl.zoomToFit,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (widget.showInspector)
                                IconButton(
                                  tooltip: 'Topic Inspector',
                                  isSelected: !isPhone && _inspectorOpen,
                                  icon: const Icon(Icons.tune, size: 18),
                                  onPressed: () {
                                    if (isPhone) {
                                      _openInspectorSheet(context);
                                    } else {
                                      setState(
                                        () => _inspectorOpen = !_inspectorOpen,
                                      );
                                    }
                                  },
                                ),
                            ],
                          ),
                        ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: mainContent),
                      if (widget.showInspector && !isPhone && _inspectorOpen)
                        SizedBox(
                          width: 296,
                          child: Material(
                            elevation: 2,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: Theme.of(context).dividerColor,
                                  ),
                                ),
                              ),
                              child: widget.inspectorBuilder != null
                                  ? widget.inspectorBuilder!(context, _ctrl)
                                  : _TopicInspector(controller: _ctrl),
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
}

class _OutlineView extends StatefulWidget {
  const _OutlineView({
    required this.controller,
    required this.root,
    required this.onAddChild,
    required this.onAddSibling,
  });

  final CoimMindMapController controller;
  final MindMapTopic root;
  final void Function([String? parentId]) onAddChild;
  final void Function([String? topicId]) onAddSibling;

  @override
  State<_OutlineView> createState() => _OutlineViewState();
}

class _OutlineViewState extends State<_OutlineView> {
  String? _editingTopicId;
  String? _lastTapTopicId;
  DateTime? _lastTapTime;
  final TextEditingController _editCtrl = TextEditingController();
  final FocusNode _editFocus = FocusNode();

  @override
  void dispose() {
    _editCtrl.dispose();
    _editFocus.dispose();
    super.dispose();
  }

  void _startEdit(MindMapTopic topic) {
    if (widget.controller.readOnly) return;
    setState(() {
      _editingTopicId = topic.id;
      _editCtrl.text = topic.title;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editingTopicId == topic.id) {
        _editFocus.requestFocus();
      }
    });
  }

  void _commitEdit(String topicId) {
    final next = _editCtrl.text.trim();
    setState(() => _editingTopicId = null);
    if (next.isNotEmpty) {
      widget.controller.modeling.updateTopic(topicId, title: next);
    }
  }

  void _cancelEdit() {
    setState(() => _editingTopicId = null);
  }

  String? _prevSiblingId(MindMapTopic root, String topicId) {
    final parent = root.findParentOf(topicId);
    if (parent == null) return null;
    final idx = parent.children.indexWhere((c) => c.id == topicId);
    return idx > 0 ? parent.children[idx - 1].id : null;
  }

  String? _grandParentId(MindMapTopic root, String topicId) {
    final parent = root.findParentOf(topicId);
    if (parent == null) return null;
    return root.findParentOf(parent.id)?.id;
  }

  @override
  Widget build(BuildContext context) {
    final rows = <(int, MindMapTopic)>[];
    void walk(MindMapTopic t, int d) {
      rows.add((d, t));
      if (!t.collapsed) {
        for (final c in t.children) {
          walk(c, d + 1);
        }
      }
    }

    walk(widget.root, 0);
    final selectedId = widget.controller.selectedTopicId;
    final colorScheme = Theme.of(context).colorScheme;
    final readOnly = widget.controller.readOnly;

    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final (depth, topic) = rows[i];
        final isSelected = topic.id == selectedId;
        final isRoot = topic.id == widget.root.id;
        final isEditing = _editingTopicId == topic.id;
        final customColor = MindMapElementRenderer.parseHexColor(
          topic.colorHex,
        );
        final dotColor =
            customColor ?? widget.controller.theme.branchColor(topic.branchColorIndex);

        final prevSibling = _prevSiblingId(widget.root, topic.id);
        final grandParent = _grandParentId(widget.root, topic.id);
        final parent = widget.root.findParentOf(topic.id);
        final siblingIdx =
            parent?.children.indexWhere((c) => c.id == topic.id) ?? -1;
        final canMoveUp = siblingIdx > 0;
        final canMoveDown =
            parent != null &&
            siblingIdx >= 0 &&
            siblingIdx < parent.children.length - 1;

        return Material(
          color: isSelected
              ? colorScheme.primaryContainer.withValues(alpha: 0.45)
              : Colors.transparent,
          child: InkWell(
            onTap: () {
              final now = DateTime.now();
              final isDoubleTap =
                  !readOnly &&
                  _lastTapTopicId == topic.id &&
                  _lastTapTime != null &&
                  now.difference(_lastTapTime!) <
                      const Duration(milliseconds: 350);
              _lastTapTopicId = topic.id;
              _lastTapTime = now;
              widget.controller.selectElement(topic.id);
              if (isDoubleTap) {
                _startEdit(topic);
              }
            },
            child: Padding(
              padding: EdgeInsets.only(
                left: 8.0 + depth * 20.0,
                right: 4,
                top: 4,
                bottom: 4,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: topic.children.isEmpty
                        ? Center(
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          )
                        : IconButton(
                            padding: EdgeInsets.zero,
                            tooltip: topic.collapsed ? 'Expand' : 'Collapse',
                            icon: Icon(
                              topic.collapsed
                                  ? Icons.chevron_right
                                  : Icons.expand_more,
                              size: 18,
                            ),
                            onPressed: () => widget.controller.modeling
                                .toggleCollapse(topic.id),
                          ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: isEditing
                        ? TextField(
                            controller: _editCtrl,
                            focusNode: _editFocus,
                            autofocus: true,
                            decoration: const InputDecoration(
                              isDense: true,
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                            ),
                            onSubmitted: (_) => _commitEdit(topic.id),
                            onTapOutside: (_) => _commitEdit(topic.id),
                          )
                        : Wrap(
                            spacing: 6,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                topic.title,
                                style: TextStyle(
                                  fontWeight: isRoot || isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                              if (topic.collapsed && topic.descendantCount > 0)
                                Text(
                                  '(+${topic.descendantCount})',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: dotColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              if (topic.notes.isNotEmpty)
                                const Icon(Icons.notes, size: 13),
                              if (topic.priority != null)
                                Text(
                                  'P${topic.priority}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                              if (topic.progress != null)
                                Text(
                                  '${topic.progress}%',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF059669),
                                  ),
                                ),
                            ],
                          ),
                  ),
                  if (!readOnly && isEditing) ...[
                    IconButton(
                      tooltip: 'Save title',
                      icon: const Icon(Icons.check, size: 18),
                      onPressed: () => _commitEdit(topic.id),
                    ),
                    IconButton(
                      tooltip: 'Cancel edit',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: _cancelEdit,
                    ),
                  ] else if (!readOnly) ...[
                    IconButton(
                      tooltip: 'Edit topic',
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      onPressed: () {
                        widget.controller.selectElement(topic.id);
                        _startEdit(topic);
                      },
                    ),
                    IconButton(
                      tooltip: 'Add child',
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: () => widget.onAddChild(topic.id),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Topic actions',
                      icon: const Icon(Icons.more_vert, size: 18),
                      onSelected: (action) {
                        switch (action) {
                          case 'sibling':
                            widget.onAddSibling(topic.id);
                          case 'indent':
                            if (prevSibling != null) {
                              widget.controller.modeling.reparentSubtree(
                                topic.id,
                                prevSibling,
                              );
                            }
                          case 'outdent':
                            if (grandParent != null) {
                              widget.controller.modeling.reparentSubtree(
                                topic.id,
                                grandParent,
                              );
                            }
                          case 'up':
                            widget.controller.modeling.reorderTopic(
                              topic.id,
                              -1,
                            );
                          case 'down':
                            widget.controller.modeling.reorderTopic(
                              topic.id,
                              1,
                            );
                          case 'delete':
                            final p = widget.root.findParentOf(topic.id);
                            widget.controller.modeling.deleteTopic(topic.id);
                            if (p != null) {
                              widget.controller.selectElement(p.id);
                            }
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'sibling',
                          child: Text('Add sibling'),
                        ),
                        if (!isRoot) ...[
                          PopupMenuItem(
                            value: 'indent',
                            enabled: prevSibling != null,
                            child: const Text('Indent'),
                          ),
                          PopupMenuItem(
                            value: 'outdent',
                            enabled: grandParent != null,
                            child: const Text('Outdent'),
                          ),
                          PopupMenuItem(
                            value: 'up',
                            enabled: canMoveUp,
                            child: const Text('Move up'),
                          ),
                          PopupMenuItem(
                            value: 'down',
                            enabled: canMoveDown,
                            child: const Text('Move down'),
                          ),
                          const PopupMenuDivider(),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete topic'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TopicInspector extends StatefulWidget {
  const _TopicInspector({
    required this.controller,
    this.scrollController,
    this.onDeleted,
  });

  final CoimMindMapController controller;
  final ScrollController? scrollController;
  final VoidCallback? onDeleted;

  @override
  State<_TopicInspector> createState() => _TopicInspectorState();
}

class _TopicInspectorState extends State<_TopicInspector> {
  static const _swatches = <String>[
    '#2563EB',
    '#059669',
    '#D97706',
    '#DC2626',
    '#7C3AED',
    '#DB2777',
    '#0891B2',
    '#1E293B',
  ];

  static const _quickIcons = <String>['star', 'flag', 'idea', 'check', 'warn'];

  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();
  final TextEditingController _iconCtrl = TextEditingController();
  final TextEditingController _tagCtrl = TextEditingController();
  final TextEditingController _relLabelCtrl = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _notesFocus = FocusNode();
  final FocusNode _relLabelFocus = FocusNode();
  String? _boundId;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _iconCtrl.dispose();
    _tagCtrl.dispose();
    _relLabelCtrl.dispose();
    _titleFocus.dispose();
    _notesFocus.dispose();
    _relLabelFocus.dispose();
    super.dispose();
  }

  void _syncFields(MindMapTopic? topic, MindMapRelationship? rel) {
    final nextId = rel != null ? 'rel:${rel.id}' : topic?.id;
    final switched = _boundId != nextId;
    _boundId = nextId;
    if (rel != null) {
      if (switched || (!_relLabelFocus.hasFocus && _relLabelCtrl.text != rel.label)) {
        _relLabelCtrl.text = rel.label;
      }
    } else if (topic != null) {
      if (switched || (!_titleFocus.hasFocus && _titleCtrl.text != topic.title)) {
        _titleCtrl.text = topic.title;
      }
      if (switched || (!_notesFocus.hasFocus && _notesCtrl.text != topic.notes)) {
        _notesCtrl.text = topic.notes;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.controller.document;
    if (doc == null) return const SizedBox.shrink();
    final readOnly = widget.controller.readOnly;
    final selectedRel = widget.controller.selectedRelationship;

    if (selectedRel != null) {
      _syncFields(null, selectedRel);
      final src = doc.root.findById(selectedRel.sourceId)?.title ?? selectedRel.sourceId;
      final tgt = doc.root.findById(selectedRel.targetId)?.title ?? selectedRel.targetId;
      return ListView(
        controller: widget.scrollController,
        padding: const EdgeInsets.all(14),
        children: [
          Text('Cross-Link', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text('$src → $tgt', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          TextField(
            controller: _relLabelCtrl,
            focusNode: _relLabelFocus,
            enabled: !readOnly,
            decoration: const InputDecoration(
              labelText: 'Label',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onSubmitted: (val) => widget.controller.modeling.updateRelationship(
              selectedRel.id,
              label: val.trim(),
            ),
          ),
          const SizedBox(height: 12),
          if (!readOnly) ...[
            FilledButton.tonal(
              onPressed: () => widget.controller.modeling.updateRelationship(
                selectedRel.id,
                label: _relLabelCtrl.text.trim(),
              ),
              child: const Text('Apply Label'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Delete Cross-Link'),
              onPressed: () {
                widget.controller.modeling.deleteRelationship(selectedRel.id);
                widget.controller.selectElement(doc.root.id);
                widget.onDeleted?.call();
              },
            ),
          ],
        ],
      );
    }

    final topic = doc.root.findById(widget.controller.selectedTopicId) ?? doc.root;
    _syncFields(topic, null);
    final isRoot = topic.id == doc.root.id;
    final currentParent = doc.root.findParentOf(topic.id);

    final validParents = <MindMapTopic>[];
    if (!isRoot) {
      void collectCandidates(MindMapTopic t) {
        if (t.id == currentParent?.id ||
            widget.controller.modeler.mindMapRules.canReparent(topic.id, t.id)) {
          validParents.add(t);
        }
        for (final c in t.children) {
          if (c.id != topic.id) collectCandidates(c);
        }
      }

      collectCandidates(doc.root);
    }

    final links = doc.relationships
        .where((r) => r.sourceId == topic.id || r.targetId == topic.id)
        .toList(growable: false);

    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          isRoot ? 'Central Topic' : 'Topic Inspector',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('mm_inspector_title'),
          controller: _titleCtrl,
          focusNode: _titleFocus,
          enabled: !readOnly,
          decoration: const InputDecoration(
            labelText: 'Title',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onSubmitted: (val) {
            final t = val.trim();
            if (t.isNotEmpty) {
              widget.controller.modeling.updateTopic(topic.id, title: t);
            }
          },
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('mm_inspector_notes'),
          controller: _notesCtrl,
          focusNode: _notesFocus,
          enabled: !readOnly,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Notes',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        if (!readOnly) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonal(
              onPressed: () {
                final title = _titleCtrl.text.trim();
                widget.controller.modeling.updateTopic(
                  topic.id,
                  title: title.isNotEmpty ? title : null,
                  notes: _notesCtrl.text,
                );
              },
              child: const Text('Apply'),
            ),
          ),
        ],
        const Divider(height: 20),
        Text('Priority', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            ChoiceChip(
              label: const Text('None'),
              selected: topic.priority == null,
              onSelected: readOnly
                  ? null
                  : (_) => widget.controller.modeling.updateTopic(
                      topic.id,
                      clearPriority: true,
                    ),
            ),
            for (var p = 1; p <= 5; p++)
              ChoiceChip(
                label: Text('P$p'),
                selected: topic.priority == p,
                onSelected: readOnly
                    ? null
                    : (_) => widget.controller.modeling.updateTopic(
                        topic.id,
                        priority: p,
                      ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Progress: ${topic.progress == null ? 'None' : '${topic.progress}%'}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            if (!readOnly && topic.progress != null)
              TextButton(
                onPressed: () => widget.controller.modeling.updateTopic(
                  topic.id,
                  clearProgress: true,
                ),
                child: const Text('Clear'),
              ),
          ],
        ),
        Slider(
          key: const Key('mm_inspector_progress'),
          value: (topic.progress ?? 0).clamp(0, 100).toDouble(),
          min: 0,
          max: 100,
          divisions: 20,
          label: '${topic.progress ?? 0}%',
          onChanged: readOnly
              ? null
              : (v) => widget.controller.modeling.updateTopic(
                  topic.id,
                  progress: v.round(),
                ),
        ),
        const SizedBox(height: 8),
        Text('Color', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            InkWell(
              onTap: readOnly
                  ? null
                  : () => widget.controller.modeling.updateTopic(
                      topic.id,
                      clearColorHex: true,
                    ),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: topic.colorHex == null
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey,
                    width: topic.colorHex == null ? 2.5 : 1,
                  ),
                ),
                child: const Icon(Icons.close, size: 14),
              ),
            ),
            for (final hex in _swatches)
              InkWell(
                onTap: readOnly
                    ? null
                    : () => widget.controller.modeling.updateTopic(
                        topic.id,
                        colorHex: hex,
                      ),
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: MindMapElementRenderer.parseHexColor(hex),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: topic.colorHex?.toUpperCase() == hex
                          ? Theme.of(context).colorScheme.onSurface
                          : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Divider(height: 20),
        Text('Icons', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final icon in topic.icons)
              InputChip(
                label: Text(icon),
                onDeleted: readOnly
                    ? null
                    : () {
                        final next = List<String>.of(topic.icons)..remove(icon);
                        widget.controller.modeling.updateTopic(
                          topic.id,
                          icons: next,
                        );
                      },
              ),
          ],
        ),
        if (!readOnly) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final q in _quickIcons)
                ActionChip(
                  label: Text('+$q', style: const TextStyle(fontSize: 11)),
                  onPressed: () {
                    if (topic.icons.contains(q)) return;
                    widget.controller.modeling.updateTopic(
                      topic.id,
                      icons: [...topic.icons, q],
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _iconCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Add custom icon',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (val) {
                    final v = val.trim();
                    if (v.isEmpty) return;
                    _iconCtrl.clear();
                    widget.controller.modeling.updateTopic(
                      topic.id,
                      icons: [...topic.icons, v],
                    );
                  },
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Text('Tags', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final tag in topic.tags)
              InputChip(
                label: Text('#$tag'),
                onDeleted: readOnly
                    ? null
                    : () {
                        final next = List<String>.of(topic.tags)..remove(tag);
                        widget.controller.modeling.updateTopic(
                          topic.id,
                          tags: next,
                        );
                      },
              ),
          ],
        ),
        if (!readOnly) ...[
          const SizedBox(height: 6),
          TextField(
            key: const Key('mm_inspector_tag'),
            controller: _tagCtrl,
            decoration: const InputDecoration(
              hintText: 'Add tag and press Enter',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onSubmitted: (val) {
              final v = val.trim().replaceFirst('#', '');
              if (v.isEmpty || topic.tags.contains(v)) return;
              _tagCtrl.clear();
              widget.controller.modeling.updateTopic(
                topic.id,
                tags: [...topic.tags, v],
              );
            },
          ),
        ],
        if (!isRoot && validParents.isNotEmpty) ...[
          const Divider(height: 20),
          Text('Parent Topic', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            key: ValueKey('parent_${topic.id}_${currentParent?.id}'),
            initialValue: currentParent?.id,
            decoration: const InputDecoration(
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: [
              for (final p in validParents)
                DropdownMenuItem(value: p.id, child: Text(p.title)),
            ],
            onChanged: readOnly
                ? null
                : (newParentId) {
                    if (newParentId != null &&
                        newParentId != currentParent?.id) {
                      widget.controller.modeling.reparentSubtree(
                        topic.id,
                        newParentId,
                      );
                    }
                  },
          ),
        ],
        const Divider(height: 20),
        Text(
          'Cross-Links (${links.length})',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 6),
        if (links.isEmpty)
          Text(
            'No cross-links for this topic.',
            style: Theme.of(context).textTheme.bodySmall,
          )
        else
          for (final rel in links)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                rel.sourceId == topic.id
                    ? '→ ${doc.root.findById(rel.targetId)?.title ?? rel.targetId}'
                    : '← ${doc.root.findById(rel.sourceId)?.title ?? rel.sourceId}',
              ),
              subtitle: rel.label.isNotEmpty ? Text(rel.label) : null,
              trailing: readOnly
                  ? null
                  : IconButton(
                      tooltip: 'Delete cross-link',
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () =>
                          widget.controller.modeling.deleteRelationship(rel.id),
                    ),
            ),
        if (!readOnly && !isRoot) ...[
          const Divider(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Delete Topic'),
            onPressed: () {
              final parent = doc.root.findParentOf(topic.id);
              widget.controller.modeling.deleteTopic(topic.id);
              if (parent != null) {
                widget.controller.selectElement(parent.id);
              }
              widget.onDeleted?.call();
            },
          ),
        ],
      ],
    );
  }
}
