import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_workflowviewer/workflowviewer.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_workflow_controller.dart';

class CoimWorkflowEditor extends StatefulWidget {
  const CoimWorkflowEditor({
    super.key,
    required CoimWorkflowController this.controller,
    this.theme,
    this.readOnly = false,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _isBlank = false,
       initialName = 'Workflow',
       catalog = null,
       document = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimWorkflowEditor.blank({
    super.key,
    this.initialName = 'Workflow',
    this.controller,
    this.catalog,
    this.theme,
    this.readOnly = false,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _isBlank = true,
       document = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimWorkflowEditor.document(
    WorkflowDocument this.document, {
    super.key,
    this.controller,
    this.catalog,
    this.theme,
    this.readOnly = false,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _isBlank = false,
       initialName = 'Workflow',
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimWorkflowEditor.json(
    String this.json, {
    super.key,
    this.controller,
    this.catalog,
    this.theme,
    this.readOnly = false,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _isBlank = false,
       initialName = 'Workflow',
       document = null,
       assetPath = null,
       assetBundle = null,
       bytes = null,
       file = null;

  const CoimWorkflowEditor.asset(
    String this.assetPath, {
    super.key,
    this.assetBundle,
    this.controller,
    this.catalog,
    this.theme,
    this.readOnly = false,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _isBlank = false,
       initialName = 'Workflow',
       document = null,
       json = null,
       bytes = null,
       file = null;

  const CoimWorkflowEditor.memory(
    Uint8List this.bytes, {
    super.key,
    this.controller,
    this.catalog,
    this.theme,
    this.readOnly = false,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _isBlank = false,
       initialName = 'Workflow',
       document = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       file = null;

  const CoimWorkflowEditor.file(
    File this.file, {
    super.key,
    this.controller,
    this.catalog,
    this.theme,
    this.readOnly = false,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.toolbarBuilder,
    this.inspectorBuilder,
    this.customRenderers,
    this.canvasForegroundPainter,
    this.canvasOverlayBuilder,
    this.onChanged,
    this.onElementTap,
    this.onSelectionChanged,
    this.onError,
  }) : _isBlank = false,
       initialName = 'Workflow',
       document = null,
       json = null,
       assetPath = null,
       assetBundle = null,
       bytes = null;

  final CoimWorkflowController? controller;
  final bool _isBlank;
  final String initialName;
  final WorkflowNodeCatalog? catalog;
  final WorkflowDocument? document;
  final String? json;
  final String? assetPath;
  final AssetBundle? assetBundle;
  final Uint8List? bytes;
  final File? file;
  final WorkflowThemeData? theme;
  final bool readOnly;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;
  final Widget Function(BuildContext context, CoimWorkflowController controller)?
  toolbarBuilder;
  final Widget Function(BuildContext context, CoimWorkflowController controller)?
  inspectorBuilder;
  final List<DiagramElementRenderer>? customRenderers;
  final CustomPainter? canvasForegroundPainter;
  final DiagramOverlayLayerBuilder? canvasOverlayBuilder;
  final void Function(WorkflowDocument document)? onChanged;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(List<DiagramElement> selection)? onSelectionChanged;
  final void Function(Object error, StackTrace stackTrace)? onError;

  @override
  State<CoimWorkflowEditor> createState() => _CoimWorkflowEditorState();
}

class _CoimWorkflowEditorState extends State<CoimWorkflowEditor> {
  static const List<String> _categoryOrder = <String>[
    'Trigger',
    'Action',
    'Logic',
    'Flow',
    'End',
  ];

  late CoimWorkflowController _ctrl;
  bool _owns = false;
  bool _loading = false;
  Object? _error;
  int _loadGen = 0;
  List<DiagramElementRenderer> _registeredCustom = const [];
  List<String> _lastSelectionIds = const [];
  void Function()? _selSub;
  StreamSubscription<WorkflowDocument?>? _changeSub;

  bool _connectPortsMode = false;
  String? _pendingSrcNodeId;
  String? _pendingSrcPortId;

  @override
  void initState() {
    super.initState();
    _attachController();
    _syncCustomRenderers(widget.customRenderers);
    _loadSource(initial: true);
  }

  void _attachController() {
    _owns = widget.controller == null;
    _ctrl =
        widget.controller ??
        CoimWorkflowController(
          theme: widget.theme,
          catalog: widget.catalog,
          readOnly: widget.readOnly,
        );
    if (widget.theme != null && _ctrl.theme != widget.theme) {
      _ctrl.updateTheme(widget.theme!);
    }
    if (widget.controller == null) {
      _ctrl.readOnly = widget.readOnly;
    } else if (widget.readOnly && !_ctrl.readOnly) {
      _ctrl.readOnly = true;
    }
    _lastSelectionIds = _ctrl.modeler.selection.selectedElements
        .map((e) => e.id)
        .toList(growable: false);
    _selSub = _ctrl.modeler.eventBus.on('selection.changed', (_) {
      final selected = _ctrl.modeler.selection.selectedElements;
      final ids = selected.map((e) => e.id).toList(growable: false);
      if (listEquals(ids, _lastSelectionIds)) return null;
      _lastSelectionIds = ids;
      widget.onSelectionChanged?.call(selected);
      return null;
    });
    _changeSub = _ctrl.changes.listen((doc) {
      if (doc == null) return;
      if (_pendingSrcNodeId != null && doc.nodeById(_pendingSrcNodeId!) == null) {
        _cancelPendingPortConnection(rebuild: false);
      }
      widget.onChanged?.call(doc);
    });
  }

  void _detachController() {
    unawaited(_changeSub?.cancel());
    _changeSub = null;
    _selSub?.call();
    _selSub = null;
    _clearCustomRenderers();
    if (_owns) _ctrl.dispose();
  }

  void _clearCustomRenderers() {
    for (final r in _registeredCustom) {
      _ctrl.rendererRegistry.unregister(r);
    }
    _registeredCustom = const [];
  }

  void _syncCustomRenderers(List<DiagramElementRenderer>? next) {
    _clearCustomRenderers();
    if (next == null || next.isEmpty) return;
    for (final r in next) {
      _ctrl.rendererRegistry.register(r);
    }
    _registeredCustom = List<DiagramElementRenderer>.of(next);
  }

  bool _hasSource(CoimWorkflowEditor w) =>
      w._isBlank ||
      w.document != null ||
      w.json != null ||
      w.assetPath != null ||
      w.bytes != null ||
      w.file != null;

  bool _sourceChanged(CoimWorkflowEditor a, CoimWorkflowEditor b) =>
      a._isBlank != b._isBlank ||
      a.initialName != b.initialName ||
      a.document != b.document ||
      a.json != b.json ||
      a.assetPath != b.assetPath ||
      a.assetBundle != b.assetBundle ||
      !identical(a.bytes, b.bytes) ||
      a.file?.path != b.file?.path;

  void _loadSource({bool initial = false}) {
    final gen = ++_loadGen;
    _error = null;
    _cancelPendingPortConnection(rebuild: false);

    if (widget._isBlank) {
      _loading = false;
      _ctrl.createBlankWorkflow(name: widget.initialName);
      return;
    }
    if (widget.document != null) {
      _loading = false;
      try {
        _ctrl.importDocument(widget.document!);
      } catch (e, st) {
        _handleError(e, st, initial: initial);
      }
      return;
    }
    if (widget.json != null) {
      _loading = false;
      try {
        _ctrl.importJson(widget.json!);
      } catch (e, st) {
        _handleError(e, st, initial: initial);
      }
      return;
    }
    if (widget.bytes != null) {
      _loading = false;
      try {
        _ctrl.importBytes(widget.bytes!);
      } catch (e, st) {
        _handleError(e, st, initial: initial);
      }
      return;
    }
    if (widget.assetPath != null) {
      _loading = true;
      final bundle = widget.assetBundle ?? rootBundle;
      bundle
          .loadString(widget.assetPath!)
          .then((src) {
            if (!mounted || gen != _loadGen) return;
            _ctrl.importJson(src);
            if (!mounted || gen != _loadGen) return;
            setState(() {
              _loading = false;
              _error = null;
            });
          })
          .catchError((Object e, StackTrace st) {
            if (!mounted || gen != _loadGen) return;
            _handleError(e, st, initial: false);
          });
      return;
    }
    if (widget.file != null) {
      _loading = true;
      _ctrl
          .importFile(widget.file!)
          .then((_) {
            if (!mounted || gen != _loadGen) return;
            setState(() {
              _loading = false;
              _error = null;
            });
          })
          .catchError((Object e, StackTrace st) {
            if (!mounted || gen != _loadGen) return;
            _handleError(e, st, initial: false);
          });
      return;
    }
    _loading = false;
  }

  void _handleError(Object e, StackTrace st, {required bool initial}) {
    _error = e;
    _loading = false;
    widget.onError?.call(e, st);
    if (!initial && mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant CoimWorkflowEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _detachController();
      _attachController();
      _syncCustomRenderers(widget.customRenderers);
      if (_hasSource(widget)) {
        _loadSource();
      } else {
        setState(() {
          _loading = false;
          _error = null;
        });
      }
      return;
    }
    if (widget.theme != null && oldWidget.theme != widget.theme) {
      _ctrl.updateTheme(widget.theme!);
    }
    if (oldWidget.readOnly != widget.readOnly) {
      _ctrl.readOnly = widget.readOnly;
      if (widget.readOnly) {
        _connectPortsMode = false;
        _cancelPendingPortConnection();
      }
    }
    if (oldWidget.customRenderers != widget.customRenderers) {
      _syncCustomRenderers(widget.customRenderers);
      _ctrl.scene.renderCache.clear();
      _ctrl.scene.rebuildScene();
    }
    if (_sourceChanged(oldWidget, widget)) {
      _loadSource();
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _loadGen++;
    _detachController();
    super.dispose();
  }

  void _showSnack(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  void _cancelPendingPortConnection({bool rebuild = true}) {
    final hadPending = _pendingSrcNodeId != null || _pendingSrcPortId != null;
    _pendingSrcNodeId = null;
    _pendingSrcPortId = null;
    if (rebuild && hadPending) {
      _ctrl.clearPortHighlight();
    } else if (!rebuild && hadPending) {
      _ctrl.clearPortHighlight(notify: false);
    }
    if (mounted && rebuild) setState(() {});
  }

  void _startPendingPortConnection(String nodeId, String portId) {
    final doc = _ctrl.document;
    if (doc == null) return;
    final compatible = <String>{};
    final incompatible = <String>{};
    for (final n in doc.nodes) {
      final def = _ctrl.catalog.get(n.definitionId);
      if (def == null) continue;
      for (final p in def.inputPorts) {
        final key = WorkflowPortGeometry.portKey(n.id, p.id);
        final err = _ctrl.modeler.workflowRules.compatibilityError(
          nodeId,
          portId,
          n.id,
          p.id,
        );
        if (err == null) {
          compatible.add(key);
        } else {
          incompatible.add(key);
        }
      }
    }
    setState(() {
      _pendingSrcNodeId = nodeId;
      _pendingSrcPortId = portId;
    });
    _ctrl.updatePortHighlight(
      pendingSourceNodeId: nodeId,
      pendingSourcePortId: portId,
      compatibleTargetPorts: compatible,
      incompatibleTargetPorts: incompatible,
    );
  }

  void _handleElementTapWithPosition(DiagramElement el, Offset diagramPos) {
    if (_ctrl.readOnly) return;
    final doc = _ctrl.document;
    if (doc == null || el.businessObject is! WorkflowNode) {
      if (_pendingSrcNodeId != null && !_connectPortsMode) {
        _cancelPendingPortConnection();
      }
      return;
    }

    final hitRadius = _connectPortsMode ? 24.0 : 14.0;
    final hit = WorkflowPortGeometry.hitTestPort(
      doc,
      _ctrl.catalog,
      el.id,
      diagramPos.dx,
      diagramPos.dy,
      hitRadius: hitRadius,
    );

    if (_pendingSrcNodeId != null && _pendingSrcPortId != null) {
      if (hit == null) {
        if (_connectPortsMode) {
          // Smartphone convenience: tapping a node body with a single input port connects it.
          final targetDef = _ctrl.catalog.get(
            (el.businessObject! as WorkflowNode).definitionId,
          );
          if (targetDef != null && targetDef.inputPorts.length == 1) {
            _tryCompletePortConnection(el.id, targetDef.inputPorts.first.id);
            return;
          }
        }
        _cancelPendingPortConnection();
        return;
      }

      if (hit.nodeId == _pendingSrcNodeId && hit.portId == _pendingSrcPortId) {
        _cancelPendingPortConnection();
        return;
      }

      if (hit.port.direction == WorkflowPortDirection.output) {
        _startPendingPortConnection(hit.nodeId, hit.portId);
        return;
      }

      _tryCompletePortConnection(hit.nodeId, hit.portId);
      return;
    }

    if (hit != null) {
      if (hit.port.direction == WorkflowPortDirection.output) {
        _startPendingPortConnection(hit.nodeId, hit.portId);
      } else if (_connectPortsMode) {
        _showSnack('Tap an output port first to start connecting.');
      }
    } else if (_connectPortsMode) {
      final def = _ctrl.catalog.get(
        (el.businessObject! as WorkflowNode).definitionId,
      );
      if (def != null && def.outputPorts.length == 1) {
        _startPendingPortConnection(el.id, def.outputPorts.first.id);
      }
    }
  }

  void _tryCompletePortConnection(String targetNodeId, String targetPortId) {
    final srcNodeId = _pendingSrcNodeId;
    final srcPortId = _pendingSrcPortId;
    if (srcNodeId == null || srcPortId == null) return;
    final err = _ctrl.modeler.workflowRules.compatibilityError(
      srcNodeId,
      srcPortId,
      targetNodeId,
      targetPortId,
    );
    if (err != null) {
      _showSnack(err);
      return;
    }
    _ctrl.modeling.connect(srcNodeId, srcPortId, targetNodeId, targetPortId);
    _cancelPendingPortConnection();
  }

  (WorkflowPortDefinition, WorkflowPortDefinition)? _findCompatiblePair(
    String srcNodeId,
    String tgtNodeId,
  ) {
    final doc = _ctrl.document;
    if (doc == null) return null;
    final src = doc.nodeById(srcNodeId);
    final tgt = doc.nodeById(tgtNodeId);
    if (src == null || tgt == null) return null;
    final sd = _ctrl.catalog.get(src.definitionId);
    final td = _ctrl.catalog.get(tgt.definitionId);
    if (sd == null || td == null) return null;
    for (final sp in sd.outputPorts) {
      for (final tp in td.inputPorts) {
        if (_ctrl.modeler.workflowRules.canConnect(
          srcNodeId,
          sp.id,
          tgtNodeId,
          tp.id,
        )) {
          return (sp, tp);
        }
      }
    }
    return null;
  }

  KeyEventResult _handleCustomKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape &&
        (_pendingSrcNodeId != null || _connectPortsMode)) {
      _connectPortsMode = false;
      _cancelPendingPortConnection();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  List<PopupMenuEntry<String>> _buildCategorizedCatalogItems() {
    final grouped = <String, List<WorkflowNodeDefinition>>{};
    for (final def in _ctrl.catalog.all) {
      grouped.putIfAbsent(def.category, () => []).add(def);
    }
    final categories = grouped.keys.toList()
      ..sort((a, b) {
        final ia = _categoryOrder.indexOf(a);
        final ib = _categoryOrder.indexOf(b);
        if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
        if (ia >= 0) return -1;
        if (ib >= 0) return 1;
        return a.compareTo(b);
      });

    final entries = <PopupMenuEntry<String>>[];
    for (var i = 0; i < categories.length; i++) {
      final cat = categories[i];
      if (i > 0) entries.add(const PopupMenuDivider());
      entries.add(
        PopupMenuItem<String>(
          enabled: false,
          height: 28,
          child: Text(
            cat.toUpperCase(),
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ),
      );
      for (final def in grouped[cat]!) {
        entries.add(
          PopupMenuItem<String>(
            value: def.id,
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _parseHex(def.colorHex),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(def.displayName)),
                Text(
                  '${def.inputPorts.length}→${def.outputPorts.length}',
                  style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        );
      }
    }
    return entries;
  }

  Widget _buildToolbar(BuildContext context, bool isPhone) {
    if (widget.toolbarBuilder != null) {
      return widget.toolbarBuilder!(context, _ctrl);
    }
    return Material(
      elevation: 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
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
                        PopupMenuButton<String>(
                          tooltip: 'Add Node',
                          onSelected: (defId) {
                            final created = _ctrl.modeling.createNodeFromCatalog(defId);
                            if (created != null) {
                              _ctrl.selectElement(created.id);
                            }
                          },
                          itemBuilder: (_) => _buildCategorizedCatalogItems(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Theme.of(context).colorScheme.outlineVariant,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add, size: 16),
                                SizedBox(width: 4),
                                Text('Add Node', style: TextStyle(fontSize: 12)),
                                Icon(Icons.arrow_drop_down, size: 16),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton.icon(
                          onPressed: () {
                            final count = (_ctrl.document?.groups.length ?? 0) + 1;
                            final g = _ctrl.modeling.createGroup(name: 'Group $count');
                            _ctrl.selectElement(g.id);
                          },
                          icon: const Icon(Icons.workspaces_outline, size: 15),
                          label: const Text('Group', style: TextStyle(fontSize: 12)),
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          avatar: const Icon(Icons.cable, size: 15),
                          label: const Text(
                            'Connect Ports',
                            style: TextStyle(fontSize: 12),
                          ),
                          selected: _connectPortsMode,
                          onSelected: (selected) {
                            setState(() {
                              _connectPortsMode = selected;
                            });
                            if (!selected) {
                              _cancelPendingPortConnection();
                            }
                          },
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Auto layout',
                          icon: const Icon(Icons.auto_fix_high, size: 18),
                          onPressed: _ctrl.runAutoLayout,
                        ),
                      ],
                      IconButton(
                        tooltip: 'Zoom out',
                        icon: const Icon(Icons.remove, size: 18),
                        onPressed: _ctrl.zoomOut,
                      ),
                      IconButton(
                        tooltip: 'Fit view',
                        icon: const Icon(Icons.fit_screen, size: 18),
                        onPressed: _ctrl.zoomToFit,
                      ),
                      IconButton(
                        tooltip: 'Zoom in',
                        icon: const Icon(Icons.add, size: 18),
                        onPressed: _ctrl.zoomIn,
                      ),
                    ],
                  ),
                ),
              ),
              if (isPhone)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: IconButton(
                    tooltip: 'Inspector',
                    icon: const Icon(Icons.tune, size: 18),
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => FractionallySizedBox(
                        heightFactor: 0.72,
                        child: AnimatedBuilder(
                          animation: Listenable.merge([
                            _ctrl,
                            _ctrl.interaction,
                            _ctrl.viewport,
                          ]),
                          builder: (ctx, _) => _buildInspector(ctx),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (_pendingSrcNodeId != null && _pendingSrcPortId != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              color: const Color(0x1A2563EB),
              child: Row(
                children: [
                  const Icon(Icons.link, size: 15, color: Color(0xFF2563EB)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _pendingBannerText(),
                      style: const TextStyle(fontSize: 11.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: _cancelPendingPortConnection,
                    child: const Text('Cancel', style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _pendingBannerText() {
    final doc = _ctrl.document;
    final n = _pendingSrcNodeId != null ? doc?.nodeById(_pendingSrcNodeId!) : null;
    final p = n != null && _pendingSrcPortId != null
        ? _ctrl.catalog.get(n.definitionId)?.portById(_pendingSrcPortId!)
        : null;
    final portLabel = p != null ? '${p.name} (${p.dataType})' : (_pendingSrcPortId ?? '');
    return 'Connecting from "${n?.title ?? _pendingSrcNodeId}" · $portLabel — tap a compatible input port';
  }

  Widget _buildInspector(BuildContext context) {
    if (widget.inspectorBuilder != null) {
      return widget.inspectorBuilder!(context, _ctrl);
    }
    return _WorkflowInspectorPanel(
      controller: _ctrl,
      onConnectRequest: (srcNode, srcPort, tgtNode, tgtPort) {
        final err = _ctrl.modeler.workflowRules.compatibilityError(
          srcNode,
          srcPort,
          tgtNode,
          tgtPort,
        );
        if (err != null) {
          _showSnack(err);
          return;
        }
        _ctrl.modeling.connect(srcNode, srcPort, tgtNode, tgtPort);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return widget.errorBuilder?.call(context, _error!) ??
          Center(child: Text('Failed to load workflow: $_error'));
    }
    if (!_ctrl.hasDocument) {
      return widget.emptyBuilder?.call(context) ??
          const Center(child: Text('No workflow loaded.'));
    }

    final theme = widget.theme ?? _ctrl.theme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isPhone = constraints.maxWidth < 680;
        return AnimatedBuilder(
          animation: Listenable.merge([_ctrl, _ctrl.interaction, _ctrl.viewport]),
          builder: (context, _) => Column(
            children: [
              _buildToolbar(context, isPhone),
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
                        enableClipboardShortcuts: false,
                        labelResolver: HeadlessWorkflowViewer.resolveLabel,
                        directEditInitialText:
                            HeadlessWorkflowViewer.resolveLabel,
                        onCommitDirectEdit: (el, next) {
                          if (_ctrl.readOnly) return;
                          final bo = el.businessObject;
                          if (bo is WorkflowNode) {
                            _ctrl.modeling.renameNode(bo.id, next);
                          } else if (bo is WorkflowGroup) {
                            _ctrl.modeling.updateGroup(bo.id, name: next);
                          } else if (bo is WorkflowEdge) {
                            _ctrl.modeling.updateEdge(bo.id, label: next);
                          }
                        },
                        onElementTap: widget.onElementTap,
                        onElementTapWithPosition: _handleElementTapWithPosition,
                        onDeleteElements: (els) {
                          if (_ctrl.readOnly) return;
                          for (final el in els) {
                            _ctrl.modeling.deleteElement(el.id);
                          }
                        },
                        canConnectPredicate: (src, tgt) =>
                            !_ctrl.readOnly &&
                            _findCompatiblePair(src.id, tgt.id) != null,
                        onConnectElements: (src, tgt) {
                          if (_ctrl.readOnly) return;
                          final pair = _findCompatiblePair(src.id, tgt.id);
                          if (pair == null) {
                            _showSnack(
                              'No compatible ports available between those nodes.',
                            );
                            return;
                          }
                          _ctrl.modeling.connect(
                            src.id,
                            pair.$1.id,
                            tgt.id,
                            pair.$2.id,
                          );
                        },
                        onCustomKeyEvent: _handleCustomKeyEvent,
                        foregroundPainter: widget.canvasForegroundPainter,
                        overlayBuilder: widget.canvasOverlayBuilder,
                      ),
                    ),
                    if (!isPhone)
                      SizedBox(width: 310, child: _buildInspector(context)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Color _parseHex(String hex) {
  final h = hex.replaceFirst('#', '');
  final val = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return Color(val ?? 0xFF2563EB);
}

Color _portTypeColor(String dataType) => switch (dataType.toLowerCase()) {
  'json' => const Color(0xFF059669),
  'number' => const Color(0xFFD97706),
  'boolean' => const Color(0xFF7C3AED),
  'string' => const Color(0xFF2563EB),
  _ => const Color(0xFF64748B),
};

class _WorkflowInspectorPanel extends StatefulWidget {
  const _WorkflowInspectorPanel({
    required this.controller,
    required this.onConnectRequest,
  });

  final CoimWorkflowController controller;
  final void Function(
    String sourceNodeId,
    String sourcePortId,
    String targetNodeId,
    String targetPortId,
  )
  onConnectRequest;

  @override
  State<_WorkflowInspectorPanel> createState() =>
      _WorkflowInspectorPanelState();
}

class _WorkflowInspectorPanelState extends State<_WorkflowInspectorPanel> {
  final Map<String, TextEditingController> _textCtrls = {};
  final Map<String, FocusNode> _focusNodes = {};
  final TextEditingController _newVarName = TextEditingController();
  final TextEditingController _newVarDefault = TextEditingController();
  String _newVarType = 'string';
  String? _newVarError;

  static const List<String> _varTypes = <String>[
    'string',
    'number',
    'boolean',
    'json',
    'any',
  ];

  @override
  void dispose() {
    for (final c in _textCtrls.values) {
      c.dispose();
    }
    for (final f in _focusNodes.values) {
      f.dispose();
    }
    _newVarName.dispose();
    _newVarDefault.dispose();
    super.dispose();
  }

  TextEditingController _controllerFor(String key, String value) {
    final fn = _focusNodes.putIfAbsent(key, FocusNode.new);
    final existing = _textCtrls[key];
    if (existing == null) {
      return _textCtrls[key] = TextEditingController(text: value);
    }
    if (!fn.hasFocus && existing.text != value) {
      existing.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }
    return existing;
  }

  FocusNode _focusFor(String key) => _focusNodes.putIfAbsent(key, FocusNode.new);

  void _pruneControllers(Set<String> activeKeys) {
    final stale = _textCtrls.keys.where((k) => !activeKeys.contains(k)).toList();
    for (final k in stale) {
      final fn = _focusNodes[k];
      if (fn != null && fn.hasFocus) continue;
      _textCtrls.remove(k)?.dispose();
      _focusNodes.remove(k)?.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final issues = widget.controller.validate();
    final activeKeys = <String>{};
    final content = Material(
      elevation: 1,
      child: DefaultTabController(
        length: 3,
        child: Column(
          children: [
            TabBar(
              labelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              tabs: [
                const Tab(text: 'Node'),
                const Tab(text: 'Variables'),
                Tab(text: 'Lint (${issues.length})'),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                children: [
                  _buildNodeTab(context, activeKeys),
                  _buildVariablesTab(context),
                  _buildLintTab(context, issues),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    _pruneControllers(activeKeys);
    return content;
  }

  Widget _buildNodeTab(BuildContext context, Set<String> activeKeys) {
    final ctrl = widget.controller;
    final doc = ctrl.document;
    final bo = ctrl.primarySelection?.businessObject;
    final readOnly = ctrl.readOnly;

    if (bo is WorkflowGroup && doc != null) {
      final nameKey = 'group:${bo.id}:name';
      activeKeys.add(nameKey);
      final nameCtrl = _controllerFor(nameKey, bo.name);
      final members = doc.nodes.where((n) => n.groupId == bo.id).toList();
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Group Inspector',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (!readOnly)
                IconButton(
                  tooltip: 'Delete group',
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () => ctrl.modeling.deleteElement(bo.id),
                ),
            ],
          ),
          const Divider(height: 16),
          TextFormField(
            key: ValueKey(nameKey),
            controller: nameCtrl,
            focusNode: _focusFor(nameKey),
            readOnly: readOnly,
            decoration: const InputDecoration(
              labelText: 'Group Name',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (v) => ctrl.modeling.updateGroup(bo.id, name: v),
          ),
          const SizedBox(height: 12),
          Text(
            'Members (${members.length})',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          if (members.isEmpty)
            const Text(
              'No nodes assigned to this group.',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            )
          else
            for (final m in members)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(m.title, style: const TextStyle(fontSize: 12.5)),
                subtitle: Text(
                  m.definitionId,
                  style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace'),
                ),
                onTap: () => ctrl.focusElement(m.id),
              ),
        ],
      );
    }

    if (bo is WorkflowEdge && doc != null) {
      final labelKey = 'edge:${bo.id}:label';
      final condKey = 'edge:${bo.id}:condition';
      activeKeys
        ..add(labelKey)
        ..add(condKey);
      final labelCtrl = _controllerFor(labelKey, bo.label);
      final condCtrl = _controllerFor(condKey, bo.condition ?? '');
      final srcNode = doc.nodeById(bo.sourceNodeId);
      final tgtNode = doc.nodeById(bo.targetNodeId);
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Edge Inspector',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (!readOnly)
                IconButton(
                  tooltip: 'Disconnect edge',
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () => ctrl.modeling.deleteElement(bo.id),
                ),
            ],
          ),
          const Divider(height: 16),
          Text(
            '${srcNode?.title ?? bo.sourceNodeId}.${bo.sourcePortId} → '
            '${tgtNode?.title ?? bo.targetNodeId}.${bo.targetPortId}',
            style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: ValueKey(labelKey),
            controller: labelCtrl,
            focusNode: _focusFor(labelKey),
            readOnly: readOnly,
            decoration: const InputDecoration(
              labelText: 'Label',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (v) => ctrl.modeling.updateEdge(bo.id, label: v),
          ),
          const SizedBox(height: 10),
          TextFormField(
            key: ValueKey(condKey),
            controller: condCtrl,
            focusNode: _focusFor(condKey),
            readOnly: readOnly,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
            decoration: const InputDecoration(
              labelText: 'Condition',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (v) => ctrl.modeling.updateEdge(
              bo.id,
              condition: v,
              clearCondition: v.trim().isEmpty,
            ),
          ),
        ],
      );
    }

    if (bo is! WorkflowNode || doc == null) {
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text('Node Inspector', style: Theme.of(context).textTheme.titleSmall),
          const Divider(height: 16),
          const Text(
            'Select a workflow node, edge, or group to edit its properties.',
            style: TextStyle(fontSize: 12.5),
          ),
        ],
      );
    }

    final def = ctrl.catalog.get(bo.definitionId);
    final titleKey = 'node:${bo.id}:title';
    activeKeys.add(titleKey);
    final titleCtrl = _controllerFor(titleKey, bo.title);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Node Inspector',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            if (!readOnly)
              IconButton(
                tooltip: 'Delete node',
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () => ctrl.modeling.deleteElement(bo.id),
              ),
          ],
        ),
        const Divider(height: 14),
        TextFormField(
          key: ValueKey(titleKey),
          controller: titleCtrl,
          focusNode: _focusFor(titleKey),
          readOnly: readOnly,
          decoration: const InputDecoration(
            labelText: 'Title',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => ctrl.modeling.renameNode(bo.id, v),
        ),
        const SizedBox(height: 6),
        Text(
          'Type: ${bo.definitionId}',
          style: const TextStyle(
            fontSize: 10.5,
            fontFamily: 'monospace',
            color: Color(0xFF64748B),
          ),
        ),
        if (doc.groups.isNotEmpty) ...[
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            key: ValueKey('groupAssign::${bo.id}::${bo.groupId}'),
            initialValue: doc.groups.any((g) => g.id == bo.groupId)
                ? bo.groupId
                : null,
            decoration: const InputDecoration(
              labelText: 'Group',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('None')),
              for (final g in doc.groups)
                DropdownMenuItem<String?>(value: g.id, child: Text(g.name)),
            ],
            onChanged: readOnly
                ? null
                : (v) => ctrl.modeling.assignNodeToGroup(bo.id, v),
          ),
        ],
        const SizedBox(height: 12),
        if ((def?.properties ?? const <WorkflowPropertyField>[]).isNotEmpty) ...[
          Text('Properties', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          for (final f in def!.properties)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildPropertyField(context, doc, bo, f, activeKeys),
            ),
        ],
        const Divider(height: 18),
        Text(
          'Ports & Connections',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        if (def == null || def.ports.isEmpty)
          const Text(
            'No ports declared for this node type.',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          )
        else ...[
          for (final p in def.inputPorts)
            _buildPortCard(context, doc, bo, p),
          for (final p in def.outputPorts)
            _buildPortCard(context, doc, bo, p),
        ],
      ],
    );
  }

  Widget _buildPropertyField(
    BuildContext context,
    WorkflowDocument doc,
    WorkflowNode node,
    WorkflowPropertyField f,
    Set<String> activeKeys,
  ) {
    final ctrl = widget.controller;
    final readOnly = ctrl.readOnly;
    final key = 'prop:${node.id}:${f.key}';
    final rawVal = node.properties[f.key];

    switch (f.kind) {
      case WorkflowFieldKind.boolean:
        final checked = rawVal == true;
        return SwitchListTile(
          key: ValueKey(key),
          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
          dense: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          title: Text(f.label, style: const TextStyle(fontSize: 13)),
          value: checked,
          onChanged: readOnly
              ? null
              : (v) => ctrl.modeling.setProperty(node.id, f.key, v),
        );

      case WorkflowFieldKind.select:
        final opts = <String>[
          ...f.options,
          if (rawVal is String && !f.options.contains(rawVal)) rawVal,
        ];
        final current = rawVal is String ? rawVal : opts.firstOrNull;
        return DropdownButtonFormField<String>(
          key: ValueKey('$key::$current'),
          initialValue: current,
          decoration: InputDecoration(
            labelText: f.label,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          items: [
            for (final o in opts) DropdownMenuItem(value: o, child: Text(o)),
          ],
          onChanged: readOnly
              ? null
              : (v) => ctrl.modeling.setProperty(node.id, f.key, v),
        );

      case WorkflowFieldKind.number:
        activeKeys.add(key);
        final tc = _controllerFor(key, rawVal == null ? '' : '$rawVal');
        final txt = tc.text.trim();
        final invalid = txt.isNotEmpty && num.tryParse(txt) == null;
        return TextFormField(
          key: ValueKey(key),
          controller: tc,
          focusNode: _focusFor(key),
          readOnly: readOnly,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: InputDecoration(
            labelText: f.label,
            border: const OutlineInputBorder(),
            isDense: true,
            errorText: invalid ? 'Enter a valid number' : null,
          ),
          onChanged: (v) {
            final t = v.trim();
            if (t.isEmpty) {
              ctrl.modeling.setProperty(node.id, f.key, null);
            } else {
              final parsed = num.tryParse(t);
              if (parsed != null) {
                ctrl.modeling.setProperty(node.id, f.key, parsed);
              }
            }
          },
        );

      case WorkflowFieldKind.json:
        activeKeys.add(key);
        final initialText = rawVal == null
            ? ''
            : (rawVal is String ? rawVal : jsonEncode(rawVal));
        final tc = _controllerFor(key, initialText);
        String? jsonError;
        final trimmed = tc.text.trim();
        if (trimmed.isNotEmpty) {
          try {
            jsonDecode(trimmed);
          } catch (_) {
            jsonError = 'Invalid JSON syntax';
          }
        }
        return TextFormField(
          key: ValueKey(key),
          controller: tc,
          focusNode: _focusFor(key),
          readOnly: readOnly,
          minLines: 2,
          maxLines: 6,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          decoration: InputDecoration(
            labelText: f.label,
            border: const OutlineInputBorder(),
            isDense: true,
            errorText: jsonError,
          ),
          onChanged: (v) => ctrl.modeling.setProperty(node.id, f.key, v),
        );

      case WorkflowFieldKind.expression:
        activeKeys.add(key);
        final tc = _controllerFor(key, rawVal == null ? '' : '$rawVal');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              key: ValueKey(key),
              controller: tc,
              focusNode: _focusFor(key),
              readOnly: readOnly,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: InputDecoration(
                labelText: f.label,
                border: const OutlineInputBorder(),
                isDense: true,
                hintText: '{{variable}}',
              ),
              onChanged: (v) => ctrl.modeling.setProperty(node.id, f.key, v),
            ),
            if (!readOnly && doc.variables.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final v in doc.variables)
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        '{{${v.name}}}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontFamily: 'monospace',
                        ),
                      ),
                      onPressed: () {
                        final token = '{{${v.name}}}';
                        final cur = tc.text;
                        final sel = tc.selection;
                        final start = sel.isValid && sel.start >= 0
                            ? sel.start
                            : cur.length;
                        final end = sel.isValid && sel.end >= 0
                            ? sel.end
                            : cur.length;
                        final next = cur.replaceRange(start, end, token);
                        tc.value = TextEditingValue(
                          text: next,
                          selection: TextSelection.collapsed(
                            offset: start + token.length,
                          ),
                        );
                        ctrl.modeling.setProperty(node.id, f.key, next);
                      },
                    ),
                ],
              ),
            ],
          ],
        );

      case WorkflowFieldKind.string:
        activeKeys.add(key);
        final tc = _controllerFor(key, rawVal == null ? '' : '$rawVal');
        return TextFormField(
          key: ValueKey(key),
          controller: tc,
          focusNode: _focusFor(key),
          readOnly: readOnly,
          decoration: InputDecoration(
            labelText: f.label,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => ctrl.modeling.setProperty(node.id, f.key, v),
        );
    }
  }

  Widget _buildPortCard(
    BuildContext context,
    WorkflowDocument doc,
    WorkflowNode node,
    WorkflowPortDefinition port,
  ) {
    final ctrl = widget.controller;
    final isOutput = port.direction == WorkflowPortDirection.output;
    final edges = doc.edges
        .where(
          (e) => isOutput
              ? (e.sourceNodeId == node.id && e.sourcePortId == port.id)
              : (e.targetNodeId == node.id && e.targetPortId == port.id),
        )
        .toList(growable: false);

    final compatibleTargets = <(WorkflowNode, WorkflowPortDefinition)>[];
    if (isOutput && !ctrl.readOnly) {
      for (final other in doc.nodes) {
        final otherDef = ctrl.catalog.get(other.definitionId);
        if (otherDef == null) continue;
        for (final tp in otherDef.inputPorts) {
          if (ctrl.modeler.workflowRules.canConnect(
            node.id,
            port.id,
            other.id,
            tp.id,
          )) {
            compatibleTargets.add((other, tp));
          }
        }
      }
    }

    final typeColor = _portTypeColor(port.dataType);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOutput ? Icons.logout : Icons.login,
                size: 13,
                color: typeColor,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${isOutput ? "OUT" : "IN"} · ${port.name}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  port.dataType,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: typeColor,
                  ),
                ),
              ),
            ],
          ),
          if (!port.multiple || port.required)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                [
                  if (port.required) 'required',
                  if (!port.multiple) 'single connection',
                ].join(' · '),
                style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
              ),
            ),
          for (final e in edges)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isOutput
                          ? '→ ${doc.nodeById(e.targetNodeId)?.title ?? e.targetNodeId}.${e.targetPortId}'
                          : '← ${doc.nodeById(e.sourceNodeId)?.title ?? e.sourceNodeId}.${e.sourcePortId}',
                      style: const TextStyle(fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!ctrl.readOnly)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 26,
                        minHeight: 26,
                      ),
                      padding: EdgeInsets.zero,
                      tooltip: 'Disconnect',
                      icon: const Icon(Icons.link_off, size: 15),
                      onPressed: () => ctrl.modeling.deleteElement(e.id),
                    ),
                ],
              ),
            ),
          if (isOutput && !ctrl.readOnly)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: PopupMenuButton<String>(
                tooltip: 'Connect to compatible port',
                enabled: compatibleTargets.isNotEmpty,
                onSelected: (value) {
                  final sep = value.indexOf('::');
                  if (sep < 0) return;
                  widget.onConnectRequest(
                    node.id,
                    port.id,
                    value.substring(0, sep),
                    value.substring(sep + 2),
                  );
                },
                itemBuilder: (_) => [
                  for (final pair in compatibleTargets)
                    PopupMenuItem<String>(
                      value: WorkflowPortGeometry.portKey(pair.$1.id, pair.$2.id),
                      child: Text(
                        '${pair.$1.title} · ${pair.$2.name} (${pair.$2.dataType})',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_link,
                      size: 14,
                      color: compatibleTargets.isNotEmpty
                          ? const Color(0xFF2563EB)
                          : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        compatibleTargets.isNotEmpty
                            ? 'Connect to compatible port...'
                            : 'No compatible target ports',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: compatibleTargets.isNotEmpty
                              ? const Color(0xFF2563EB)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVariablesTab(BuildContext context) {
    final ctrl = widget.controller;
    final doc = ctrl.document;
    final readOnly = ctrl.readOnly;
    final vars = doc?.variables ?? const <WorkflowVariable>[];

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          'Variables (${vars.length})',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        if (!readOnly) ...[
          TextField(
            controller: _newVarName,
            decoration: InputDecoration(
              labelText: 'Name',
              hintText: 'apiKey',
              border: const OutlineInputBorder(),
              isDense: true,
              errorText: _newVarError,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('newVarType::$_newVarType'),
                  isExpanded: true,
                  initialValue: _newVarType,
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final t in _varTypes)
                      DropdownMenuItem(
                        value: t,
                        child: Text(t, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _newVarType = v);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: _newVarDefault,
                  decoration: const InputDecoration(
                    labelText: 'Default',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              icon: const Icon(Icons.add, size: 15),
              label: const Text('Add Variable'),
              onPressed: () {
                final name = _newVarName.text.trim();
                if (name.isEmpty) {
                  setState(() => _newVarError = 'Variable name required');
                  return;
                }
                if (vars.any((v) => v.name == name)) {
                  setState(() => _newVarError = 'Duplicate variable name');
                  return;
                }
                final defVal = _newVarDefault.text.trim();
                ctrl.modeling.addVariable(
                  WorkflowVariable(
                    name: name,
                    type: _newVarType,
                    defaultValue: defVal.isEmpty ? null : defVal,
                  ),
                );
                _newVarName.clear();
                _newVarDefault.clear();
                setState(() => _newVarError = null);
              },
            ),
          ),
          const Divider(height: 20),
        ],
        if (vars.isEmpty)
          const Text(
            'No workflow variables defined yet.',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          )
        else
          for (final v in vars)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                title: Text(
                  v.name,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
                subtitle: Text(
                  '${v.type}${v.defaultValue != null ? " = ${v.defaultValue}" : ""}',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: readOnly
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit variable',
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            onPressed: () => _showEditVariableDialog(context, v),
                          ),
                          IconButton(
                            tooltip: 'Remove variable',
                            icon: const Icon(Icons.delete_outline, size: 16),
                            onPressed: () => ctrl.modeling.removeVariable(v.name),
                          ),
                        ],
                      ),
              ),
            ),
      ],
    );
  }

  Future<void> _showEditVariableDialog(
    BuildContext context,
    WorkflowVariable variable,
  ) async {
    final nameCtrl = TextEditingController(text: variable.name);
    final defaultCtrl = TextEditingController(
      text: variable.defaultValue?.toString() ?? '',
    );
    var type = _varTypes.contains(variable.type) ? variable.type : 'string';
    try {
      final saved = await showDialog<WorkflowVariable>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: const Text('Edit Variable'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final t in _varTypes)
                      DropdownMenuItem(value: t, child: Text(t)),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => type = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: defaultCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Default Value',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final nextName = nameCtrl.text.trim();
                  if (nextName.isEmpty) return;
                  final defVal = defaultCtrl.text.trim();
                  Navigator.of(ctx).pop(
                    WorkflowVariable(
                      name: nextName,
                      type: type,
                      defaultValue: defVal.isEmpty ? null : defVal,
                    ),
                  );
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      );
      if (saved != null) {
        widget.controller.modeling.updateVariable(variable.name, saved);
      }
    } finally {
      nameCtrl.dispose();
      defaultCtrl.dispose();
    }
  }

  Widget _buildLintTab(
    BuildContext context,
    List<WorkflowValidationIssue> issues,
  ) {
    if (issues.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_outline, size: 18, color: Color(0xFF16A34A)),
              SizedBox(width: 6),
              Text('No validation issues.', style: TextStyle(fontSize: 12.5)),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(8),
      itemCount: issues.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final issue = issues[index];
        final isError = issue.severity == WorkflowIssueSeverity.error;
        final color = isError
            ? const Color(0xFFDC2626)
            : const Color(0xFFD97706);
        return ListTile(
          dense: true,
          leading: Icon(
            isError ? Icons.error_outline : Icons.warning_amber_rounded,
            color: color,
            size: 18,
          ),
          title: Text(issue.message, style: const TextStyle(fontSize: 12)),
          subtitle: Text(
            issue.ruleId,
            style: const TextStyle(fontSize: 10, fontFamily: 'monospace'),
          ),
          onTap: issue.elementId == null
              ? null
              : () => widget.controller.focusElement(issue.elementId!),
        );
      },
    );
  }
}
