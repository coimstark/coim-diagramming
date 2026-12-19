import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';

/// Shared pure-Dart helpers translating granular [CollabMutation]s onto a
/// [WorkflowDocument] and validating typed port constraints.
void applyWorkflowMutation(WorkflowDocument doc, CollabMutation mutation) {
  switch (mutation) {
    case CreateElementMutation():
      if (mutation.elementType == 'wf:Group') {
        doc.groups.removeWhere((g) => g.id == mutation.elementId);
        doc.groups.add(
          WorkflowGroup(
            id: mutation.elementId,
            name: (mutation.properties['name'] as String?) ?? 'Group',
            x: mutation.x,
            y: mutation.y,
            width: mutation.width,
            height: mutation.height,
          ),
        );
      } else {
        doc.nodes.removeWhere((n) => n.id == mutation.elementId);
        final nestedProps = mutation.properties['properties'];
        final nodeProps = nestedProps is Map
            ? Map<String, Object?>.from(nestedProps)
            : <String, Object?>{
                for (final e in mutation.properties.entries)
                  if (e.key != 'title' &&
                      e.key != 'definitionId' &&
                      e.key != 'groupId' &&
                      e.key != 'properties')
                    e.key: e.value,
              };
        final defId =
            (mutation.properties['definitionId'] as String?) ??
            mutation.elementType;
        final title = (mutation.properties['title'] as String?) ?? defId;
        final groupId = mutation.properties.containsKey('groupId')
            ? mutation.properties['groupId'] as String?
            : (mutation.parentId != doc.id &&
                      doc.groupById(mutation.parentId) != null
                  ? mutation.parentId
                  : null);
        doc.nodes.add(
          WorkflowNode(
            id: mutation.elementId,
            definitionId: defId,
            title: title,
            groupId: groupId,
            x: mutation.x,
            y: mutation.y,
            width: mutation.width,
            height: mutation.height,
            properties: nodeProps,
          ),
        );
      }

    case DeleteElementMutation():
      final ids = <String>{mutation.elementId, ...mutation.cascadeChildIds};
      doc.nodes.removeWhere((n) => ids.contains(n.id));
      doc.edges.removeWhere(
        (e) =>
            ids.contains(e.id) ||
            ids.contains(e.sourceNodeId) ||
            ids.contains(e.targetNodeId),
      );
      final removedGroups = doc.groups
          .where((g) => ids.contains(g.id))
          .map((g) => g.id)
          .toSet();
      if (removedGroups.isNotEmpty) {
        doc.groups.removeWhere((g) => removedGroups.contains(g.id));
        for (final n in doc.nodes) {
          if (n.groupId != null && removedGroups.contains(n.groupId)) {
            n.groupId = null;
          }
        }
      }

    case CreateConnectionMutation():
      doc.edges.removeWhere((e) => e.id == mutation.connectionId);
      doc.edges.add(
        WorkflowEdge(
          id: mutation.connectionId,
          sourceNodeId: mutation.sourceId,
          sourcePortId: (mutation.properties['sourcePortId'] as String?) ?? 'out',
          targetNodeId: mutation.targetId,
          targetPortId: (mutation.properties['targetPortId'] as String?) ?? 'in',
          label: (mutation.properties['label'] as String?) ?? '',
          condition: mutation.properties['condition'] as String?,
        ),
      );

    case UpdatePropertiesMutation():
      final node = doc.nodeById(mutation.elementId);
      if (node != null) {
        if (mutation.properties['title'] is String) {
          node.title = mutation.properties['title']! as String;
        }
        if (mutation.properties.containsKey('groupId')) {
          node.groupId = mutation.properties['groupId'] as String?;
        }
        if (mutation.properties['definitionId'] is String) {
          node.definitionId = mutation.properties['definitionId']! as String;
        }
        final nested = mutation.properties['properties'];
        if (nested is Map) {
          for (final e in nested.entries) {
            final k = '${e.key}';
            if (e.value == null) {
              node.properties.remove(k);
            } else {
              node.properties[k] = e.value;
            }
          }
        } else {
          for (final e in mutation.properties.entries) {
            if (e.key == 'title' ||
                e.key == 'groupId' ||
                e.key == 'definitionId' ||
                e.key == 'properties') {
              continue;
            }
            if (e.value == null) {
              node.properties.remove(e.key);
            } else {
              node.properties[e.key] = e.value;
            }
          }
        }
        return;
      }
      final group = doc.groupById(mutation.elementId);
      if (group != null) {
        if (mutation.properties['name'] is String) {
          group.name = mutation.properties['name']! as String;
        }
        return;
      }
      final edge = doc.edgeById(mutation.elementId);
      if (edge != null) {
        if (mutation.properties['label'] is String) {
          edge.label = mutation.properties['label']! as String;
        }
        if (mutation.properties.containsKey('condition')) {
          edge.condition = mutation.properties['condition'] as String?;
        }
      }

    case MoveElementMutation():
      final node = doc.nodeById(mutation.elementId);
      if (node != null) {
        node
          ..x += mutation.dx
          ..y += mutation.dy;
        if (mutation.newParentId != null) {
          node.groupId = mutation.newParentId == doc.id
              ? null
              : mutation.newParentId;
        }
        return;
      }
      final group = doc.groupById(mutation.elementId);
      if (group != null) {
        group
          ..x += mutation.dx
          ..y += mutation.dy;
      }

    case ResizeElementMutation():
      final node = doc.nodeById(mutation.elementId);
      if (node != null) {
        node
          ..x = mutation.bounds.x
          ..y = mutation.bounds.y
          ..width = mutation.bounds.width
          ..height = mutation.bounds.height;
        return;
      }
      final group = doc.groupById(mutation.elementId);
      if (group != null) {
        group
          ..x = mutation.bounds.x
          ..y = mutation.bounds.y
          ..width = mutation.bounds.width
          ..height = mutation.bounds.height;
      }

    case DomainCustomMutation():
      if (mutation.domain != 'workflow') return;
      if (mutation.action == 'documentReplace' &&
          mutation.payload['json'] is String) {
        final next = const WorkflowJsonCodec().decode(
          mutation.payload['json']! as String,
        );
        doc
          ..name = next.name
          ..allowLoops = next.allowLoops
          ..variables.clear()
          ..variables.addAll(next.variables)
          ..groups.clear()
          ..groups.addAll(next.groups)
          ..nodes.clear()
          ..nodes.addAll(next.nodes)
          ..edges.clear()
          ..edges.addAll(next.edges);
      } else if (mutation.action == 'variablesUpdate') {
        if (mutation.payload['name'] is String) {
          doc.name = mutation.payload['name']! as String;
        }
        if (mutation.payload['allowLoops'] is bool) {
          doc.allowLoops = mutation.payload['allowLoops']! as bool;
        }
        final rawVars = mutation.payload['variables'];
        if (rawVars is List) {
          doc.variables
            ..clear()
            ..addAll(
              rawVars.whereType<Map<Object?, Object?>>().map(
                (m) => WorkflowVariable.fromJson(Map<String, Object?>.from(m)),
              ),
            );
        }
      }

    case ReparentElementMutation():
      final node = doc.nodeById(mutation.elementId);
      if (node != null) {
        node.groupId = mutation.newParentId == doc.id
            ? null
            : mutation.newParentId;
      }

    case UpdateIdMutation():
    case ReconnectConnectionMutation():
    case UpdateWaypointsMutation():
    case ReplaceElementMutation():
    case ApplyTemplateMutation():
      break;
  }
}

