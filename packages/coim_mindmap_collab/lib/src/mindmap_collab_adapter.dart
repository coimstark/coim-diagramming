import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_mindmap_modeler/coim_mindmap_modeler.dart';

final class MindMapCollabAdapter implements CollabDomainAdapter {
  MindMapCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTx;
  }

  final HeadlessMindMapModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final int Function() _revisionProvider;
  void Function(int, List<Map<String, Object?>>, List<DiagramElement>, String)?
  _previousHook;
  void Function(CollabOperation)? _onLocalOp;
  bool _applyingRemote = false;
  int _seq = 0;

  @override
  String get domain => 'mindmap';

  @override
  String get snapshotFormat => 'mindmap-json';

  @override
  set onLocalOperation(void Function(CollabOperation)? cb) => _onLocalOp = cb;

  @override
  String exportSnapshot() => modeler.exportJson(pretty: false);

  @override
  void importSnapshot(String s) {
    _applyingRemote = true;
    try {
      modeler.importJson(s);
    } finally {
      _applyingRemote = false;
    }
  }

  @override
  Set<String> elementIds() => modeler.document?.allIds ?? const <String>{};

  @override
  Map<String, String?> parentMap() {
    final doc = modeler.document;
    if (doc == null) return const <String, String?>{};
    final out = <String, String?>{};
    void walk(MindMapTopic t, String? parentId) {
      out[t.id] = parentId;
      for (final c in t.children) {
        walk(c, t.id);
      }
    }

    walk(doc.root, null);
    for (final rel in doc.relationships) {
      out[rel.id] = doc.id;
    }
    return out;
  }

  @override
  CollabValidationResult validateOperation(CollabOperation operation) {
    final doc = modeler.document;
    final structuralErrors = <String>[];
    final domainErrors = <String>[];
    if (doc != null) {
      final liveIds = <String>{};
      final pMap = <String, String?>{};
      void walk(MindMapTopic t, String? parentId) {
        liveIds.add(t.id);
        pMap[t.id] = parentId;
        for (final c in t.children) {
          walk(c, t.id);
        }
      }

      walk(doc.root, null);
      for (final m in operation.mutations) {
        switch (m) {
          case DeleteElementMutation():
            if (m.elementId == doc.root.id) {
              domainErrors.add('Cannot delete root topic "${doc.root.id}".');
            } else {
              liveIds.remove(m.elementId);
              pMap.remove(m.elementId);
              for (final cid in m.cascadeChildIds) {
                liveIds.remove(cid);
                pMap.remove(cid);
              }
            }
          case CreateElementMutation():
            if (!liveIds.contains(m.parentId)) {
              structuralErrors.add(
                'Parent topic "${m.parentId}" does not exist for "${m.elementId}".',
              );
            } else {
              liveIds.add(m.elementId);
              pMap[m.elementId] = m.parentId;
            }
          case ReparentElementMutation():
            if (m.elementId == doc.root.id) {
              domainErrors.add('Cannot reparent root topic "${doc.root.id}".');
            } else if (!liveIds.contains(m.elementId) ||
                !liveIds.contains(m.newParentId)) {
              structuralErrors.add(
                'Unknown topic or parent in reparent "${m.elementId}" -> "${m.newParentId}".',
              );
            } else if (_wouldCreateCycle(m.elementId, m.newParentId, pMap)) {
              domainErrors.add(
                'Reparenting "${m.elementId}" under "${m.newParentId}" creates a cycle.',
              );
            } else {
              pMap[m.elementId] = m.newParentId;
            }
          case CreateConnectionMutation():
            if (!liveIds.contains(m.sourceId) ||
                !liveIds.contains(m.targetId)) {
              structuralErrors.add(
                'Relationship "${m.connectionId}" references a missing topic.',
              );
            }
          default:
            break;
        }
      }
    }
    final warnings = modeler
        .validate()
        .map((i) => '${i.ruleId}: ${i.message}')
        .toList(growable: false);
    return CollabValidationResult(
      structuralErrors: structuralErrors,
      domainErrors: domainErrors,
      lintWarnings: warnings,
    );
  }

  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    _applyingRemote = isRemote;
    try {
      final doc = modeler.document;
      if (doc == null) return false;
      final draft = doc.copy();
      var changed = false;
      for (final m in operation.mutations) {
        if (_applyMutationToDoc(draft, m)) changed = true;
      }
      if (!changed) return true;
      if (isRemote) {
        // Never push remote operations onto the local command stack.
        modeler.mindMapModeling.setDoc(draft);
        modeler.mindMapModeling.rebuildScene();
        modeler.eventBus.fire('elements.changed', <String, Object?>{
          'source': 'collab',
          'opId': operation.opId,
        });
      } else {
        modeler.mindMapModeling.mutate('collab.local', (d) {
          d
            ..layoutMode = draft.layoutMode
            ..root = draft.root
            ..relationships.clear()
            ..relationships.addAll(draft.relationships);
        });
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      _applyingRemote = false;
    }
  }

  bool _applyMutationToDoc(MindMapDocument draft, CollabMutation m) {
    switch (m) {
      case CreateElementMutation():
        if (m.elementType != 'mm:Topic' && m.elementType != 'mm:RootTopic') {
          return false;
        }
        if (draft.root.findById(m.elementId) != null) return false;
        final parent = draft.root.findById(m.parentId);
        if (parent == null) return false;
        final topic = _topicFromProps(m.elementId, m.properties);
        parent.collapsed = false;
        final index = (m.properties['index'] as num?)?.toInt();
        if (index != null && index >= 0 && index <= parent.children.length) {
          parent.children.insert(index, topic);
        } else {
          parent.children.add(topic);
        }
        return true;

      case DeleteElementMutation():
        if (m.elementId == draft.root.id) return false;
        final relIdx = draft.relationships.indexWhere(
          (r) => r.id == m.elementId,
        );
        if (relIdx >= 0) {
          draft.relationships.removeAt(relIdx);
          return true;
        }
        final parent = draft.root.findParentOf(m.elementId);
        if (parent == null) return false;
        parent.children.removeWhere((c) => c.id == m.elementId);
        final live = <String>{};
        draft.root.collectIds(live);
        draft.relationships.removeWhere(
          (r) => !live.contains(r.sourceId) || !live.contains(r.targetId),
        );
        return true;

      case ReparentElementMutation():
        if (m.elementId == draft.root.id || m.elementId == m.newParentId) {
          return false;
        }
        final node = draft.root.findById(m.elementId);
        final oldParent = draft.root.findParentOf(m.elementId);
        final newParent = draft.root.findById(m.newParentId);
        if (node == null || oldParent == null || newParent == null) {
          return false;
        }
        if (node.isAncestorOf(m.newParentId)) return false;
        oldParent.children.removeWhere((c) => c.id == m.elementId);
        newParent.collapsed = false;
        newParent.children.add(node);
        return true;

      case UpdatePropertiesMutation():
        final props = m.properties;
        if (m.elementId == draft.id) {
          final modeName = props['layoutMode'] as String?;
          if (modeName != null) {
            draft.layoutMode = MindMapLayoutMode.values.firstWhere(
              (lm) => lm.name == modeName,
              orElse: () => draft.layoutMode,
            );
            return true;
          }
          return false;
        }
        final topic = draft.root.findById(m.elementId);
        if (topic != null) {
          var updated = false;
          if (props.containsKey('title') && props['title'] is String) {
            topic.title = props['title']! as String;
            updated = true;
          }
          if (props.containsKey('notes') && props['notes'] is String) {
            topic.notes = props['notes']! as String;
            updated = true;
          }
          if (props.containsKey('collapsed') && props['collapsed'] is bool) {
            topic.collapsed = props['collapsed']! as bool;
            updated = true;
          }
          if (props.containsKey('priority')) {
            topic.priority = (props['priority'] as num?)?.toInt();
            updated = true;
          }
          if (props.containsKey('progress')) {
            topic.progress = (props['progress'] as num?)?.toInt();
            updated = true;
          }
          if (props.containsKey('colorHex')) {
            topic.colorHex = props['colorHex'] as String?;
            updated = true;
          }
          if (props.containsKey('icons') && props['icons'] is List) {
            topic.icons
              ..clear()
              ..addAll(
                (props['icons']! as List<Object?>).whereType<String>(),
              );
            updated = true;
          }
          if (props.containsKey('tags') && props['tags'] is List) {
            topic.tags
              ..clear()
              ..addAll(
                (props['tags']! as List<Object?>).whereType<String>(),
              );
            updated = true;
          }
          if (props.containsKey('orderIndex') && props['orderIndex'] is num) {
            final p = draft.root.findParentOf(topic.id);
            if (p != null) {
              final curIdx = p.children.indexWhere((c) => c.id == topic.id);
              if (curIdx >= 0) {
                final node = p.children.removeAt(curIdx);
                final targetIdx = (props['orderIndex']! as num).toInt().clamp(
                  0,
                  p.children.length,
                );
                p.children.insert(targetIdx, node);
                updated = true;
              }
            }
          }
          return updated;
        }
        final rel = draft.relationships
            .where((r) => r.id == m.elementId)
            .firstOrNull;
        if (rel != null && props.containsKey('label') && props['label'] is String) {
          rel.label = props['label']! as String;
          return true;
        }
        return false;

      case CreateConnectionMutation():
        if (draft.relationships.any((r) => r.id == m.connectionId)) return false;
        if (draft.root.findById(m.sourceId) == null ||
            draft.root.findById(m.targetId) == null) {
          return false;
        }
        draft.relationships.add(
          MindMapRelationship(
            id: m.connectionId,
            sourceId: m.sourceId,
            targetId: m.targetId,
            label: (m.properties['label'] as String?) ?? '',
          ),
        );
        return true;

      case DomainCustomMutation():
        if (m.action == 'documentReplace' && m.payload['json'] is String) {
          final next = const MindMapJsonCodec().decode(
            m.payload['json']! as String,
          );
          draft
            ..layoutMode = next.layoutMode
            ..root = next.root
            ..relationships.clear()
            ..relationships.addAll(next.relationships);
          return true;
        }
        return false;

      default:
        return false;
    }
  }

  void _handleTx(
    int txId,
    List<Map<String, Object?>> actions,
    List<DiagramElement> dirty,
    String trigger,
  ) {
    _previousHook?.call(txId, actions, dirty, trigger);
    if (_applyingRemote || _onLocalOp == null || trigger == 'undo') return;
    final muts = <CollabMutation>[];
    final invs = <CollabMutation>[];
    for (final act in actions) {
      if (act['command'] != 'mindmap.model.mutate') continue;
      final ctx = act['context'] as Map<String, Object?>? ?? const {};
      final before = ctx['__before'];
      final after = ctx['__after'];
      if (before is! MindMapDocument || after is! MindMapDocument) continue;
      final actionName = (ctx['action'] as String?) ?? '';
      final elementId = ctx['elementId'] as String?;
      _emitSemanticDiff(actionName, elementId, before, after, muts, invs);
    }
    if (muts.isEmpty) return;
    _onLocalOp?.call(
      CollabOperation(
        opId: '${clientId}_mm_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
        clientId: clientId,
        userId: userId,
        documentId: documentId,
        baseRevision: _revisionProvider(),
        timestampUtc: DateTime.now().toUtc(),
        mutations: muts,
        inverseMutations: invs.isEmpty ? null : invs,
      ),
    );
  }

  void _emitSemanticDiff(
    String action,
    String? elementId,
    MindMapDocument before,
    MindMapDocument after,
    List<CollabMutation> muts,
    List<CollabMutation> invs,
  ) {
    switch (action) {
      case 'addChildTopic':
      case 'addSiblingTopic':
        if (elementId == null) return;
        final created = after.root.findById(elementId);
        final parent = after.root.findParentOf(elementId);
        if (created == null || parent == null) return;
        final index = parent.children.indexWhere((c) => c.id == elementId);
        muts.add(
          CreateElementMutation(
            elementId: created.id,
            elementType: 'mm:Topic',
            parentId: parent.id,
            x: created.layoutX,
            y: created.layoutY,
            width: created.layoutWidth,
            height: created.layoutHeight,
            properties: _topicToProps(created, index: index),
          ),
        );
        invs.add(DeleteElementMutation(elementId: created.id));
        return;

      case 'deleteTopic':
        if (elementId == null) return;
        final removed = before.root.findById(elementId);
        final oldParent = before.root.findParentOf(elementId);
        if (removed == null || oldParent == null) return;
        final oldIndex = oldParent.children.indexWhere((c) => c.id == elementId);
        final cascadeIds = <String>{};
        removed.collectIds(cascadeIds);
        cascadeIds.remove(removed.id);
        final afterRelIds = after.relationships.map((r) => r.id).toSet();
        final removedRels = before.relationships
            .where((r) => !afterRelIds.contains(r.id))
            .toList(growable: false);
        muts.add(
          DeleteElementMutation(
            elementId: removed.id,
            cascadeChildIds: cascadeIds.toList(growable: false),
          ),
        );
        for (final rel in removedRels) {
          muts.add(DeleteElementMutation(elementId: rel.id));
        }
        invs.add(
          CreateElementMutation(
            elementId: removed.id,
            elementType: 'mm:Topic',
            parentId: oldParent.id,
            x: removed.layoutX,
            y: removed.layoutY,
            width: removed.layoutWidth,
            height: removed.layoutHeight,
            properties: _topicToProps(removed, index: oldIndex),
          ),
        );
        for (final rel in removedRels) {
          invs.add(
            CreateConnectionMutation(
              connectionId: rel.id,
              connectionType: 'mm:Relationship',
              sourceId: rel.sourceId,
              targetId: rel.targetId,
              parentId: before.id,
              properties: <String, Object?>{'label': rel.label},
            ),
          );
        }
        return;

      case 'reparentSubtree':
        if (elementId == null) return;
        final oldParent = before.root.findParentOf(elementId);
        final newParent = after.root.findParentOf(elementId);
        if (oldParent == null || newParent == null || oldParent.id == newParent.id) {
          return;
        }
        muts.add(
          ReparentElementMutation(
            elementId: elementId,
            newParentId: newParent.id,
            previousParentId: oldParent.id,
          ),
        );
        invs.add(
          ReparentElementMutation(
            elementId: elementId,
            newParentId: oldParent.id,
            previousParentId: newParent.id,
          ),
        );
        return;

      case 'reorderTopic':
        if (elementId == null) return;
        final oldParent = before.root.findParentOf(elementId);
        final newParent = after.root.findParentOf(elementId);
        if (oldParent == null || newParent == null) return;
        final oldIdx = oldParent.children.indexWhere((c) => c.id == elementId);
        final newIdx = newParent.children.indexWhere((c) => c.id == elementId);
        if (oldIdx == newIdx || oldIdx < 0 || newIdx < 0) return;
        muts.add(
          UpdatePropertiesMutation(
            elementId: elementId,
            properties: <String, Object?>{'orderIndex': newIdx},
            previousProperties: <String, Object?>{'orderIndex': oldIdx},
          ),
        );
        invs.add(
          UpdatePropertiesMutation(
            elementId: elementId,
            properties: <String, Object?>{'orderIndex': oldIdx},
            previousProperties: <String, Object?>{'orderIndex': newIdx},
          ),
        );
        return;

      case 'updateTopic':
      case 'toggleCollapse':
        if (elementId == null) return;
        final bt = before.root.findById(elementId);
        final at = after.root.findById(elementId);
        if (bt == null || at == null) return;
        final nextProps = <String, Object?>{};
        final prevProps = <String, Object?>{};
        if (bt.title != at.title) {
          nextProps['title'] = at.title;
          prevProps['title'] = bt.title;
        }
        if (bt.notes != at.notes) {
          nextProps['notes'] = at.notes;
          prevProps['notes'] = bt.notes;
        }
        if (bt.collapsed != at.collapsed) {
          nextProps['collapsed'] = at.collapsed;
          prevProps['collapsed'] = bt.collapsed;
        }
        if (bt.priority != at.priority) {
          nextProps['priority'] = at.priority;
          prevProps['priority'] = bt.priority;
        }
        if (bt.progress != at.progress) {
          nextProps['progress'] = at.progress;
          prevProps['progress'] = bt.progress;
        }
        if (bt.colorHex != at.colorHex) {
          nextProps['colorHex'] = at.colorHex;
          prevProps['colorHex'] = bt.colorHex;
        }
        if (!_stringListEq(bt.icons, at.icons)) {
          nextProps['icons'] = List<String>.of(at.icons);
          prevProps['icons'] = List<String>.of(bt.icons);
        }
        if (!_stringListEq(bt.tags, at.tags)) {
          nextProps['tags'] = List<String>.of(at.tags);
          prevProps['tags'] = List<String>.of(bt.tags);
        }
        if (nextProps.isEmpty) return;
        muts.add(
          UpdatePropertiesMutation(
            elementId: elementId,
            properties: nextProps,
            previousProperties: prevProps,
          ),
        );
        invs.add(
          UpdatePropertiesMutation(
            elementId: elementId,
            properties: prevProps,
            previousProperties: nextProps,
          ),
        );
        return;

      case 'addRelationship':
        if (elementId == null) return;
        final rel = after.relationships
            .where((r) => r.id == elementId)
            .firstOrNull;
        if (rel == null) return;
        muts.add(
          CreateConnectionMutation(
            connectionId: rel.id,
            connectionType: 'mm:Relationship',
            sourceId: rel.sourceId,
            targetId: rel.targetId,
            parentId: after.id,
            properties: <String, Object?>{'label': rel.label},
          ),
        );
        invs.add(DeleteElementMutation(elementId: rel.id));
        return;

      case 'updateRelationship':
        if (elementId == null) return;
        final bRel = before.relationships
            .where((r) => r.id == elementId)
            .firstOrNull;
        final aRel = after.relationships
            .where((r) => r.id == elementId)
            .firstOrNull;
        if (bRel == null || aRel == null || bRel.label == aRel.label) return;
        muts.add(
          UpdatePropertiesMutation(
            elementId: elementId,
            properties: <String, Object?>{'label': aRel.label},
            previousProperties: <String, Object?>{'label': bRel.label},
          ),
        );
        invs.add(
          UpdatePropertiesMutation(
            elementId: elementId,
            properties: <String, Object?>{'label': bRel.label},
            previousProperties: <String, Object?>{'label': aRel.label},
          ),
        );
        return;

      case 'deleteRelationship':
        if (elementId == null) return;
        final rel = before.relationships
            .where((r) => r.id == elementId)
            .firstOrNull;
        if (rel == null) return;
        muts.add(DeleteElementMutation(elementId: rel.id));
        invs.add(
          CreateConnectionMutation(
            connectionId: rel.id,
            connectionType: 'mm:Relationship',
            sourceId: rel.sourceId,
            targetId: rel.targetId,
            parentId: before.id,
            properties: <String, Object?>{'label': rel.label},
          ),
        );
        return;

      case 'setLayoutMode':
        if (before.layoutMode == after.layoutMode) return;
        muts.add(
          UpdatePropertiesMutation(
            elementId: after.id,
            properties: <String, Object?>{'layoutMode': after.layoutMode.name},
            previousProperties: <String, Object?>{
              'layoutMode': before.layoutMode.name,
            },
          ),
        );
        invs.add(
          UpdatePropertiesMutation(
            elementId: before.id,
            properties: <String, Object?>{
              'layoutMode': before.layoutMode.name,
            },
            previousProperties: <String, Object?>{
              'layoutMode': after.layoutMode.name,
            },
          ),
        );
        return;

      default:
        muts.add(
          DomainCustomMutation(
            domain: 'mindmap',
            action: 'documentReplace',
            payload: <String, Object?>{
              'json': const MindMapJsonCodec().encode(after, pretty: false),
            },
          ),
        );
        invs.add(
          DomainCustomMutation(
            domain: 'mindmap',
            action: 'documentReplace',
            payload: <String, Object?>{
              'json': const MindMapJsonCodec().encode(before, pretty: false),
            },
          ),
        );
    }
  }

  static Map<String, Object?> _topicToProps(MindMapTopic t, {int? index}) =>
      <String, Object?>{
        'title': t.title,
        'index': ?index,
        if (t.notes.isNotEmpty) 'notes': t.notes,
        if (t.collapsed) 'collapsed': true,
        if (t.priority != null) 'priority': t.priority,
        if (t.progress != null) 'progress': t.progress,
        if (t.colorHex != null) 'colorHex': t.colorHex,
        if (t.icons.isNotEmpty) 'icons': List<String>.of(t.icons),
        if (t.tags.isNotEmpty) 'tags': List<String>.of(t.tags),
        if (t.children.isNotEmpty)
          'children': t.children.map((c) => c.toJson()).toList(growable: false),
      };

  static MindMapTopic _topicFromProps(String id, Map<String, Object?> p) {
    final rawChildren = p['children'];
    final children = rawChildren is List
        ? rawChildren
              .whereType<Map<Object?, Object?>>()
              .map(
                (m) => MindMapTopic.fromJson(
                  m.map((k, v) => MapEntry<String, Object?>(k.toString(), v)),
                ),
              )
              .toList()
        : <MindMapTopic>[];
    return MindMapTopic(
      id: id,
      title: (p['title'] as String?) ?? 'Topic',
      notes: (p['notes'] as String?) ?? '',
      collapsed: (p['collapsed'] as bool?) ?? false,
      priority: (p['priority'] as num?)?.toInt(),
      progress: (p['progress'] as num?)?.toInt(),
      colorHex: p['colorHex'] as String?,
      icons: (p['icons'] as List<Object?>? ?? const [])
          .whereType<String>()
          .toList(),
      tags: (p['tags'] as List<Object?>? ?? const [])
          .whereType<String>()
          .toList(),
      children: children,
    );
  }

  static bool _stringListEq(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _wouldCreateCycle(
    String elementId,
    String newParentId,
    Map<String, String?> parentMap,
  ) {
    if (elementId == newParentId) return true;
    String? cur = newParentId;
    final seen = <String>{};
    while (cur != null && seen.add(cur)) {
      if (cur == elementId) return true;
      cur = parentMap[cur];
    }
    return false;
  }

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
