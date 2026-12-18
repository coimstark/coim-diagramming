import 'package:meta/meta.dart';

import '../protocol/collab_types.dart';

/// Deterministic outcome classification for reconciling a local mutation or
/// selective undo against committed authoritative server operations.
enum CollabResolutionStatus { accepted, rebased, merged, rejected, superseded }

/// Reason codes surfaced to users and UI conflict banners.
enum CollabConflictReason {
  samePropertyConflict,
  elementDeleted,
  endpointDeleted,
  moveConflict,
  invalidContainment,
  parentDeleted,
  idCollision,
  connectionRewireConflict,
  templatePropertyConflict,
  undoSuperseded,
}

/// User-visible recoverable conflict record kept when a local offline edit or
/// undo cannot be applied cleanly on top of authoritative server state.
@immutable
final class CollabConflictRecord {
  const CollabConflictRecord({
    required this.conflictId,
    required this.opId,
    required this.reason,
    required this.message,
    required this.localMutation,
    this.elementId,
    this.conflictingServerOpId,
    this.conflictingProperties = const <String>[],
    this.serverRevision,
    required this.createdAtUtc,
  });

  final String conflictId;
  final String opId;
  final CollabConflictReason reason;
  final String message;
  final CollabMutation localMutation;
  final String? elementId;
  final String? conflictingServerOpId;
  final List<String> conflictingProperties;
  final int? serverRevision;
  final DateTime createdAtUtc;

  Map<String, Object?> toJson() => <String, Object?>{
    'conflictId': conflictId,
    'opId': opId,
    'reason': reason.name,
    'message': message,
    'localMutation': localMutation.toJson(),
    if (elementId != null) 'elementId': elementId,
    if (conflictingServerOpId != null)
      'conflictingServerOpId': conflictingServerOpId,
    if (conflictingProperties.isNotEmpty)
      'conflictingProperties': conflictingProperties,
    if (serverRevision != null) 'serverRevision': serverRevision,
    'createdAtUtc': createdAtUtc.toUtc().toIso8601String(),
  };
}

/// Output of rebasing a pending local operation against committed server ops.
@immutable
final class CollabRebaseResult {
  const CollabRebaseResult({
    required this.status,
    required this.rebasedOperation,
    this.conflicts = const <CollabConflictRecord>[],
  });

  final CollabResolutionStatus status;
  final CollabOperation? rebasedOperation;
  final List<CollabConflictRecord> conflicts;

  bool get hasConflicts => conflicts.isNotEmpty;
}

/// Output of preparing a selective per-user undo operation.
@immutable
final class CollabUndoResolution {
  const CollabUndoResolution({
    required this.status,
    this.undoMutations = const <CollabMutation>[],
    this.conflicts = const <CollabConflictRecord>[],
  });

  final CollabResolutionStatus status;
  final List<CollabMutation> undoMutations;
  final List<CollabConflictRecord> conflicts;

  bool get canUndo => undoMutations.isNotEmpty;
}

/// Deterministic, domain-independent conflict resolver implementing all 10
/// semantic collaboration policies without falling back to whole-document LWW.
final class CollabConflictResolver {
  const CollabConflictResolver();