/// Validates a workflow connection's node existence, port existence, direction,
/// multiplicity, and data-type compatibility. Returns a list of blocking domain
/// error messages (empty when valid).
List<String> validateWorkflowEdge({
  required WorkflowDocument doc,
  required WorkflowNodeCatalog catalog,
  required PortCompatibilityPolicy policy,
  required String edgeId,
  required String sourceNodeId,
  required String sourcePortId,
  required String targetNodeId,
  required String targetPortId,
}) {
  final errors = <String>[];
  if (sourceNodeId == targetNodeId) {
    errors.add('Edge "$edgeId" cannot connect node "$sourceNodeId" to itself.');
    return errors;
  }
  final src = doc.nodeById(sourceNodeId);
  final tgt = doc.nodeById(targetNodeId);
  if (src == null || tgt == null) {
    errors.add('Edge "$edgeId" references missing source or target node.');
    return errors;
  }
  final srcDef = catalog.get(src.definitionId);
  final tgtDef = catalog.get(tgt.definitionId);
  if (srcDef == null) {
    errors.add('Edge "$edgeId" source uses unknown node type "${src.definitionId}".');
    return errors;
  }
  if (tgtDef == null) {
    errors.add('Edge "$edgeId" target uses unknown node type "${tgt.definitionId}".');
    return errors;
  }
  final srcPort = srcDef.portById(sourcePortId);
  final tgtPort = tgtDef.portById(targetPortId);
  if (srcPort == null) {
    errors.add('Edge "$edgeId" references missing source port "$sourcePortId" on "${src.definitionId}".');
    return errors;
  }
  if (tgtPort == null) {
    errors.add('Edge "$edgeId" references missing target port "$targetPortId" on "${tgt.definitionId}".');
    return errors;
  }
  if (srcPort.direction != WorkflowPortDirection.output) {
    errors.add('Edge "$edgeId" source port "$sourcePortId" must be an output port.');
  }
  if (tgtPort.direction != WorkflowPortDirection.input) {
    errors.add('Edge "$edgeId" target port "$targetPortId" must be an input port.');
  }
  if (!policy.isCompatible(srcPort.dataType, tgtPort.dataType)) {
    errors.add(
      'Edge "$edgeId" has incompatible port types (${srcPort.dataType} -> ${tgtPort.dataType}).',
    );
  }
  if (!srcPort.multiple &&
      doc.edges.any(
        (e) =>
            e.id != edgeId &&
            e.sourceNodeId == sourceNodeId &&
            e.sourcePortId == sourcePortId,
      )) {
    errors.add(
      'Output port "$sourcePortId" on node "$sourceNodeId" allows only one connection.',
    );
  }
  if (!tgtPort.multiple &&
      doc.edges.any(
        (e) =>
            e.id != edgeId &&
            e.targetNodeId == targetNodeId &&
            e.targetPortId == targetPortId,
      )) {
    errors.add(
      'Input port "$targetPortId" on node "$targetNodeId" allows only one connection.',
    );
  }
  return errors;
}

