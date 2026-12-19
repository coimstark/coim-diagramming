import 'package:coim_cmmn_core/coim_cmmn_core.dart';
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

/// Server-side structural validator for CMMN collaboration rooms enforcing
/// cycle-free stage nesting and valid sentry/criterion/connection references.
final class CmmnCollabServerValidator implements CollabServerDomainValidator {
  const CmmnCollabServerValidator();

  @override
  String get domain => 'cmmn';

  @override
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  }) {
    final errors = <String>[];
    final knownIds = <String>{};
    final deletedIds = <String>{};
    final stageIds = <String>{};
    final planItemIds = <String>{};
    final sentryIds = <String>{};
    final parents = <String, String?>{};
    String? casePlanId;

    if (latestSnapshot != null && latestSnapshot.format == 'cmmn-json') {
      try {
        final defs = const CmmnJsonCodec().decode(
          latestSnapshot.serializedDocument,
        );
        final c = defs.primaryCase;
        final cp = c.casePlanModel;
        casePlanId = cp.id;
        knownIds.addAll(defs.allIds);
        parents[cp.id] = null;
        for (final p in cp.planItems) {
          planItemIds.add(p.id);
          if (p.kind == CmmnPlanItemKind.stage) stageIds.add(p.id);
          parents[p.id] = p.parentStageId ?? cp.id;
        }
        for (final s in cp.sentries) {
          sentryIds.add(s.id);
          for (final op in s.onParts) {
            knownIds.add(op.id);
          }
        }
        for (final f in cp.caseFileItems) {
          parents[f.id] = f.parentStageId ?? cp.id;
        }
        for (final cr in cp.criteria) {
          parents[cr.id] = cr.planItemId;
        }
      } catch (_) {
        // Ignore unparseable snapshots and validate from committed ops.
      }
    }

    void trackCommitted(CollabMutation m) {
      switch (m) {
        case CreateElementMutation():
          knownIds.add(m.elementId);
          deletedIds.remove(m.elementId);
          if (m.elementType == CmmnSceneBuilder.stageType) {
            stageIds.add(m.elementId);
            planItemIds.add(m.elementId);
            parents[m.elementId] = m.parentId;
          } else if (m.elementType == CmmnSceneBuilder.taskType ||
              m.elementType == CmmnSceneBuilder.milestoneType ||
              m.elementType == CmmnSceneBuilder.eventListenerType) {
            planItemIds.add(m.elementId);
            parents[m.elementId] = m.parentId;
          } else if (m.elementType == 'cmmn:Sentry') {
            sentryIds.add(m.elementId);
          } else if (m.elementType == CmmnSceneBuilder.caseFileItemType) {
            parents[m.elementId] = m.parentId;
          } else if (m.elementType == CmmnSceneBuilder.criterionType) {
            parents[m.elementId] = m.hostId ?? m.parentId;
          }
        case ReparentElementMutation():
          parents[m.elementId] = m.newParentId;
        case CreateConnectionMutation():
          knownIds.add(m.connectionId);
          deletedIds.remove(m.connectionId);
        case DeleteElementMutation():
          knownIds.remove(m.elementId);
          stageIds.remove(m.elementId);
          planItemIds.remove(m.elementId);
          sentryIds.remove(m.elementId);
          parents.remove(m.elementId);
          deletedIds.add(m.elementId);
        default:
          break;
      }
    }

    for (final op in committedOps) {
      for (final m in op.mutations) {
        trackCommitted(m);
      }
    }

    final hasBaseState = latestSnapshot != null || committedOps.isNotEmpty;

    for (final m in operation.mutations) {
      switch (m) {
        case CreateElementMutation():
          if (hasBaseState &&
              m.parentId != casePlanId &&
              planItemIds.contains(m.parentId) &&
              !stageIds.contains(m.parentId)) {
            errors.add(
              'CMMN element "${m.elementId}" cannot nest inside non-stage "${m.parentId}".',
            );
          }
          if (m.elementType == CmmnSceneBuilder.criterionType) {
            final ownerId =
                m.hostId ?? m.properties['planItemId'] as String? ?? '';
            final sentryRef = m.properties['sentryRef'] as String? ?? '';
            if (deletedIds.contains(ownerId) ||
                (hasBaseState && ownerId.isNotEmpty && !knownIds.contains(ownerId))) {
              errors.add(
                'CMMN criterion "${m.elementId}" references invalid owner "$ownerId".',
              );
            }
            if (sentryRef.isNotEmpty &&
                (deletedIds.contains(sentryRef) ||
                    (hasBaseState && !sentryIds.contains(sentryRef)))) {
              errors.add(
                'CMMN criterion "${m.elementId}" references invalid sentry "$sentryRef".',
              );
            }
          }
          trackCommitted(m);

        case ReparentElementMutation():
          final target = m.newParentId;
          final isRoot = target == casePlanId || target.isEmpty;
          if (!isRoot) {
            if (deletedIds.contains(target)) {
              errors.add(
                'CMMN reparent target "$target" for "${m.elementId}" was deleted.',
              );
            } else if (hasBaseState &&
                planItemIds.contains(target) &&
                !stageIds.contains(target)) {
              errors.add(
                'CMMN reparent target "$target" for "${m.elementId}" is not a stage.',
              );
            } else if (_wouldCreateCycle(m.elementId, target, parents)) {
              errors.add(
                'CMMN reparenting "${m.elementId}" into "$target" creates a stage cycle.',
              );
            }
          }
          parents[m.elementId] = target;

        case CreateConnectionMutation():
          if (deletedIds.contains(m.sourceId) || deletedIds.contains(m.targetId)) {
            errors.add(
              'CMMN link "${m.connectionId}" references a deleted element.',
            );
          } else if (hasBaseState &&
              (!knownIds.contains(m.sourceId) || !knownIds.contains(m.targetId))) {
            errors.add(
              'CMMN link "${m.connectionId}" references a missing element.',
            );
          }
          if (m.connectionType == CmmnSceneBuilder.onPartType) {
            final sentryId = m.properties['sentryId'] as String?;
            if (sentryId != null &&
                (deletedIds.contains(sentryId) ||
                    (hasBaseState && !sentryIds.contains(sentryId)))) {
              errors.add(
                'CMMN onPart "${m.connectionId}" references invalid sentry "$sentryId".',
              );
            }
          }
          trackCommitted(m);

        case DeleteElementMutation():
          trackCommitted(m);

        default:
          break;
      }
    }

    return CollabValidationResult(structuralErrors: errors);
  }

  static bool _wouldCreateCycle(
    String elementId,
    String newParentId,
    Map<String, String?> parents,
  ) {
    final visited = <String>{elementId};
    String? cur = newParentId;
    while (cur != null) {
      if (!visited.add(cur)) return true;
      cur = parents[cur];
    }
    return false;
  }
}