  /// Rebases [localOp] over authoritative [concurrentServerOps] committed
  /// after `localOp.baseRevision`, starting from [currentParentMap] and
  /// [existingElementIds] on the authoritative document state.
  CollabRebaseResult rebaseOperation({
    required CollabOperation localOp,
    required List<CollabOperation> concurrentServerOps,
    required Set<String> existingElementIds,
    required Map<String, String?> currentParentMap,
    int? targetRevision,
  }) {
    if (concurrentServerOps.isEmpty) {
      return CollabRebaseResult(
        status: CollabResolutionStatus.accepted,
        rebasedOperation: targetRevision != null
            ? localOp.copyWith(baseRevision: targetRevision)
            : localOp,
      );
    }

    final deletedIds = <String>{};
    final renamedIds = <String, String>{};
    final serverPropsByElement = <String, Set<String>>{};
    final serverTemplatePropsByElement = <String, Set<String>>{};
    final serverMoves = <String, String>{};
    final serverRewires = <String, String>{};
    final serverOpByElement = <String, String>{};

    final liveIds = Set<String>.of(existingElementIds);
    final parentMap = Map<String, String?>.of(currentParentMap);

    for (final sOp in concurrentServerOps) {
      for (final sm in sOp.mutations) {
        switch (sm) {
          case final DeleteElementMutation sm:
            deletedIds.add(sm.elementId);
            deletedIds.addAll(sm.cascadeChildIds);
            liveIds.remove(sm.elementId);
            parentMap.remove(sm.elementId);
            for (final cid in sm.cascadeChildIds) {
              liveIds.remove(cid);
              parentMap.remove(cid);
            }
            serverOpByElement[sm.elementId] = sOp.opId;
          case final UpdateIdMutation sm:
            renamedIds[sm.oldId] = sm.newId;
            liveIds.remove(sm.oldId);
            liveIds.add(sm.newId);
            final p = parentMap.remove(sm.oldId);
            if (p != null) parentMap[sm.newId] = p;
            for (final entry in parentMap.entries.toList()) {
              if (entry.value == sm.oldId) {
                parentMap[entry.key] = sm.newId;
              }
            }
            serverOpByElement[sm.newId] = sOp.opId;
          case final CreateElementMutation sm:
            liveIds.add(sm.elementId);
            parentMap[sm.elementId] = sm.parentId;
          case final ReparentElementMutation sm:
            parentMap[sm.elementId] = sm.newParentId;
          case final UpdatePropertiesMutation sm:
            serverPropsByElement
                .putIfAbsent(sm.elementId, () => <String>{})
                .addAll(sm.properties.keys);
            serverOpByElement[sm.elementId] = sOp.opId;
          case final ApplyTemplateMutation sm:
            serverTemplatePropsByElement
                .putIfAbsent(sm.elementId, () => <String>{})
                .addAll(sm.boundProperties.keys);
            serverOpByElement[sm.elementId] = sOp.opId;
          case final MoveElementMutation sm:
            serverMoves[sm.elementId] = sOp.opId;
            if (sm.newParentId != null) {
              parentMap[sm.elementId] = sm.newParentId;
            }
          case final ReconnectConnectionMutation sm:
            serverRewires[sm.connectionId] = sOp.opId;
          case ResizeElementMutation():
          case CreateConnectionMutation():
          case UpdateWaypointsMutation():
          case ReplaceElementMutation():
          case DomainCustomMutation():
            break;
        }
      }
    }

    final resolvedMutations = <CollabMutation>[];
    final conflicts = <CollabConflictRecord>[];
    var sawMerge = false;
    var sawRebase = false;
    var conflictSeq = 0;

    CollabConflictRecord makeConflict(
      CollabConflictReason reason,
      String message,
      CollabMutation localMut, {
      String? elementId,
      String? serverOpId,
      List<String> props = const <String>[],
    }) {
      conflictSeq++;
      return CollabConflictRecord(
        conflictId: '${localOp.opId}_c$conflictSeq',
        opId: localOp.opId,
        reason: reason,
        message: message,
        localMutation: localMut,
        elementId: elementId,
        conflictingServerOpId: serverOpId,
        conflictingProperties: props,
        serverRevision: targetRevision,
        createdAtUtc: DateTime.now().toUtc(),
      );
    }

    for (final raw in localOp.mutations) {
      // Policy 6: rewrite references affected by concurrent UpdateIdMutation.
      var m = raw;
      renamedIds.forEach((oldId, newId) {
        final rewritten = m.rewriteId(oldId, newId);
        if (!identical(rewritten, m)) {
          sawRebase = true;
          m = rewritten;
        }
      });

      final mut = m;
      switch (mut) {
        // Policy 8: container deletion vs child creation.
        case CreateElementMutation():
          if (deletedIds.contains(mut.parentId) ||
              (mut.parentId.isNotEmpty &&
                  currentParentMap.containsKey(mut.parentId) &&
                  !liveIds.contains(mut.parentId))) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.parentDeleted,
                'Cannot create "${mut.elementId}" inside deleted container "${mut.parentId}".',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.parentId],
              ),
            );
            continue;
          }
          if (mut.hostId != null && deletedIds.contains(mut.hostId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Cannot attach "${mut.elementId}" to deleted host "${mut.hostId}".',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.hostId],
              ),
            );
            continue;
          }
          if (liveIds.contains(mut.elementId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.idCollision,
                'Element ID "${mut.elementId}" already exists.',
                raw,
                elementId: mut.elementId,
              ),
            );
            continue;
          }
          liveIds.add(mut.elementId);
          parentMap[mut.elementId] = mut.parentId;
          resolvedMutations.add(mut);

        // Policy 1 + 2 + 9: property edits vs delete vs same-key vs template.
        case UpdatePropertiesMutation():
          if (deletedIds.contains(mut.elementId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Element "${mut.elementId}" was deleted by another participant.',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.elementId],
              ),
            );
            continue;
          }
          final serverKeys =
              serverPropsByElement[mut.elementId] ?? const <String>{};
          final templateKeys =
              serverTemplatePropsByElement[mut.elementId] ?? const <String>{};
          final overlappingTemplate = mut.properties.keys
              .where(templateKeys.contains)
              .toList();
          final overlappingProps = mut.properties.keys
              .where((k) => serverKeys.contains(k) && !templateKeys.contains(k))
              .toList();

          if (overlappingTemplate.isNotEmpty || overlappingProps.isNotEmpty) {
            final nonConflicting = Map<String, Object?>.of(mut.properties)
              ..removeWhere(
                (k, _) => serverKeys.contains(k) || templateKeys.contains(k),
              );
            if (overlappingTemplate.isNotEmpty) {
              conflicts.add(
                makeConflict(
                  CollabConflictReason.templatePropertyConflict,
                  'Template applied concurrently on "${mut.elementId}" overwrote '
                  '${overlappingTemplate.join(', ')}.',
                  raw,
                  elementId: mut.elementId,
                  serverOpId: serverOpByElement[mut.elementId],
                  props: overlappingTemplate,
                ),
              );
            }
            if (overlappingProps.isNotEmpty) {
              conflicts.add(
                makeConflict(
                  CollabConflictReason.samePropertyConflict,
                  'Concurrent edit on "${mut.elementId}" modified '
                  '${overlappingProps.join(', ')}.',
                  raw,
                  elementId: mut.elementId,
                  serverOpId: serverOpByElement[mut.elementId],
                  props: overlappingProps,
                ),
              );
            }
            if (nonConflicting.isNotEmpty) {
              sawMerge = true;
              resolvedMutations.add(
                UpdatePropertiesMutation(
                  elementId: mut.elementId,
                  properties: nonConflicting,
                  previousProperties: mut.previousProperties,
                ),
              );
            }
          } else {
            if (serverKeys.isNotEmpty || templateKeys.isNotEmpty) {
              sawMerge = true;
            }
            resolvedMutations.add(mut);
          }

        // Policy 9: template apply vs concurrent property edits.
        case ApplyTemplateMutation():
          if (deletedIds.contains(mut.elementId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Cannot apply template to deleted element "${mut.elementId}".',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.elementId],
              ),
            );
            continue;
          }
          final serverKeys =
              serverPropsByElement[mut.elementId] ?? const <String>{};
          final overlap = mut.boundProperties.keys
              .where(serverKeys.contains)
              .toList();
          if (overlap.isNotEmpty) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.templatePropertyConflict,
                'Template "${mut.templateId}" overlaps concurrently edited '
                'properties on "${mut.elementId}": ${overlap.join(', ')}.',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.elementId],
                props: overlap,
              ),
            );
            final remaining = Map<String, Object?>.of(mut.boundProperties)
              ..removeWhere((k, _) => serverKeys.contains(k));
            resolvedMutations.add(
              ApplyTemplateMutation(
                elementId: mut.elementId,
                templateId: mut.templateId,
                templateVersion: mut.templateVersion,
                boundProperties: remaining,
              ),
            );
            sawMerge = true;
          } else {
            resolvedMutations.add(mut);
          }

        // Policy 3: delete vs create connection.
        case CreateConnectionMutation():
          if (deletedIds.contains(mut.sourceId) ||
              deletedIds.contains(mut.targetId)) {
            final missing = deletedIds.contains(mut.sourceId)
                ? mut.sourceId
                : mut.targetId;
            conflicts.add(
              makeConflict(
                CollabConflictReason.endpointDeleted,
                'Cannot connect "${mut.connectionId}": endpoint "$missing" was deleted.',
                raw,
                elementId: mut.connectionId,
                serverOpId: serverOpByElement[missing],
              ),
            );
            continue;
          }
          if (deletedIds.contains(mut.parentId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.parentDeleted,
                'Cannot create connection "${mut.connectionId}" in deleted container "${mut.parentId}".',
                raw,
                elementId: mut.connectionId,
                serverOpId: serverOpByElement[mut.parentId],
              ),
            );
            continue;
          }
          liveIds.add(mut.connectionId);
          resolvedMutations.add(mut);

        // Policy 3 + 7: delete vs reconnect & concurrent rewire.
        case ReconnectConnectionMutation():
          if (deletedIds.contains(mut.connectionId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Connection "${mut.connectionId}" was deleted.',
                raw,
                elementId: mut.connectionId,
                serverOpId: serverOpByElement[mut.connectionId],
              ),
            );
            continue;
          }
          if (deletedIds.contains(mut.newSourceId) ||
              deletedIds.contains(mut.newTargetId)) {
            final missing = deletedIds.contains(mut.newSourceId)
                ? mut.newSourceId
                : mut.newTargetId;
            conflicts.add(
              makeConflict(
                CollabConflictReason.endpointDeleted,
                'Cannot rewire "${mut.connectionId}": endpoint "$missing" was deleted.',
                raw,
                elementId: mut.connectionId,
                serverOpId: serverOpByElement[missing],
              ),
            );
            continue;
          }
          if (serverRewires.containsKey(mut.connectionId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.connectionRewireConflict,
                'Connection "${mut.connectionId}" was concurrently rewired by another participant.',
                raw,
                elementId: mut.connectionId,
                serverOpId: serverRewires[mut.connectionId],
              ),
            );
            continue;
          }
          resolvedMutations.add(mut);

        // Policy 2 + 4: delete vs move & concurrent move-vs-move (move+resize merges cleanly).
        case MoveElementMutation():
          if (deletedIds.contains(mut.elementId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Element "${mut.elementId}" was deleted.',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.elementId],
              ),
            );
            continue;
          }
          if (mut.newParentId != null &&
              (deletedIds.contains(mut.newParentId) ||
                  _wouldCreateCycle(
                    mut.elementId,
                    mut.newParentId!,
                    parentMap,
                  ))) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.invalidContainment,
                'Moving "${mut.elementId}" into "${mut.newParentId}" creates invalid containment.',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.newParentId],
              ),
            );
            continue;
          }
          if (serverMoves.containsKey(mut.elementId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.moveConflict,
                'Element "${mut.elementId}" was concurrently moved by another participant.',
                raw,
                elementId: mut.elementId,
                serverOpId: serverMoves[mut.elementId],
              ),
            );
            continue;
          }
          if (mut.newParentId != null) {
            parentMap[mut.elementId] = mut.newParentId;
          }
          resolvedMutations.add(mut);

        // Policy 2 + 4: resize composes cleanly with concurrent move.
        case ResizeElementMutation():
          if (deletedIds.contains(mut.elementId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Element "${mut.elementId}" was deleted.',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.elementId],
              ),
            );
            continue;
          }
          if (serverMoves.containsKey(mut.elementId)) {
            sawMerge = true;
          }
          resolvedMutations.add(mut);

        // Policy 5: reparent cycle prevention and deleted parent rejection.
        case ReparentElementMutation():
          if (deletedIds.contains(mut.elementId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Element "${mut.elementId}" was deleted.',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.elementId],
              ),
            );
            continue;
          }
          if (deletedIds.contains(mut.newParentId) ||
              _wouldCreateCycle(mut.elementId, mut.newParentId, parentMap)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.invalidContainment,
                'Reparenting "${mut.elementId}" into "${mut.newParentId}" is invalid or creates a cycle.',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.newParentId],
              ),
            );
            continue;
          }
          parentMap[mut.elementId] = mut.newParentId;
          resolvedMutations.add(mut);

        // Policy 6: concurrent ID collision check.
        case UpdateIdMutation():
          if (deletedIds.contains(mut.oldId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Element "${mut.oldId}" was deleted.',
                raw,
                elementId: mut.oldId,
                serverOpId: serverOpByElement[mut.oldId],
              ),
            );
            continue;
          }
          if (liveIds.contains(mut.newId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.idCollision,
                'Target ID "${mut.newId}" is already in use.',
                raw,
                elementId: mut.oldId,
              ),
            );
            continue;
          }
          liveIds.remove(mut.oldId);
          liveIds.add(mut.newId);
          resolvedMutations.add(mut);

        case DeleteElementMutation():
          // Already deleted on server -> idempotently skip.
          if (deletedIds.contains(mut.elementId)) {
            sawRebase = true;
            continue;
          }
          deletedIds.add(mut.elementId);
          liveIds.remove(mut.elementId);
          resolvedMutations.add(mut);

        case UpdateWaypointsMutation():
          if (deletedIds.contains(mut.connectionId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Connection "${mut.connectionId}" was deleted.',
                raw,
                elementId: mut.connectionId,
                serverOpId: serverOpByElement[mut.connectionId],
              ),
            );
            continue;
          }
          resolvedMutations.add(mut);

        case ReplaceElementMutation():
          if (deletedIds.contains(mut.elementId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Element "${mut.elementId}" was deleted.',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.elementId],
              ),
            );
            continue;
          }
          resolvedMutations.add(mut);

        case DomainCustomMutation():
          if (mut.elementId != null && deletedIds.contains(mut.elementId)) {
            conflicts.add(
              makeConflict(
                CollabConflictReason.elementDeleted,
                'Element "${mut.elementId}" was deleted.',
                raw,
                elementId: mut.elementId,
                serverOpId: serverOpByElement[mut.elementId],
              ),
            );
            continue;
          }
          resolvedMutations.add(mut);
      }
    }

    if (resolvedMutations.isEmpty) {
      return CollabRebaseResult(
        status: conflicts.isNotEmpty
            ? CollabResolutionStatus.rejected
            : CollabResolutionStatus.superseded,
        rebasedOperation: null,
        conflicts: conflicts,
      );
    }

    final status = sawMerge
        ? CollabResolutionStatus.merged
        : (sawRebase || conflicts.isNotEmpty
              ? CollabResolutionStatus.rebased
              : CollabResolutionStatus.accepted);
    return CollabRebaseResult(
      status: status,
      rebasedOperation: localOp.copyWith(
        baseRevision: targetRevision ?? localOp.baseRevision,
        mutations: resolvedMutations,
      ),
      conflicts: conflicts,
    );
  }

  /// Policy 10: computes selective per-user undo mutations without blindly
  /// overwriting edits committed subsequently by other participants.
  CollabUndoResolution resolveSelectiveUndo({
    required CollabOperation targetOp,
    required List<CollabOperation> subsequentServerOps,
  }) {
    final inverses = targetOp.inverseMutations;
    if (inverses == null || inverses.isEmpty) {
      return const CollabUndoResolution(
        status: CollabResolutionStatus.rejected,
      );
    }

    final otherOps = subsequentServerOps
        .where((o) => o.userId != targetOp.userId)
        .toList(growable: false);

    final touchedByOthers = <String, Set<String>>{};
    final deletedOrReplacedByOthers = <String, String>{};
    for (final sOp in otherOps) {
      for (final m in sOp.mutations) {
        final tid = m.targetElementId;
        if (tid == null) continue;
        switch (m) {
          case DeleteElementMutation():
          case ReplaceElementMutation():
            deletedOrReplacedByOthers[tid] = sOp.opId;
          case final UpdatePropertiesMutation m:
            touchedByOthers
                .putIfAbsent(tid, () => <String>{})
                .addAll(m.properties.keys);
          case final ApplyTemplateMutation m:
            touchedByOthers
                .putIfAbsent(tid, () => <String>{})
                .addAll(m.boundProperties.keys);
          default:
            touchedByOthers.putIfAbsent(tid, () => <String>{}).add('*');
        }
      }
    }

    final safeUndo = <CollabMutation>[];
    final conflicts = <CollabConflictRecord>[];
    var seq = 0;

    for (final inv in inverses) {
      final tid = inv.targetElementId;
      if (tid != null && deletedOrReplacedByOthers.containsKey(tid)) {
        seq++;
        conflicts.add(
          CollabConflictRecord(
            conflictId: '${targetOp.opId}_undo_$seq',
            opId: targetOp.opId,
            reason: CollabConflictReason.undoSuperseded,
            message:
                'Undo skipped for "$tid": element was subsequently modified by another participant.',
            localMutation: inv,
            elementId: tid,
            conflictingServerOpId: deletedOrReplacedByOthers[tid],
            createdAtUtc: DateTime.now().toUtc(),
          ),
        );
        continue;
      }
      if (inv is UpdatePropertiesMutation) {
        final touched = touchedByOthers[inv.elementId] ?? const <String>{};
        final blocked = inv.properties.keys
            .where((k) => touched.contains(k))
            .toList();
        if (blocked.isNotEmpty) {
          seq++;
          conflicts.add(
            CollabConflictRecord(
              conflictId: '${targetOp.opId}_undo_$seq',
              opId: targetOp.opId,
              reason: CollabConflictReason.undoSuperseded,
              message:
                  'Selective undo preserved collaborator edits on "${inv.elementId}" (${blocked.join(', ')}).',
              localMutation: inv,
              elementId: inv.elementId,
              conflictingProperties: blocked,
              createdAtUtc: DateTime.now().toUtc(),
            ),
          );
          final safeProps = Map<String, Object?>.of(inv.properties)
            ..removeWhere((k, _) => touched.contains(k));
          if (safeProps.isNotEmpty) {
            safeUndo.add(
              UpdatePropertiesMutation(
                elementId: inv.elementId,
                properties: safeProps,
              ),
            );
          }
          continue;
        }
      } else if (tid != null &&
          (touchedByOthers[tid]?.contains('*') ?? false)) {
        seq++;
        conflicts.add(
          CollabConflictRecord(
            conflictId: '${targetOp.opId}_undo_$seq',
            opId: targetOp.opId,
            reason: CollabConflictReason.undoSuperseded,
            message:
                'Undo skipped for "$tid": element geometry/links were updated by another participant.',
            localMutation: inv,
            elementId: tid,
            createdAtUtc: DateTime.now().toUtc(),
          ),
        );
        continue;
      }
      safeUndo.add(inv);
    }

    if (safeUndo.isEmpty) {
      return CollabUndoResolution(
        status: CollabResolutionStatus.superseded,
        conflicts: conflicts,
      );
    }
    return CollabUndoResolution(
      status: conflicts.isNotEmpty
          ? CollabResolutionStatus.rebased
          : CollabResolutionStatus.accepted,
      undoMutations: safeUndo,
      conflicts: conflicts,
    );
  }

  bool _wouldCreateCycle(
    String elementId,
    String candidateParentId,
    Map<String, String?> parentMap,
  ) {
    if (elementId == candidateParentId) return true;
    String? cur = candidateParentId;
    final visited = <String>{elementId};
    while (cur != null) {
      if (!visited.add(cur)) return true;
      cur = parentMap[cur];
    }
    return false;
  }
}