/// Validates every mutation in [operation] against a mutable working copy of
/// [workingDoc], advancing [workingDoc] after each accepted mutation so later
/// mutations in the same operation see prior creates/deletes/edges.
CollabValidationResult validateWorkflowOperation({
  required CollabOperation operation,
  required WorkflowDocument workingDoc,
  required WorkflowNodeCatalog catalog,
  required PortCompatibilityPolicy policy,
}) {
  final domainErrors = <String>[];

  for (final m in operation.mutations) {
    if (m is CreateConnectionMutation) {
      final srcPortId = m.properties['sourcePortId'] as String?;
      final tgtPortId = m.properties['targetPortId'] as String?;
      if (srcPortId == null ||
          srcPortId.isEmpty ||
          tgtPortId == null ||
          tgtPortId.isEmpty) {
        domainErrors.add(
          'Connection "${m.connectionId}" must specify sourcePortId and targetPortId.',
        );
        continue;
      }
      final errs = validateWorkflowEdge(
        doc: workingDoc,
        catalog: catalog,
        policy: policy,
        edgeId: m.connectionId,
        sourceNodeId: m.sourceId,
        sourcePortId: srcPortId,
        targetNodeId: m.targetId,
        targetPortId: tgtPortId,
      );
      if (errs.isNotEmpty) {
        domainErrors.addAll(errs);
        continue;
      }
    } else if (m is DomainCustomMutation &&
        m.domain == 'workflow' &&
        m.action == 'documentReplace' &&
        m.payload['json'] is String) {
      final next = const WorkflowJsonCodec().decode(
        m.payload['json']! as String,
      );
      for (final e in next.edges) {
        domainErrors.addAll(
          validateWorkflowEdge(
            doc: next,
            catalog: catalog,
            policy: policy,
            edgeId: e.id,
            sourceNodeId: e.sourceNodeId,
            sourcePortId: e.sourcePortId,
            targetNodeId: e.targetNodeId,
            targetPortId: e.targetPortId,
          ),
        );
      }
      if (domainErrors.isNotEmpty) continue;
    }
    applyWorkflowMutation(workingDoc, m);
  }

  return CollabValidationResult(domainErrors: domainErrors);
}
