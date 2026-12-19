import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_flowchart_core/coim_flowchart_core.dart';

final class FlowchartCollabServerValidator
    implements CollabServerDomainValidator {
  const FlowchartCollabServerValidator({this.catalog});

  final FlowchartNodeCatalog? catalog;

  @override
  String get domain => 'flowchart';

  @override
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  }) {
    final liveAllIds = <String>{};
    final liveNodeIds = <String>{};
    final nodeCustomKeys = <String, String?>{};
    final edges = <String, ({String src, String tgt})>{};
    var hasState = false;
    var snapRev = -1;

    if (latestSnapshot != null) {
      try {
        final doc = const FlowchartJsonCodec().decode(
          latestSnapshot.serializedDocument,
        );
        hasState = true;
        snapRev = latestSnapshot.revision;
        for (final s in doc.swimlanes) {
          liveAllIds.add(s.id);
        }
        for (final g in doc.groups) {
          liveAllIds.add(g.id);
        }
        for (final n in doc.nodes) {
          liveAllIds.add(n.id);
          liveNodeIds.add(n.id);
          nodeCustomKeys[n.id] = n.customTypeKey;
        }
        for (final e in doc.edges) {
          liveAllIds.add(e.id);
          edges[e.id] = (src: e.sourceId, tgt: e.targetId);
        }
      } catch (_) {
        // Ignore unparseable snapshot and fall back to committed op replay.
      }
    }

    final deletedIds = <String>{};
    for (final op in committedOps) {
      if (hasState && op.serverRevision != null && op.serverRevision! <= snapRev) {
        continue;
      }
      for (final m in op.mutations) {
        switch (m) {
          case CreateElementMutation():
            liveAllIds.add(m.elementId);
            deletedIds.remove(m.elementId);
            if (m.elementType != 'fc:Swimlane' && m.elementType != 'fc:Group') {
              liveNodeIds.add(m.elementId);
              nodeCustomKeys[m.elementId] =
                  m.properties['customTypeKey'] as String?;
            }
          case DeleteElementMutation():
            final removed = <String>{m.elementId, ...m.cascadeChildIds};
            deletedIds.addAll(removed);
            liveAllIds.removeAll(removed);
            liveNodeIds.removeAll(removed);
            for (final id in removed) {
              nodeCustomKeys.remove(id);
            }
            edges.removeWhere(
              (id, pair) =>
                  removed.contains(id) ||
                  removed.contains(pair.src) ||
                  removed.contains(pair.tgt),
            );
          case CreateConnectionMutation():
            liveAllIds.add(m.connectionId);
            deletedIds.remove(m.connectionId);
            edges[m.connectionId] = (src: m.sourceId, tgt: m.targetId);
          case ReconnectConnectionMutation():
            edges[m.connectionId] = (src: m.newSourceId, tgt: m.newTargetId);
          default:
            break;
        }
      }
    }

    final structuralErrors = <String>[];
    final domainErrors = <String>[];

    for (final m in operation.mutations) {
      switch (m) {
        case CreateElementMutation():
          if (m.elementId.trim().isEmpty) {
            structuralErrors.add('Element ID must not be empty.');
            continue;
          }
          if (liveAllIds.contains(m.elementId)) {
            structuralErrors.add('Element "${m.elementId}" already exists.');
            continue;
          }
          if (m.width <= 0 || m.height <= 0) {
            structuralErrors.add(
              'Element "${m.elementId}" must have positive dimensions.',
            );
          }
          liveAllIds.add(m.elementId);
          deletedIds.remove(m.elementId);
          if (m.elementType != 'fc:Swimlane' && m.elementType != 'fc:Group') {
            liveNodeIds.add(m.elementId);
            nodeCustomKeys[m.elementId] =
                m.properties['customTypeKey'] as String?;
          }
        case DeleteElementMutation():
          final removed = <String>{m.elementId, ...m.cascadeChildIds};
          deletedIds.addAll(removed);
          liveAllIds.removeAll(removed);
          liveNodeIds.removeAll(removed);
          for (final id in removed) {
            nodeCustomKeys.remove(id);
          }
          edges.removeWhere(
            (id, pair) =>
                removed.contains(id) ||
                removed.contains(pair.src) ||
                removed.contains(pair.tgt),
          );
        case CreateConnectionMutation():
          if (m.connectionId.trim().isEmpty) {
            structuralErrors.add('Connection ID must not be empty.');
            continue;
          }
          if (liveAllIds.contains(m.connectionId)) {
            structuralErrors.add(
              'Connection "${m.connectionId}" already exists.',
            );
            continue;
          }
          if (m.sourceId == m.targetId) {
            domainErrors.add(
              'Flowchart edge "${m.connectionId}" cannot be a self-loop.',
            );
            continue;
          }
          if (deletedIds.contains(m.sourceId) ||
              deletedIds.contains(m.targetId)) {
            structuralErrors.add(
              'Flowchart edge "${m.connectionId}" references a deleted node.',
            );
            continue;
          }
          if (hasState &&
              (!liveNodeIds.contains(m.sourceId) ||
                  !liveNodeIds.contains(m.targetId))) {
            structuralErrors.add(
              'Flowchart edge "${m.connectionId}" references a missing node.',
            );
            continue;
          }
          final cat = catalog;
          if (cat != null) {
            final srcKey = nodeCustomKeys[m.sourceId];
            if (srcKey != null) {
              final maxOut = cat.get(srcKey)?.maxOutgoing;
              if (maxOut != null &&
                  edges.values.where((e) => e.src == m.sourceId).length >=
                      maxOut) {
                domainErrors.add(
                  'Node "${m.sourceId}" exceeded maxOutgoing ($maxOut).',
                );
              }
            }
            final tgtKey = nodeCustomKeys[m.targetId];
            if (tgtKey != null) {
              final maxIn = cat.get(tgtKey)?.maxIncoming;
              if (maxIn != null &&
                  edges.values.where((e) => e.tgt == m.targetId).length >=
                      maxIn) {
                domainErrors.add(
                  'Node "${m.targetId}" exceeded maxIncoming ($maxIn).',
                );
              }
            }
          }
          liveAllIds.add(m.connectionId);
          edges[m.connectionId] = (src: m.sourceId, tgt: m.targetId);
        case ReconnectConnectionMutation():
          if (m.newSourceId == m.newTargetId) {
            domainErrors.add(
              'Flowchart edge "${m.connectionId}" cannot be a self-loop.',
            );
            continue;
          }
          if (deletedIds.contains(m.newSourceId) ||
              deletedIds.contains(m.newTargetId) ||
              (hasState &&
                  (!liveNodeIds.contains(m.newSourceId) ||
                      !liveNodeIds.contains(m.newTargetId)))) {
            structuralErrors.add(
              'Reconnected edge "${m.connectionId}" references a missing or deleted node.',
            );
            continue;
          }
          edges[m.connectionId] = (src: m.newSourceId, tgt: m.newTargetId);
        case MoveElementMutation():
          if (!m.dx.isFinite || !m.dy.isFinite) {
            structuralErrors.add(
              'Move delta for "${m.elementId}" must be finite.',
            );
          }
        case ResizeElementMutation():
          if (m.bounds.width <= 0 || m.bounds.height <= 0) {
            structuralErrors.add(
              'Resize bounds for "${m.elementId}" must be positive.',
            );
          }
        case UpdatePropertiesMutation():
          final kind = m.properties['kind'];
          if (kind != null &&
              !FlowchartNodeKind.values.any((k) => k.name == kind)) {
            structuralErrors.add('Unknown flowchart node kind "$kind".');
          }
          final routing = m.properties['routing'];
          if (routing != null &&
              !FlowchartRoutingStyle.values.any((r) => r.name == routing)) {
            structuralErrors.add('Unknown flowchart routing style "$routing".');
          }
          final lineStyle = m.properties['lineStyle'];
          if (lineStyle != null &&
              !FlowchartEdgeStyle.values.any((s) => s.name == lineStyle)) {
            structuralErrors.add('Unknown flowchart line style "$lineStyle".');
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
}
