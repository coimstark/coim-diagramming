import 'package:coim_cmmn_modeler/coim_cmmn_modeler.dart';
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

/// Adapts [HeadlessCmmnModeler] to [CollabDomainAdapter] using granular,
/// invertible [CollabMutation]s while guarding remote updates off the local
/// undo/redo [CommandStack].
final class CmmnCollabAdapter implements CollabDomainAdapter {
  CmmnCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTransactionCommitted;
  }

  final HeadlessCmmnModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final int Function() _revisionProvider;

  void Function(int, List<Map<String, Object?>>, List<DiagramElement>, String)?
  _previousHook;
  void Function(CollabOperation operation)? _onLocalOp;
  bool _applyingRemote = false;
  int _seq = 0;

  @override
  String get domain => 'cmmn';

  @override
  String get snapshotFormat => 'cmmn-json';

  @override
  set onLocalOperation(void Function(CollabOperation operation)? callback) {
    _onLocalOp = callback;
  }

  @override
  String exportSnapshot() => modeler.exportJson(pretty: false);

  @override
  void importSnapshot(String serializedDocument) {
    _applyingRemote = true;
    try {
      modeler.importJson(serializedDocument);
    } finally {
      _applyingRemote = false;
    }
  }

  @override
  Set<String> elementIds() {
    final defs = modeler.definitions;
    if (defs == null) return const <String>{};
    final ids = <String>{defs.diagramId, ...defs.allIds};
    for (final c in defs.cases) {
      for (final s in c.casePlanModel.sentries) {
        for (final op in s.onParts) {
          ids.add(op.id);
        }
      }
    }
    return ids;
  }

  @override
  Map<String, String?> parentMap() {
    final defs = modeler.definitions;
    if (defs == null) return const <String, String?>{};
    final cp = defs.primaryCase.casePlanModel;
    return <String, String?>{
      cp.id: null,
      for (final p in cp.planItems) p.id: p.parentStageId ?? cp.id,
      for (final f in cp.caseFileItems) f.id: f.parentStageId ?? cp.id,
      for (final cr in cp.criteria) cr.id: cr.planItemId,
      for (final a in cp.textAnnotations) a.id: cp.id,
    };
  }

  @override
  CollabValidationResult validateOperation(CollabOperation operation) {
    final errors = <String>[];
    final defs = modeler.definitions;
    final cp = defs?.primaryCase.casePlanModel;
    final cpId = cp?.id;

    final knownIds = Set<String>.of(elementIds());
    final parents = Map<String, String?>.of(parentMap());
    final stageIds = <String>{
      for (final p in cp?.planItems ?? const <CmmnPlanItem>[])
        if (p.kind == CmmnPlanItemKind.stage) p.id,
    };
    final sentryIds = <String>{
      for (final s in cp?.sentries ?? const <CmmnSentry>[]) s.id,
    };
    final planItemIds = <String>{
      for (final p in cp?.planItems ?? const <CmmnPlanItem>[]) p.id,
    };

    for (final m in operation.mutations) {
      switch (m) {
        case CreateElementMutation():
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
          } else if (m.elementType == CmmnSceneBuilder.criterionType) {
            final ownerId =
                m.hostId ?? m.properties['planItemId'] as String? ?? '';
            final sentryRef = m.properties['sentryRef'] as String? ?? '';
            if (ownerId.isEmpty || !knownIds.contains(ownerId)) {
              errors.add(
                'CMMN criterion "${m.elementId}" references missing owner "$ownerId".',
              );
            }
            if (sentryRef.isNotEmpty && !sentryIds.contains(sentryRef)) {
              errors.add(
                'CMMN criterion "${m.elementId}" references missing sentry "$sentryRef".',
              );
            }
            parents[m.elementId] = ownerId;
          } else if (m.elementType == CmmnSceneBuilder.caseFileItemType) {
            parents[m.elementId] = m.parentId;
          }
          if (m.parentId != cpId &&
              planItemIds.contains(m.parentId) &&
              !stageIds.contains(m.parentId)) {
            errors.add(
              'CMMN element "${m.elementId}" cannot nest inside non-stage "${m.parentId}".',
            );
          }
          knownIds.add(m.elementId);
        case ReparentElementMutation():
          final nextParent = m.newParentId == cpId ? null : m.newParentId;
          if (nextParent != null) {
            if (!knownIds.contains(nextParent) || !stageIds.contains(nextParent)) {
              errors.add(
                'CMMN reparent target "$nextParent" for "${m.elementId}" is not an existing stage.',
              );
            } else if (_wouldCreateCycle(m.elementId, nextParent, parents)) {
              errors.add(
                'CMMN reparenting "${m.elementId}" into "$nextParent" creates a stage cycle.',
              );
            }
          }
          parents[m.elementId] = m.newParentId;
        case CreateConnectionMutation():
          if (!knownIds.contains(m.sourceId) || !knownIds.contains(m.targetId)) {
            errors.add(
              'CMMN connection "${m.connectionId}" references a missing element.',
            );
          }
          if (m.connectionType == CmmnSceneBuilder.onPartType) {
            final sentryId = m.properties['sentryId'] as String?;
            if (sentryId != null && !sentryIds.contains(sentryId)) {
              errors.add(
                'CMMN onPart "${m.connectionId}" references missing sentry "$sentryId".',
              );
            }
          }
          knownIds.add(m.connectionId);
        case DeleteElementMutation():
          knownIds.remove(m.elementId);
          stageIds.remove(m.elementId);
          sentryIds.remove(m.elementId);
          planItemIds.remove(m.elementId);
          parents.remove(m.elementId);
        default:
          break;
      }
    }

    return CollabValidationResult(
      structuralErrors: errors,
      lintWarnings: modeler
          .validate()
          .map((i) => '${i.ruleId}: ${i.message}')
          .toList(),
    );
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

  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    final defs = modeler.definitions;
    if (defs == null) return false;
    _applyingRemote = true;
    try {
      for (final m in operation.mutations) {
        _applyMutationDirect(defs, m);
      }
      // Rebuild scene directly and notify listeners without touching local
      // commandStack undo/redo history.
      modeler.cmmnModeling.rebuildScene();
      modeler.eventBus.fire('import.done', <String, Object?>{
        'definitions': defs,
        'remote': isRemote,
      });
      return true;
    } catch (_) {
      return false;
    } finally {
      _applyingRemote = false;
    }
  }

  void _applyMutationDirect(CmmnDefinitions defs, CollabMutation m) {
    final c = defs.primaryCase;
    final cp = c.casePlanModel;

    switch (m) {
      case CreateElementMutation():
        final props = Map<String, Object?>.of(m.properties);
        switch (m.elementType) {
          case CmmnSceneBuilder.stageType:
          case CmmnSceneBuilder.taskType:
          case CmmnSceneBuilder.milestoneType:
          case CmmnSceneBuilder.eventListenerType:
            cp.planItems.removeWhere((p) => p.id == m.elementId);
            props['id'] = m.elementId;
            props['kind'] ??= switch (m.elementType) {
              CmmnSceneBuilder.stageType => CmmnPlanItemKind.stage.name,
              CmmnSceneBuilder.milestoneType => CmmnPlanItemKind.milestone.name,
              CmmnSceneBuilder.eventListenerType =>
                CmmnPlanItemKind.eventListener.name,
              _ => CmmnPlanItemKind.task.name,
            };
            if (!props.containsKey('parentStageId')) {
              props['parentStageId'] = m.parentId == cp.id ? null : m.parentId;
            }
            props['bounds'] ??= <String, Object?>{
              'x': m.x,
              'y': m.y,
              'width': m.width,
              'height': m.height,
            };
            cp.planItems.add(CmmnPlanItem.fromJson(props));
          case CmmnSceneBuilder.caseFileItemType:
            cp.caseFileItems.removeWhere((f) => f.id == m.elementId);
            props['id'] = m.elementId;
            if (!props.containsKey('parentStageId')) {
              props['parentStageId'] = m.parentId == cp.id ? null : m.parentId;
            }
            props['bounds'] ??= <String, Object?>{
              'x': m.x,
              'y': m.y,
              'width': m.width,
              'height': m.height,
            };
            cp.caseFileItems.add(CmmnCaseFileItem.fromJson(props));
          case CmmnSceneBuilder.textAnnotationType:
            cp.textAnnotations.removeWhere((a) => a.id == m.elementId);
            props['id'] = m.elementId;
            props['bounds'] ??= <String, Object?>{
              'x': m.x,
              'y': m.y,
              'width': m.width,
              'height': m.height,
            };
            cp.textAnnotations.add(CmmnTextAnnotation.fromJson(props));
          case 'cmmn:Sentry':
            cp.sentries.removeWhere((s) => s.id == m.elementId);
            props['id'] = m.elementId;
            cp.sentries.add(CmmnSentry.fromJson(props));
          case CmmnSceneBuilder.criterionType:
            cp.criteria.removeWhere((cr) => cr.id == m.elementId);
            props['id'] = m.elementId;
            props['planItemId'] ??= m.hostId ?? m.parentId;
            if (m.width > 0 && m.height > 0 && !props.containsKey('bounds')) {
              props['bounds'] = <String, Object?>{
                'x': m.x,
                'y': m.y,
                'width': m.width,
                'height': m.height,
              };
            }
            cp.criteria.add(CmmnCriterion.fromJson(props));
          case 'cmmn:Role':
            c.roles.removeWhere((r) => r.id == m.elementId);
            props['id'] = m.elementId;
            c.roles.add(CmmnRole.fromJson(props));
        }

      case DeleteElementMutation():
        final id = m.elementId;
        final removedCriteria = cp.criteria
            .where((cr) => cr.id == id || cr.planItemId == id)
            .toList();
        cp.planItems.removeWhere((p) => p.id == id);
        for (final p in cp.planItems) {
          if (p.parentStageId == id) p.parentStageId = null;
        }
        for (final f in cp.caseFileItems) {
          if (f.parentStageId == id) f.parentStageId = null;
        }
        cp.caseFileItems.removeWhere((f) => f.id == id);
        cp.textAnnotations.removeWhere((a) => a.id == id);
        cp.criteria.removeWhere((cr) => cr.id == id || cr.planItemId == id || cr.sentryRef == id);
        for (final s in cp.sentries) {
          s.onParts.removeWhere((o) => o.id == id || o.sourceRef == id);
        }
        cp.sentries.removeWhere((s) => s.id == id);
        // Only auto-remove orphan sentries when the deleted element was not a
        // standalone sentry that still has another criterion.
        if (removedCriteria.isNotEmpty) {
          final maybeOrphans = removedCriteria.map((cr) => cr.sentryRef).toSet();
          cp.sentries.removeWhere(
            (s) =>
                maybeOrphans.contains(s.id) &&
                !cp.criteria.any((cr) => cr.sentryRef == s.id),
          );
        }
        cp.associations.removeWhere(
          (a) => a.id == id || a.sourceRef == id || a.targetRef == id,
        );
        if (c.roles.any((r) => r.id == id)) {
          c.roles.removeWhere((r) => r.id == id);
          for (final p in cp.planItems) {
            if (p.roleId == id) p.roleId = null;
          }
        }

      case CreateConnectionMutation():
        if (m.connectionType == CmmnSceneBuilder.onPartType) {
          final sentryId = m.properties['sentryId'] as String?;
          final targetCriterion = cp.criterionById(m.targetId);
          final resolvedSentryId = sentryId ?? targetCriterion?.sentryRef;
          final sentry = resolvedSentryId == null
              ? null
              : cp.sentryById(resolvedSentryId);
          if (sentry != null) {
            sentry.onParts.removeWhere((op) => op.id == m.connectionId);
            sentry.onParts.add(
              CmmnPlanItemOnPart(
                id: m.connectionId,
                sourceRef: m.sourceId,
                standardEvent: CmmnStandardEvent.values.firstWhere(
                  (e) => e.name == m.properties['standardEvent'],
                  orElse: () => CmmnStandardEvent.complete,
                ),
                waypoints: m.waypoints
                    .map((w) => CmmnWaypoint(w.x, w.y))
                    .toList(),
              ),
            );
          }
        } else if (m.connectionType == CmmnSceneBuilder.associationType) {
          cp.associations.removeWhere((a) => a.id == m.connectionId);
          cp.associations.add(
            CmmnAssociation(
              id: m.connectionId,
              sourceRef: m.sourceId,
              targetRef: m.targetId,
              isDiscretionaryLink:
                  (m.properties['isDiscretionaryLink'] as bool?) ?? false,
              waypoints: m.waypoints
                  .map((w) => CmmnWaypoint(w.x, w.y))
                  .toList(),
            ),
          );
        }

      case ReparentElementMutation():
        final nextParent = m.newParentId == cp.id ? null : m.newParentId;
        final pi = cp.planItemById(m.elementId);
        if (pi != null) {
          pi.parentStageId = nextParent;
          break;
        }
        final f = cp.caseFileItemById(m.elementId);
        if (f != null) {
          f.parentStageId = nextParent;
        }

      case UpdatePropertiesMutation():
        _applyProperties(defs, m.elementId, m.properties);

      case MoveElementMutation():
        _moveElementTree(cp, m.elementId, m.dx, m.dy);

      case ResizeElementMutation():
        defs.setBounds(
          m.elementId,
          CmmnBounds(
            x: m.bounds.x,
            y: m.bounds.y,
            width: m.bounds.width,
            height: m.bounds.height,
          ),
        );

      case DomainCustomMutation():
        if (m.action == 'documentReplace' && m.payload['json'] is String) {
          final next = const CmmnJsonCodec().decode(m.payload['json']! as String);
          defs
            ..name = next.name
            ..cases.clear()
            ..cases.addAll(next.cases)
            ..extensionAttributes.clear()
            ..extensionAttributes.addAll(next.extensionAttributes)
            ..preservedUnknownXml.clear()
            ..preservedUnknownXml.addAll(next.preservedUnknownXml);
        } else if (m.action == 'updateOnPart' && m.elementId != null) {
          for (final s in cp.sentries) {
            for (final op in s.onParts) {
              if (op.id == m.elementId) {
                final ev = m.payload['standardEvent'] as String?;
                if (ev != null) {
                  op.standardEvent = CmmnStandardEvent.values.firstWhere(
                    (e) => e.name == ev,
                    orElse: () => op.standardEvent,
                  );
                }
                final src = m.payload['sourceRef'] as String?;
                if (src != null) op.sourceRef = src;
              }
            }
          }
        }

      default:
        break;
    }
  }

  void _moveElementTree(
    CmmnCasePlanModel cp,
    String rootId,
    double dx,
    double dy,
  ) {
    final visited = <String>{};
    void shift(String id) {
      if (!visited.add(id)) return;
      final pi = cp.planItemById(id);
      if (pi != null) {
        if (pi.bounds != null) {
          pi.bounds = CmmnBounds(
            x: pi.bounds!.x + dx,
            y: pi.bounds!.y + dy,
            width: pi.bounds!.width,
            height: pi.bounds!.height,
          );
        }
        for (final cr in cp.criteria.where((c) => c.planItemId == id)) {
          if (cr.bounds != null) {
            cr.bounds = CmmnBounds(
              x: cr.bounds!.x + dx,
              y: cr.bounds!.y + dy,
              width: cr.bounds!.width,
              height: cr.bounds!.height,
            );
          }
        }
        if (pi.kind == CmmnPlanItemKind.stage) {
          for (final ch in cp.planItems.where((p) => p.parentStageId == id)) {
            shift(ch.id);
          }
          for (final f in cp.caseFileItems.where((f) => f.parentStageId == id)) {
            if (f.bounds != null) {
              f.bounds = CmmnBounds(
                x: f.bounds!.x + dx,
                y: f.bounds!.y + dy,
                width: f.bounds!.width,
                height: f.bounds!.height,
              );
            }
          }
        }
        return;
      }
      final f = cp.caseFileItemById(id);
      if (f?.bounds != null) {
        f!.bounds = CmmnBounds(
          x: f.bounds!.x + dx,
          y: f.bounds!.y + dy,
          width: f.bounds!.width,
          height: f.bounds!.height,
        );
        return;
      }
      for (final a in cp.textAnnotations) {
        if (a.id == id && a.bounds != null) {
          a.bounds = CmmnBounds(
            x: a.bounds!.x + dx,
            y: a.bounds!.y + dy,
            width: a.bounds!.width,
            height: a.bounds!.height,
          );
          return;
        }
      }
      if (cp.id == id && cp.bounds != null) {
        cp.bounds = CmmnBounds(
          x: cp.bounds!.x + dx,
          y: cp.bounds!.y + dy,
          width: cp.bounds!.width,
          height: cp.bounds!.height,
        );
      }
    }

    shift(rootId);
  }

  void _applyProperties(
    CmmnDefinitions defs,
    String id,
    Map<String, Object?> props,
  ) {
    final c = defs.primaryCase;
    final cp = c.casePlanModel;
    final el = defs.elementById(id);
    switch (el) {
      case final CmmnPlanItem pi:
        if (props.containsKey('name')) pi.name = (props['name'] as String?) ?? '';
        if (props.containsKey('taskKind')) {
          pi.taskKind = CmmnTaskKind.values.firstWhere(
            (k) => k.name == props['taskKind'],
            orElse: () => pi.taskKind,
          );
        }
        if (props.containsKey('eventListenerKind')) {
          pi.eventListenerKind = CmmnEventListenerKind.values.firstWhere(
            (k) => k.name == props['eventListenerKind'],
            orElse: () => pi.eventListenerKind,
          );
        }
        if (props.containsKey('isDiscretionary')) {
          pi.isDiscretionary = (props['isDiscretionary'] as bool?) ?? false;
        }
        if (props.containsKey('isBlocking')) {
          pi.isBlocking = (props['isBlocking'] as bool?) ?? true;
        }
        if (props.containsKey('roleId')) {
          pi.roleId = props['roleId'] as String?;
        }
        if (props.containsKey('processOrDecisionRef')) {
          pi.processOrDecisionRef = props['processOrDecisionRef'] as String?;
        }
        if (props.containsKey('timerExpression')) {
          pi.timerExpression = props['timerExpression'] as String?;
        }
        if (props.containsKey('collapsed')) {
          pi.collapsed = (props['collapsed'] as bool?) ?? false;
        }
        if (props.containsKey('description')) {
          pi.description = (props['description'] as String?) ?? '';
        }
        final ic = props['itemControl'];
        if (ic is Map<String, Object?>) {
          pi.itemControl = CmmnItemControl.fromJson(ic);
        }
      case final CmmnCaseFileItem f:
        if (props.containsKey('name')) f.name = (props['name'] as String?) ?? '';
        if (props.containsKey('definitionType')) {
          f.definitionType = (props['definitionType'] as String?) ?? 'document';
        }
        if (props.containsKey('multiplicity')) {
          f.multiplicity = (props['multiplicity'] as String?) ?? 'Unspecified';
        }
      case final CmmnTextAnnotation a:
        if (props.containsKey('text')) a.text = (props['text'] as String?) ?? '';
      case final CmmnCasePlanModel m:
        if (props.containsKey('name')) m.name = (props['name'] as String?) ?? '';
        if (props.containsKey('autoComplete')) {
          m.autoComplete = (props['autoComplete'] as bool?) ?? false;
        }
      case final CmmnRole r:
        if (props.containsKey('name')) r.name = (props['name'] as String?) ?? '';
      case final CmmnSentry s:
        if (props.containsKey('name')) s.name = (props['name'] as String?) ?? '';
        if (props.containsKey('ifPart')) s.ifPart = props['ifPart'] as String?;
        if (props['onParts'] is List) {
          final nextOnParts = (props['onParts']! as List)
              .whereType<Map<String, Object?>>()
              .map(CmmnPlanItemOnPart.fromJson)
              .toList();
          s.onParts
            ..clear()
            ..addAll(nextOnParts);
        }
      case final CmmnCriterion cr:
        if (props.containsKey('kind')) {
          cr.kind = props['kind'] == 'exit'
              ? CmmnCriterionKind.exit
              : CmmnCriterionKind.entry;
        }
        if (props.containsKey('planItemId')) {
          cr.planItemId = (props['planItemId'] as String?) ?? cr.planItemId;
        }
        if (props.containsKey('sentryRef')) {
          cr.sentryRef = (props['sentryRef'] as String?) ?? cr.sentryRef;
        }
      case final CmmnCase k:
        if (props.containsKey('name')) k.name = (props['name'] as String?) ?? '';
      default:
        // Check if id matches an onPart inside any sentry.
        for (final s in cp.sentries) {
          for (final op in s.onParts) {
            if (op.id == id) {
              if (props.containsKey('standardEvent')) {
                op.standardEvent = CmmnStandardEvent.values.firstWhere(
                  (e) => e.name == props['standardEvent'],
                  orElse: () => op.standardEvent,
                );
              }
              if (props.containsKey('sourceRef')) {
                op.sourceRef = (props['sourceRef'] as String?) ?? op.sourceRef;
              }
              return;
            }
          }
        }
        break;
    }
  }

  void _handleTransactionCommitted(
    int txId,
    List<Map<String, Object?>> actions,
    List<DiagramElement> dirtyElements,
    String trigger,
  ) {
    _previousHook?.call(txId, actions, dirtyElements, trigger);
    if (_applyingRemote || _onLocalOp == null || trigger == 'undo') return;

    final hasBulkMove = actions.any((a) => a['command'] == 'elements.move');
    final muts = <CollabMutation>[];
    final inverses = <CollabMutation>[];
    for (final act in actions) {
      final cmd = act['command'] as String? ?? '';
      if (hasBulkMove && cmd == 'shape.move') continue;
      final ctx = act['context'] as Map<String, Object?>? ?? const {};
      if (cmd == 'cmmn.model.mutate') {
        final before = ctx['__before'];
        final after = ctx['__after'];
        if (before is CmmnDefinitions && after is CmmnDefinitions) {
          _diffDefinitions(before, after, muts, inverses);
        }
      } else if (cmd == 'elements.move' || cmd == 'shape.move') {
        final delta = ctx['delta'];
        final shape = ctx['shape'];
        final shapes = ctx['shapes'];
        if (delta is DiagramPoint) {
          final targets = shape is DiagramShape
              ? <DiagramShape>[shape]
              : (shapes is Iterable
                    ? shapes.whereType<DiagramShape>().toList()
                    : const <DiagramShape>[]);
          for (final s in targets) {
            muts.add(MoveElementMutation(elementId: s.id, dx: delta.x, dy: delta.y));
            inverses.add(
              MoveElementMutation(elementId: s.id, dx: -delta.x, dy: -delta.y),
            );
          }
        }
      } else if (cmd == 'shape.resize') {
        final shape = ctx['shape'];
        final nb = ctx['newBounds'];
        final ob = ctx['oldBounds'];
        if (shape is DiagramShape && nb is DiagramRect) {
          final nextRect = CollabRect(nb.x, nb.y, nb.width, nb.height);
          final prevRect = ob is DiagramRect
              ? CollabRect(ob.x, ob.y, ob.width, ob.height)
              : null;
          muts.add(
            ResizeElementMutation(
              elementId: shape.id,
              bounds: nextRect,
              previousBounds: prevRect,
            ),
          );
          if (prevRect != null) {
            inverses.add(
              ResizeElementMutation(
                elementId: shape.id,
                bounds: prevRect,
                previousBounds: nextRect,
              ),
            );
          }
        }
      }
    }
    if (muts.isEmpty) return;

    _onLocalOp?.call(
      CollabOperation(
        opId: '${clientId}_cmmn_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
        clientId: clientId,
        userId: userId,
        documentId: documentId,
        baseRevision: _revisionProvider(),
        timestampUtc: DateTime.now().toUtc(),
        mutations: muts,
        inverseMutations: inverses.isEmpty ? null : inverses,
        metadata: <String, Object?>{'txId': txId, 'trigger': trigger},
      ),
    );
  }

  void _diffDefinitions(
    CmmnDefinitions beforeDefs,
    CmmnDefinitions afterDefs,
    List<CollabMutation> muts,
    List<CollabMutation> inverses,
  ) {
    final beforeCase = beforeDefs.primaryCase;
    final afterCase = afterDefs.primaryCase;
    final beforeCp = beforeCase.casePlanModel;
    final afterCp = afterCase.casePlanModel;
    final cpId = afterCp.id;

    final creates = <CollabMutation>[];
    final createInvs = <CollabMutation>[];
    final updates = <CollabMutation>[];
    final updateInvs = <CollabMutation>[];
    final deletes = <CollabMutation>[];
    final deleteInvs = <CollabMutation>[];

    // 1. Roles
    final beforeRoles = {for (final r in beforeCase.roles) r.id: r};
    final afterRoles = {for (final r in afterCase.roles) r.id: r};
    for (final r in afterCase.roles) {
      final prev = beforeRoles[r.id];
      if (prev == null) {
        creates.add(
          CreateElementMutation(
            elementId: r.id,
            elementType: 'cmmn:Role',
            parentId: afterCase.id,
            x: 0,
            y: 0,
            width: 0,
            height: 0,
            properties: r.toJson(),
          ),
        );
        createInvs.add(DeleteElementMutation(elementId: r.id));
      } else if (prev.name != r.name) {
        updates.add(
          UpdatePropertiesMutation(
            elementId: r.id,
            properties: <String, Object?>{'name': r.name},
            previousProperties: <String, Object?>{'name': prev.name},
          ),
        );
        updateInvs.add(
          UpdatePropertiesMutation(
            elementId: r.id,
            properties: <String, Object?>{'name': prev.name},
            previousProperties: <String, Object?>{'name': r.name},
          ),
        );
      }
    }
    for (final r in beforeCase.roles) {
      if (!afterRoles.containsKey(r.id)) {
        deletes.add(DeleteElementMutation(elementId: r.id));
        deleteInvs.add(
          CreateElementMutation(
            elementId: r.id,
            elementType: 'cmmn:Role',
            parentId: beforeCase.id,
            x: 0,
            y: 0,
            width: 0,
            height: 0,
            properties: r.toJson(),
          ),
        );
      }
    }

    // 2. CasePlanModel properties / bounds
    if (beforeCp.name != afterCp.name ||
        beforeCp.autoComplete != afterCp.autoComplete) {
      final nextProps = <String, Object?>{};
      final prevProps = <String, Object?>{};
      if (beforeCp.name != afterCp.name) {
        nextProps['name'] = afterCp.name;
        prevProps['name'] = beforeCp.name;
      }
      if (beforeCp.autoComplete != afterCp.autoComplete) {
        nextProps['autoComplete'] = afterCp.autoComplete;
        prevProps['autoComplete'] = beforeCp.autoComplete;
      }
      updates.add(
        UpdatePropertiesMutation(
          elementId: cpId,
          properties: nextProps,
          previousProperties: prevProps,
        ),
      );
      updateInvs.add(
        UpdatePropertiesMutation(
          elementId: cpId,
          properties: prevProps,
          previousProperties: nextProps,
        ),
      );
    }
    _diffBounds(beforeCp.id, beforeCp.bounds, afterCp.bounds, updates, updateInvs);

    // 3. Plan items (ordered parent-first for creates)
    final beforePlans = {for (final p in beforeCp.planItems) p.id: p};
    final afterPlans = {for (final p in afterCp.planItems) p.id: p};
    final orderedAfterPlans = <CmmnPlanItem>[
      ...afterCp.planItems.where((p) => p.kind == CmmnPlanItemKind.stage),
      ...afterCp.planItems.where((p) => p.kind != CmmnPlanItemKind.stage),
    ];
    for (final p in orderedAfterPlans) {
      final prev = beforePlans[p.id];
      final type = switch (p.kind) {
        CmmnPlanItemKind.stage => CmmnSceneBuilder.stageType,
        CmmnPlanItemKind.task => CmmnSceneBuilder.taskType,
        CmmnPlanItemKind.milestone => CmmnSceneBuilder.milestoneType,
        CmmnPlanItemKind.eventListener => CmmnSceneBuilder.eventListenerType,
      };
      if (prev == null) {
        final b = p.bounds ?? CmmnBounds(x: 90, y: 100, width: 140, height: 80);
        creates.add(
          CreateElementMutation(
            elementId: p.id,
            elementType: type,
            parentId: p.parentStageId ?? cpId,
            x: b.x,
            y: b.y,
            width: b.width,
            height: b.height,
            properties: p.toJson(),
          ),
        );
        createInvs.add(DeleteElementMutation(elementId: p.id));
      } else {
        if (prev.parentStageId != p.parentStageId) {
          updates.add(
            ReparentElementMutation(
              elementId: p.id,
              newParentId: p.parentStageId ?? cpId,
              previousParentId: prev.parentStageId ?? cpId,
            ),
          );
          updateInvs.add(
            ReparentElementMutation(
              elementId: p.id,
              newParentId: prev.parentStageId ?? cpId,
              previousParentId: p.parentStageId ?? cpId,
            ),
          );
        }
        final nextProps = <String, Object?>{};
        final prevProps = <String, Object?>{};
        void cmp(String key, Object? oldV, Object? newV) {
          if (!_deepEqual(oldV, newV)) {
            nextProps[key] = newV;
            prevProps[key] = oldV;
          }
        }
        cmp('name', prev.name, p.name);
        cmp('taskKind', prev.taskKind.name, p.taskKind.name);
        cmp('eventListenerKind', prev.eventListenerKind.name, p.eventListenerKind.name);
        cmp('isDiscretionary', prev.isDiscretionary, p.isDiscretionary);
        cmp('isBlocking', prev.isBlocking, p.isBlocking);
        cmp('roleId', prev.roleId, p.roleId);
        cmp('processOrDecisionRef', prev.processOrDecisionRef, p.processOrDecisionRef);
        cmp('timerExpression', prev.timerExpression, p.timerExpression);
        cmp('collapsed', prev.collapsed, p.collapsed);
        cmp('description', prev.description, p.description);
        cmp('itemControl', prev.itemControl.toJson(), p.itemControl.toJson());
        if (nextProps.isNotEmpty) {
          updates.add(
            UpdatePropertiesMutation(
              elementId: p.id,
              properties: nextProps,
              previousProperties: prevProps,
            ),
          );
          updateInvs.add(
            UpdatePropertiesMutation(
              elementId: p.id,
              properties: prevProps,
              previousProperties: nextProps,
            ),
          );
        }
        _diffBounds(p.id, prev.bounds, p.bounds, updates, updateInvs);
      }
    }
    for (final p in beforeCp.planItems) {
      if (!afterPlans.containsKey(p.id)) {
        final b = p.bounds ?? CmmnBounds(x: 90, y: 100, width: 140, height: 80);
        final type = switch (p.kind) {
          CmmnPlanItemKind.stage => CmmnSceneBuilder.stageType,
          CmmnPlanItemKind.task => CmmnSceneBuilder.taskType,
          CmmnPlanItemKind.milestone => CmmnSceneBuilder.milestoneType,
          CmmnPlanItemKind.eventListener => CmmnSceneBuilder.eventListenerType,
        };
        deletes.add(DeleteElementMutation(elementId: p.id));
        deleteInvs.add(
          CreateElementMutation(
            elementId: p.id,
            elementType: type,
            parentId: p.parentStageId ?? beforeCp.id,
            x: b.x,
            y: b.y,
            width: b.width,
            height: b.height,
            properties: p.toJson(),
          ),
        );
      }
    }

    // 4. Case file items
    final beforeFiles = {for (final f in beforeCp.caseFileItems) f.id: f};
    final afterFiles = {for (final f in afterCp.caseFileItems) f.id: f};
    for (final f in afterCp.caseFileItems) {
      final prev = beforeFiles[f.id];
      if (prev == null) {
        final b = f.bounds ?? CmmnBounds(x: 110, y: 320, width: 92, height: 64);
        creates.add(
          CreateElementMutation(
            elementId: f.id,
            elementType: CmmnSceneBuilder.caseFileItemType,
            parentId: f.parentStageId ?? cpId,
            x: b.x,
            y: b.y,
            width: b.width,
            height: b.height,
            properties: f.toJson(),
          ),
        );
        createInvs.add(DeleteElementMutation(elementId: f.id));
      } else {
        if (prev.parentStageId != f.parentStageId) {
          updates.add(
            ReparentElementMutation(
              elementId: f.id,
              newParentId: f.parentStageId ?? cpId,
              previousParentId: prev.parentStageId ?? cpId,
            ),
          );
          updateInvs.add(
            ReparentElementMutation(
              elementId: f.id,
              newParentId: prev.parentStageId ?? cpId,
              previousParentId: f.parentStageId ?? cpId,
            ),
          );
        }
        final nextProps = <String, Object?>{};
        final prevProps = <String, Object?>{};
        if (prev.name != f.name) {
          nextProps['name'] = f.name;
          prevProps['name'] = prev.name;
        }
        if (prev.definitionType != f.definitionType) {
          nextProps['definitionType'] = f.definitionType;
          prevProps['definitionType'] = prev.definitionType;
        }
        if (prev.multiplicity != f.multiplicity) {
          nextProps['multiplicity'] = f.multiplicity;
          prevProps['multiplicity'] = prev.multiplicity;
        }
        if (nextProps.isNotEmpty) {
          updates.add(
            UpdatePropertiesMutation(
              elementId: f.id,
              properties: nextProps,
              previousProperties: prevProps,
            ),
          );
          updateInvs.add(
            UpdatePropertiesMutation(
              elementId: f.id,
              properties: prevProps,
              previousProperties: nextProps,
            ),
          );
        }
        _diffBounds(f.id, prev.bounds, f.bounds, updates, updateInvs);
      }
    }
    for (final f in beforeCp.caseFileItems) {
      if (!afterFiles.containsKey(f.id)) {
        final b = f.bounds ?? CmmnBounds(x: 110, y: 320, width: 92, height: 64);
        deletes.add(DeleteElementMutation(elementId: f.id));
        deleteInvs.add(
          CreateElementMutation(
            elementId: f.id,
            elementType: CmmnSceneBuilder.caseFileItemType,
            parentId: f.parentStageId ?? beforeCp.id,
            x: b.x,
            y: b.y,
            width: b.width,
            height: b.height,
            properties: f.toJson(),
          ),
        );
      }
    }

    // 5. Text annotations
    final beforeAnns = {for (final a in beforeCp.textAnnotations) a.id: a};
    final afterAnns = {for (final a in afterCp.textAnnotations) a.id: a};
    for (final a in afterCp.textAnnotations) {
      final prev = beforeAnns[a.id];
      if (prev == null) {
        final b = a.bounds ?? CmmnBounds(x: 560, y: 90, width: 140, height: 56);
        creates.add(
          CreateElementMutation(
            elementId: a.id,
            elementType: CmmnSceneBuilder.textAnnotationType,
            parentId: cpId,
            x: b.x,
            y: b.y,
            width: b.width,
            height: b.height,
            properties: a.toJson(),
          ),
        );
        createInvs.add(DeleteElementMutation(elementId: a.id));
      } else {
        if (prev.text != a.text) {
          updates.add(
            UpdatePropertiesMutation(
              elementId: a.id,
              properties: <String, Object?>{'text': a.text},
              previousProperties: <String, Object?>{'text': prev.text},
            ),
          );
          updateInvs.add(
            UpdatePropertiesMutation(
              elementId: a.id,
              properties: <String, Object?>{'text': prev.text},
              previousProperties: <String, Object?>{'text': a.text},
            ),
          );
        }
        _diffBounds(a.id, prev.bounds, a.bounds, updates, updateInvs);
      }
    }
    for (final a in beforeCp.textAnnotations) {
      if (!afterAnns.containsKey(a.id)) {
        final b = a.bounds ?? CmmnBounds(x: 560, y: 90, width: 140, height: 56);
        deletes.add(DeleteElementMutation(elementId: a.id));
        deleteInvs.add(
          CreateElementMutation(
            elementId: a.id,
            elementType: CmmnSceneBuilder.textAnnotationType,
            parentId: beforeCp.id,
            x: b.x,
            y: b.y,
            width: b.width,
            height: b.height,
            properties: a.toJson(),
          ),
        );
      }
    }

    // 6. Sentries (emit sentry shell first; emit onParts as CreateConnectionMutation)
    final beforeSentries = {for (final s in beforeCp.sentries) s.id: s};
    final afterSentries = {for (final s in afterCp.sentries) s.id: s};
    final afterCritBySentry = <String, String>{
      for (final cr in afterCp.criteria) cr.sentryRef: cr.id,
    };
    final beforeCritBySentry = <String, String>{
      for (final cr in beforeCp.criteria) cr.sentryRef: cr.id,
    };
    final connCreates = <CollabMutation>[];
    final connCreateInvs = <CollabMutation>[];
    final connDeletes = <CollabMutation>[];
    final connDeleteInvs = <CollabMutation>[];

    for (final s in afterCp.sentries) {
      final prev = beforeSentries[s.id];
      if (prev == null) {
        creates.add(
          CreateElementMutation(
            elementId: s.id,
            elementType: 'cmmn:Sentry',
            parentId: cpId,
            x: 0,
            y: 0,
            width: 0,
            height: 0,
            properties: <String, Object?>{
              'id': s.id,
              if (s.name.isNotEmpty) 'name': s.name,
              if (s.ifPart != null) 'ifPart': s.ifPart,
            },
          ),
        );
        createInvs.add(DeleteElementMutation(elementId: s.id));
        for (final op in s.onParts) {
          final targetId = afterCritBySentry[s.id] ?? s.id;
          connCreates.add(
            CreateConnectionMutation(
              connectionId: op.id,
              connectionType: CmmnSceneBuilder.onPartType,
              sourceId: op.sourceRef,
              targetId: targetId,
              parentId: cpId,
              waypoints: op.waypoints
                  .map((w) => CollabPoint(w.x, w.y))
                  .toList(),
              properties: <String, Object?>{
                'sentryId': s.id,
                'standardEvent': op.standardEvent.name,
              },
            ),
          );
          connCreateInvs.add(DeleteElementMutation(elementId: op.id));
        }
      } else {
        final nextProps = <String, Object?>{};
        final prevProps = <String, Object?>{};
        if (prev.name != s.name) {
          nextProps['name'] = s.name;
          prevProps['name'] = prev.name;
        }
        if (prev.ifPart != s.ifPart) {
          nextProps['ifPart'] = s.ifPart;
          prevProps['ifPart'] = prev.ifPart;
        }
        if (nextProps.isNotEmpty) {
          updates.add(
            UpdatePropertiesMutation(
              elementId: s.id,
              properties: nextProps,
              previousProperties: prevProps,
            ),
          );
          updateInvs.add(
            UpdatePropertiesMutation(
              elementId: s.id,
              properties: prevProps,
              previousProperties: nextProps,
            ),
          );
        }
        final prevOps = {for (final o in prev.onParts) o.id: o};
        final nextOps = {for (final o in s.onParts) o.id: o};
        for (final op in s.onParts) {
          final oldOp = prevOps[op.id];
          if (oldOp == null) {
            connCreates.add(
              CreateConnectionMutation(
                connectionId: op.id,
                connectionType: CmmnSceneBuilder.onPartType,
                sourceId: op.sourceRef,
                targetId: afterCritBySentry[s.id] ?? s.id,
                parentId: cpId,
                waypoints: op.waypoints
                    .map((w) => CollabPoint(w.x, w.y))
                    .toList(),
                properties: <String, Object?>{
                  'sentryId': s.id,
                  'standardEvent': op.standardEvent.name,
                },
              ),
            );
            connCreateInvs.add(DeleteElementMutation(elementId: op.id));
          } else if (oldOp.standardEvent != op.standardEvent ||
              oldOp.sourceRef != op.sourceRef) {
            updates.add(
              UpdatePropertiesMutation(
                elementId: op.id,
                properties: <String, Object?>{
                  'standardEvent': op.standardEvent.name,
                  'sourceRef': op.sourceRef,
                },
                previousProperties: <String, Object?>{
                  'standardEvent': oldOp.standardEvent.name,
                  'sourceRef': oldOp.sourceRef,
                },
              ),
            );
            updateInvs.add(
              UpdatePropertiesMutation(
                elementId: op.id,
                properties: <String, Object?>{
                  'standardEvent': oldOp.standardEvent.name,
                  'sourceRef': oldOp.sourceRef,
                },
                previousProperties: <String, Object?>{
                  'standardEvent': op.standardEvent.name,
                  'sourceRef': op.sourceRef,
                },
              ),
            );
          }
        }
        for (final op in prev.onParts) {
          if (!nextOps.containsKey(op.id)) {
            connDeletes.add(DeleteElementMutation(elementId: op.id));
            connDeleteInvs.add(
              CreateConnectionMutation(
                connectionId: op.id,
                connectionType: CmmnSceneBuilder.onPartType,
                sourceId: op.sourceRef,
                targetId: beforeCritBySentry[s.id] ?? s.id,
                parentId: beforeCp.id,
                waypoints: op.waypoints
                    .map((w) => CollabPoint(w.x, w.y))
                    .toList(),
                properties: <String, Object?>{
                  'sentryId': s.id,
                  'standardEvent': op.standardEvent.name,
                },
              ),
            );
          }
        }
      }
    }
    for (final s in beforeCp.sentries) {
      if (!afterSentries.containsKey(s.id)) {
        for (final op in s.onParts) {
          connDeletes.add(DeleteElementMutation(elementId: op.id));
          connDeleteInvs.add(
            CreateConnectionMutation(
              connectionId: op.id,
              connectionType: CmmnSceneBuilder.onPartType,
              sourceId: op.sourceRef,
              targetId: beforeCritBySentry[s.id] ?? s.id,
              parentId: beforeCp.id,
              waypoints: op.waypoints
                  .map((w) => CollabPoint(w.x, w.y))
                  .toList(),
              properties: <String, Object?>{
                'sentryId': s.id,
                'standardEvent': op.standardEvent.name,
              },
            ),
          );
        }
        deletes.add(DeleteElementMutation(elementId: s.id));
        deleteInvs.add(
          CreateElementMutation(
            elementId: s.id,
            elementType: 'cmmn:Sentry',
            parentId: beforeCp.id,
            x: 0,
            y: 0,
            width: 0,
            height: 0,
            properties: <String, Object?>{
              'id': s.id,
              if (s.name.isNotEmpty) 'name': s.name,
              if (s.ifPart != null) 'ifPart': s.ifPart,
            },
          ),
        );
      }
    }

    // 7. Criteria (created after sentries, before onPart connections)
    final beforeCrits = {for (final cr in beforeCp.criteria) cr.id: cr};
    final afterCrits = {for (final cr in afterCp.criteria) cr.id: cr};
    for (final cr in afterCp.criteria) {
      final prev = beforeCrits[cr.id];
      if (prev == null) {
        final b = cr.bounds;
        creates.add(
          CreateElementMutation(
            elementId: cr.id,
            elementType: CmmnSceneBuilder.criterionType,
            parentId: cpId,
            hostId: cr.planItemId,
            x: b?.x ?? 0,
            y: b?.y ?? 0,
            width: b?.width ?? 0,
            height: b?.height ?? 0,
            properties: cr.toJson(),
          ),
        );
        createInvs.add(DeleteElementMutation(elementId: cr.id));
      } else {
        final nextProps = <String, Object?>{};
        final prevProps = <String, Object?>{};
        if (prev.kind != cr.kind) {
          nextProps['kind'] = cr.kind.name;
          prevProps['kind'] = prev.kind.name;
        }
        if (prev.planItemId != cr.planItemId) {
          nextProps['planItemId'] = cr.planItemId;
          prevProps['planItemId'] = prev.planItemId;
        }
        if (prev.sentryRef != cr.sentryRef) {
          nextProps['sentryRef'] = cr.sentryRef;
          prevProps['sentryRef'] = prev.sentryRef;
        }
        if (nextProps.isNotEmpty) {
          updates.add(
            UpdatePropertiesMutation(
              elementId: cr.id,
              properties: nextProps,
              previousProperties: prevProps,
            ),
          );
          updateInvs.add(
            UpdatePropertiesMutation(
              elementId: cr.id,
              properties: prevProps,
              previousProperties: nextProps,
            ),
          );
        }
        _diffBounds(cr.id, prev.bounds, cr.bounds, updates, updateInvs);
      }
    }
    for (final cr in beforeCp.criteria) {
      if (!afterCrits.containsKey(cr.id)) {
        final b = cr.bounds;
        deletes.add(DeleteElementMutation(elementId: cr.id));
        deleteInvs.add(
          CreateElementMutation(
            elementId: cr.id,
            elementType: CmmnSceneBuilder.criterionType,
            parentId: beforeCp.id,
            hostId: cr.planItemId,
            x: b?.x ?? 0,
            y: b?.y ?? 0,
            width: b?.width ?? 0,
            height: b?.height ?? 0,
            properties: cr.toJson(),
          ),
        );
      }
    }

    // 8. Associations
    final beforeAssocs = {for (final a in beforeCp.associations) a.id: a};
    final afterAssocs = {for (final a in afterCp.associations) a.id: a};
    for (final a in afterCp.associations) {
      if (!beforeAssocs.containsKey(a.id)) {
        connCreates.add(
          CreateConnectionMutation(
            connectionId: a.id,
            connectionType: CmmnSceneBuilder.associationType,
            sourceId: a.sourceRef,
            targetId: a.targetRef,
            parentId: cpId,
            waypoints: a.waypoints.map((w) => CollabPoint(w.x, w.y)).toList(),
            properties: a.toJson(),
          ),
        );
        connCreateInvs.add(DeleteElementMutation(elementId: a.id));
      }
    }
    for (final a in beforeCp.associations) {
      if (!afterAssocs.containsKey(a.id)) {
        connDeletes.add(DeleteElementMutation(elementId: a.id));
        connDeleteInvs.add(
          CreateConnectionMutation(
            connectionId: a.id,
            connectionType: CmmnSceneBuilder.associationType,
            sourceId: a.sourceRef,
            targetId: a.targetRef,
            parentId: beforeCp.id,
            waypoints: a.waypoints.map((w) => CollabPoint(w.x, w.y)).toList(),
            properties: a.toJson(),
          ),
        );
      }
    }

    muts
      ..addAll(creates)
      ..addAll(connCreates)
      ..addAll(updates)
      ..addAll(connDeletes)
      ..addAll(deletes);

    // Reverse order for inverses: re-create deleted elements before re-creating
    // deleted connections, revert updates, then delete created connections/elements.
    inverses
      ..addAll(deleteInvs.reversed)
      ..addAll(connDeleteInvs.reversed)
      ..addAll(updateInvs.reversed)
      ..addAll(connCreateInvs.reversed)
      ..addAll(createInvs.reversed);
  }

  void _diffBounds(
    String id,
    CmmnBounds? prev,
    CmmnBounds? next,
    List<CollabMutation> updates,
    List<CollabMutation> inverses,
  ) {
    if (prev == null && next == null) return;
    if (prev != null &&
        next != null &&
        prev.x == next.x &&
        prev.y == next.y &&
        prev.width == next.width &&
        prev.height == next.height) {
      return;
    }
    if (next == null) return;
    final nextRect = CollabRect(next.x, next.y, next.width, next.height);
    final prevRect = prev == null
        ? null
        : CollabRect(prev.x, prev.y, prev.width, prev.height);
    updates.add(
      ResizeElementMutation(
        elementId: id,
        bounds: nextRect,
        previousBounds: prevRect,
      ),
    );
    if (prevRect != null) {
      inverses.add(
        ResizeElementMutation(
          elementId: id,
          bounds: prevRect,
          previousBounds: nextRect,
        ),
      );
    }
  }

  bool _deepEqual(Object? a, Object? b) {
    if (identical(a, b)) return true;
    if (a is Map && b is Map) {
      if (a.length != b.length) return false;
      for (final e in a.entries) {
        if (!b.containsKey(e.key) || !_deepEqual(e.value, b[e.key])) {
          return false;
        }
      }
      return true;
    }
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_deepEqual(a[i], b[i])) return false;
      }
      return true;
    }
    return a == b;
  }

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
