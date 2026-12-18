import 'package:coim_collab_core/coim_collab_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_collab_canvas_bridge.dart';

/// Compact participant bar showing live collaborators, Follow Collaborator
/// toggle, connection/offline sync status, pending queue count, and role pill.
class CoimCollabParticipantBar extends StatelessWidget {
  const CoimCollabParticipantBar({
    super.key,
    required this.bridge,
    this.onToggleComments,
    this.onToggleHistory,
    this.onToggleOffline,
  });

  final CoimCollabCanvasBridge bridge;
  final VoidCallback? onToggleComments;
  final VoidCallback? onToggleHistory;
  final VoidCallback? onToggleOffline;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: bridge,
      builder: (context, _) {
        final s = bridge.session;
        final statusColor = switch (s.status) {
          CollabConnectionStatus.connected => Colors.green,
          CollabConnectionStatus.connecting ||
          CollabConnectionStatus.reconnecting => Colors.amber.shade700,
          CollabConnectionStatus.offline => Colors.orange.shade800,
          CollabConnectionStatus.error => Colors.red,
          CollabConnectionStatus.disconnected => Colors.grey,
        };
        final pending = s.offlineQueue.length;
        final openThreads = s.commentThreads.where((t) => !t.resolved).length;

        return Material(
          elevation: 2,
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              children: <Widget>[
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  pending > 0
                      ? '${s.status.name} (r${s.revision}, $pending queued)'
                      : '${s.status.name} • r${s.revision}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(
                    s.role.name.toUpperCase(),
                    style: const TextStyle(fontSize: 10),
                  ),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(width: 6),
                for (final p in s.remotePresences.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ActionChip(
                      avatar: CircleAvatar(
                        backgroundColor: parseCollabColor(p.colorHex),
                        child: Text(
                          p.displayName.isEmpty
                              ? '?'
                              : p.displayName[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      label: Text(
                        bridge.followingClientId == p.clientId
                            ? 'Following ${p.displayName}'
                            : p.displayName,
                        style: const TextStyle(fontSize: 11),
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => bridge.followCollaborator(
                        bridge.followingClientId == p.clientId
                            ? null
                            : p.clientId,
                      ),
                    ),
                  ),
                if (onToggleOffline != null)
                  IconButton(
                    tooltip: s.isOffline ? 'Reconnect' : 'Go offline',
                    icon: Icon(
                      s.isOffline ? Icons.cloud_off : Icons.cloud_done_outlined,
                      size: 18,
                    ),
                    onPressed: onToggleOffline,
                  ),
                if (onToggleComments != null)
                  IconButton(
                    tooltip: 'Comments ($openThreads open)',
                    icon: Badge(
                      isLabelVisible: openThreads > 0,
                      label: Text('$openThreads'),
                      child: const Icon(Icons.comment_outlined, size: 18),
                    ),
                    onPressed: onToggleComments,
                  ),
                if (onToggleHistory != null)
                  IconButton(
                    tooltip: 'Version history',
                    icon: const Icon(Icons.history, size: 18),
                    onPressed: onToggleHistory,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
