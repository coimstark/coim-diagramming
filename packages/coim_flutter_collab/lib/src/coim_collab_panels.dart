import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_collab_canvas_bridge.dart';

/// Builds element-anchored comment count badges positioned in screen space via
/// [DiagramViewportController] for use in `overlayBuilder`.
class CoimCollabCommentBadges extends StatelessWidget {
  const CoimCollabCommentBadges({
    super.key,
    required this.bridge,
    required this.viewport,
    required this.scene,
    this.onTapThread,
  });

  final CoimCollabCanvasBridge bridge;
  final DiagramViewportController viewport;
  final DiagramSceneController scene;
  final void Function(CollabCommentThread thread)? onTapThread;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[bridge, viewport, scene]),
      builder: (context, _) {
        final byElement = <String, List<CollabCommentThread>>{};
        for (final t in bridge.session.commentThreads) {
          if (t.resolved) continue;
          byElement
              .putIfAbsent(t.elementId, () => <CollabCommentThread>[])
              .add(t);
        }
        if (byElement.isEmpty) return const SizedBox.shrink();

        final reg = scene.diagramScene.elementRegistry;
        final pins = <Widget>[];
        for (final entry in byElement.entries) {
          final el = reg.get(entry.key);
          if (el == null) continue;
          final pos = viewport.diagramToScreen(
            DiagramPoint(el.bounds.right - 6, el.bounds.top - 8),
          );
          pins.add(
            Positioned(
              left: pos.dx,
              top: pos.dy,
              child: GestureDetector(
                onTap: () => onTapThread?.call(entry.value.first),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade700,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${entry.value.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        return Stack(children: pins);
      },
    );
  }
}

/// Sidebar or bottom-sheet panel listing element-anchored comment threads with
/// create, reply, and resolve controls.
class CoimCollabCommentsPanel extends StatefulWidget {
  const CoimCollabCommentsPanel({
    super.key,
    required this.bridge,
    this.activeElementId,
    this.onJumpToElement,
  });

  final CoimCollabCanvasBridge bridge;
  final String? activeElementId;
  final void Function(String elementId)? onJumpToElement;

  @override
  State<CoimCollabCommentsPanel> createState() =>
      _CoimCollabCommentsPanelState();
}

class _CoimCollabCommentsPanelState extends State<CoimCollabCommentsPanel> {
  final TextEditingController _inputCtrl = TextEditingController();

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.bridge,
      builder: (context, _) {
        final s = widget.bridge.session;
        final threads = s.commentThreads;
        final canComment = s.role.canComment;
        final selectedId =
            widget.activeElementId ??
            (widget.bridge.selection.selectedElements.isNotEmpty
                ? widget.bridge.selection.selectedElements.first.id
                : null);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                'Comments (${threads.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: threads.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No comments yet.'),
                      ),
                    )
                  : ListView.builder(
                      itemCount: threads.length,
                      itemBuilder: (ctx, i) {
                        final t = threads[i];
                        return Card(
                          margin: const EdgeInsets.all(8),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: InkWell(
                                        onTap: () => widget.onJumpToElement
                                            ?.call(t.elementId),
                                        child: Text(
                                          t.elementId.isEmpty
                                              ? 'Document'
                                              : t.elementId,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (canComment)
                                      TextButton(
                                        onPressed: () => s.resolveThread(
                                          t.threadId,
                                          !t.resolved,
                                        ),
                                        child: Text(
                                          t.resolved ? 'Reopen' : 'Resolve',
                                        ),
                                      ),
                                  ],
                                ),
                                for (final c in t.comments)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      '${c.authorName}: ${c.body}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        decoration: t.resolved
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (canComment)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        decoration: InputDecoration(
                          hintText: selectedId != null
                              ? 'Comment on $selectedId...'
                              : 'Add comment...',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      icon: const Icon(Icons.send, size: 16),
                      onPressed: () {
                        final text = _inputCtrl.text.trim();
                        if (text.isEmpty) return;
                        s.addComment(elementId: selectedId ?? '', body: text);
                        _inputCtrl.clear();
                      },
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Non-intrusive banner surfacing unresolved collaboration conflicts so
/// affected offline edits are never silently discarded.
class CoimCollabConflictBanner extends StatelessWidget {
  const CoimCollabConflictBanner({super.key, required this.bridge});

  final CoimCollabCanvasBridge bridge;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: bridge,
      builder: (context, _) {
        final conflicts = bridge.session.unresolvedConflicts;
        if (conflicts.isEmpty) return const SizedBox.shrink();
        return Material(
          color: Colors.amber.shade100,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.amber.shade900,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${conflicts.length} sync conflict(s): ${conflicts.first.message}',
                    style: TextStyle(
                      color: Colors.amber.shade900,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () => _showDialog(context, conflicts),
                  child: const Text('Review'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDialog(BuildContext context, List<CollabConflictRecord> conflicts) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Collaboration Conflicts'),
        content: SizedBox(
          width: 460,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: conflicts.length,
            itemBuilder: (_, i) {
              final c = conflicts[i];
              return ListTile(
                dense: true,
                title: Text(c.message),
                subtitle: Text('${c.reason.name} • op ${c.opId}'),
                trailing: Wrap(
                  spacing: 4,
                  children: <Widget>[
                    TextButton(
                      onPressed: () {
                        bridge.session.retryConflict(c);
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Retry'),
                    ),
                    TextButton(
                      onPressed: () {
                        bridge.session.dismissConflict(c.conflictId);
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Dismiss'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

/// Authoritative revision history drawer with owner-gated Restore action.
class CoimCollabHistoryDrawer extends StatelessWidget {
  const CoimCollabHistoryDrawer({super.key, required this.bridge});

  final CoimCollabCanvasBridge bridge;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: bridge,
      builder: (context, _) {
        final s = bridge.session;
        final entries = s.history.reversed.toList(growable: false);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: <Widget>[
                  Text(
                    'Version History',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Refresh history',
                    icon: const Icon(Icons.refresh, size: 18),
                    onPressed: s.fetchHistory,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: entries.isEmpty
                  ? const Center(child: Text('No revisions recorded yet.'))
                  : ListView.separated(
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final e = entries[i];
                        return ListTile(
                          dense: true,
                          title: Text('r${e.revision} • ${e.summary}'),
                          subtitle: Text(
                            '${e.userId} • ${e.timestampUtc.toIso8601String()}',
                          ),
                          trailing: s.role.canRestoreHistory && e.hasSnapshot
                              ? TextButton(
                                  onPressed: () =>
                                      s.restoreRevision(e.revision),
                                  child: const Text('Restore'),
                                )
                              : null,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
