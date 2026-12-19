import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_mindmap_core/coim_mindmap_core.dart';

final class MindMapCollabServerValidator implements CollabServerDomainValidator {
  const MindMapCollabServerValidator();

  @override
  String get domain => 'mindmap';

  @override
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  }) {
    String? rootId;
    final liveIds = <String>{};
    final parentMap = <String, String?>{};
    final relIds = <String>{};

    void loadFromDocument(MindMapDocument doc) {
      rootId = doc.root.id;
      liveIds.clear();
      parentMap.clear();
      relIds.clear();
      void walk(MindMapTopic t, String? parentId) {
        liveIds.add(t.id);
        parentMap[t.id] = parentId;
        for (final c in t.children) {
          walk(c, t.id);
        }
      }

      walk(doc.root, null);
      for (final rel in doc.relationships) {
        relIds.add(rel.id);
      }
    }

    void registerSubtreeProps(String id, String parentId, Map<String, Object?> props) {
      liveIds.add(id);
      parentMap[id] = parentId;
      final children = props['children'];
      if (children is List) {
        for (final raw in children) {
          if (raw is Map<Object?, Object?>) {
            final map = raw.map((k, v) => MapEntry<String, Object?>(k.toString(), v));
            final childId = map['id'] as String?;
            if (childId != null && childId.isNotEmpty) {
              registerSubtreeProps(childId, id, map);
            }
          }
        }
      }
    }

    void replayStateMutation(CollabMutation m) {
      switch (m) {
        case CreateElementMutation():
          registerSubtreeProps(m.elementId, m.parentId, m.properties);
        case DeleteElementMutation():
          if (m.elementId == rootId) return;
          if (relIds.remove(m.elementId)) return;
          final toRemove = <String>{m.elementId, ...m.cascadeChildIds};
          var expanded = true;
          while (expanded) {
            expanded = false;
            for (final entry in parentMap.entries) {
              if (!toRemove.contains(entry.key) &&
                  entry.value != null &&
                  toRemove.contains(entry.value)) {
                toRemove.add(entry.key);
                expanded = true;
              }
            }
          }
          for (final id in toRemove) {
            liveIds.remove(id);
            parentMap.remove(id);
          }
        case ReparentElementMutation():
          if (m.elementId != rootId) {
            parentMap[m.elementId] = m.newParentId;
          }
        case CreateConnectionMutation():
          relIds.add(m.connectionId);
        case DomainCustomMutation():
          if (m.action == 'documentReplace' && m.payload['json'] is String) {
            try {
              loadFromDocument(
                const MindMapJsonCodec().decode(m.payload['json']! as String),
              );
            } catch (_) {}
          }
        default:
          break;
      }
    }

    if (latestSnapshot != null) {
      try {
        loadFromDocument(
          const MindMapJsonCodec().decode(latestSnapshot.serializedDocument),
        );
      } catch (_) {}
    }

    final snapRev = latestSnapshot?.revision ?? -1;
    for (final op in committedOps) {
      if (op.serverRevision != null && op.serverRevision! <= snapRev) continue;
      for (final m in op.mutations) {
        replayStateMutation(m);
      }
    }

    final structuralErrors = <String>[];
    final domainErrors = <String>[];
    final hasKnownTree = rootId != null || liveIds.isNotEmpty;

    for (final m in operation.mutations) {
      switch (m) {
        case DeleteElementMutation():
          if (rootId != null && m.elementId == rootId) {
            domainErrors.add('Cannot delete mind map root topic "$rootId".');
            continue;
          }
          replayStateMutation(m);

        case CreateElementMutation():
          if (hasKnownTree && !liveIds.contains(m.parentId)) {
            structuralErrors.add(
              'Unknown parent topic "${m.parentId}" for "${m.elementId}".',
            );
            continue;
          }
          replayStateMutation(m);

        case ReparentElementMutation():
          if (rootId != null && m.elementId == rootId) {
            domainErrors.add('Cannot reparent mind map root topic "$rootId".');
            continue;
          }
          if (hasKnownTree && !liveIds.contains(m.elementId)) {
            structuralErrors.add('Unknown topic "${m.elementId}" for reparent.');
            continue;
          }
          if (hasKnownTree && !liveIds.contains(m.newParentId)) {
            structuralErrors.add(
              'Unknown parent topic "${m.newParentId}" for reparent.',
            );
            continue;
          }
          if (_wouldCreateCycle(m.elementId, m.newParentId, parentMap)) {
            domainErrors.add(
              'Reparenting "${m.elementId}" under "${m.newParentId}" would create a cycle.',
            );
            continue;
          }
          parentMap[m.elementId] = m.newParentId;

        case CreateConnectionMutation():
          if (hasKnownTree &&
              (!liveIds.contains(m.sourceId) || !liveIds.contains(m.targetId))) {
            structuralErrors.add(
              'Relationship "${m.connectionId}" references a missing topic.',
            );
            continue;
          }
          relIds.add(m.connectionId);

        case DomainCustomMutation():
          if (m.action == 'documentReplace' && m.payload['json'] is String) {
            try {
              final next = const MindMapJsonCodec().decode(
                m.payload['json']! as String,
              );
              loadFromDocument(next);
            } catch (e) {
              structuralErrors.add('Invalid mind map snapshot JSON: $e');
            }
          }

        default:
          break;
      }
    }

    return CollabValidationResult(
      structuralErrors: structuralErrors,
      domainErrors: domainErrors,
    );
  }

  static bool _wouldCreateCycle(
    String elementId,
    String newParentId,
    Map<String, String?> parentMap,
  ) {
    if (elementId == newParentId) return true;
    String? cur = newParentId;
    final visited = <String>{};
    while (cur != null && visited.add(cur)) {
      if (cur == elementId) return true;
      cur = parentMap[cur];
    }
    return false;
  }
}
