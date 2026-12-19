import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_mindmapviewer/mindmapviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'coim_mindmap_controller.dart';

class CoimMindMapEditor extends StatefulWidget {
  const CoimMindMapEditor({super.key, required CoimMindMapController this.controller, this.theme, this.readOnly = false})
    : document = null;
  const CoimMindMapEditor.document(MindMapDocument this.document, {super.key, this.controller, this.theme, this.readOnly = false});

  final CoimMindMapController? controller;
  final MindMapDocument? document;
  final MindMapThemeData? theme;
  final bool readOnly;

  @override
  State<CoimMindMapEditor> createState() => _CoimMindMapEditorState();
}

class _CoimMindMapEditorState extends State<CoimMindMapEditor> {
  late CoimMindMapController _ctrl;
  bool _owns = false;

  @override
  void initState() {
    super.initState();
    _owns = widget.controller == null;
    _ctrl = widget.controller ?? CoimMindMapController(theme: widget.theme, readOnly: widget.readOnly);
    if (widget.document != null) _ctrl.importDocument(widget.document!);
  }

  @override
  void dispose() {
    if (_owns) _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme ?? _ctrl.theme;
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.tab): () {
          if (!_ctrl.readOnly) _ctrl.modeling.addChildTopic(_ctrl.selectedTopicId, title: 'Child');
        },
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (!_ctrl.readOnly) _ctrl.modeling.addSiblingTopic(_ctrl.selectedTopicId, title: 'Sibling');
        },
      },
      child: Focus(
        autofocus: true,
        child: AnimatedBuilder(
          animation: Listenable.merge([_ctrl, _ctrl.interaction, _ctrl.viewport]),
          builder: (context, _) {
            final doc = _ctrl.document;
            return Column(
              children: [
                Material(
                  elevation: 1,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        if (!_ctrl.readOnly) ...[
                          IconButton(icon: const Icon(Icons.undo, size: 18), onPressed: _ctrl.canUndo ? _ctrl.undo : null),
                          IconButton(icon: const Icon(Icons.redo, size: 18), onPressed: _ctrl.canRedo ? _ctrl.redo : null),
                          FilledButton.tonalIcon(
                            icon: const Icon(Icons.subdirectory_arrow_right, size: 16),
                            label: const Text('Child'),
                            onPressed: () => _ctrl.modeling.addChildTopic(_ctrl.selectedTopicId, title: 'Topic'),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Sibling'),
                            onPressed: () => _ctrl.modeling.addSiblingTopic(_ctrl.selectedTopicId, title: 'Topic'),
                          ),
                          const SizedBox(width: 6),
                        ],
                        IconButton(
                          tooltip: _ctrl.outlineMode ? 'Canvas View' : 'Outline View',
                          icon: Icon(_ctrl.outlineMode ? Icons.account_tree_outlined : Icons.format_list_bulleted, size: 18),
                          onPressed: () => _ctrl.outlineMode = !_ctrl.outlineMode,
                        ),
                        if (doc != null)
                          DropdownButton<MindMapLayoutMode>(
                            value: doc.layoutMode,
                            underline: const SizedBox.shrink(),
                            onChanged: _ctrl.readOnly ? null : (m) {
                              if (m != null) _ctrl.modeling.setLayoutMode(m);
                            },
                            items: [
                              for (final m in MindMapLayoutMode.values)
                                DropdownMenuItem(value: m, child: Text(m.name)),
                            ],
                          ),
                        IconButton(tooltip: 'Fit view', icon: const Icon(Icons.fit_screen, size: 18), onPressed: _ctrl.viewport.zoomToFit),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: _ctrl.outlineMode && doc != null
                      ? _OutlineView(controller: _ctrl, root: doc.root)
                      : DiagramCanvasWidget(
                          diagram: _ctrl.modeler.diagram,
                          viewportController: _ctrl.viewport,
                          sceneController: _ctrl.scene,
                          interactionController: _ctrl.interaction,
                          rendererRegistry: _ctrl.rendererRegistry,
                          overlayController: _ctrl.overlays,
                          theme: theme.diagramTheme,
                          readOnly: _ctrl.readOnly,
                          labelResolver: HeadlessMindMapViewer.resolveLabel,
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OutlineView extends StatelessWidget {
  const _OutlineView({required this.controller, required this.root});
  final CoimMindMapController controller;
  final MindMapTopic root;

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
    walk(root, 0);
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final (depth, topic) = rows[i];
        return ListTile(
          dense: true,
          contentPadding: EdgeInsets.only(left: 16.0 + depth * 22.0, right: 8),
          leading: topic.children.isEmpty
              ? const Icon(Icons.circle, size: 8)
              : IconButton(
                  icon: Icon(topic.collapsed ? Icons.chevron_right : Icons.expand_more, size: 18),
                  onPressed: () => controller.modeling.toggleCollapse(topic.id),
                ),
          title: Text(topic.title),
          trailing: controller.readOnly
              ? null
              : IconButton(
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () => controller.modeling.addChildTopic(topic.id, title: 'Subtopic'),
                ),
        );
      },
    );
  }
}
