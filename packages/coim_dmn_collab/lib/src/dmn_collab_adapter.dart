import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_dmn_modeler/coim_dmn_modeler.dart';

/// Adapts [HeadlessDmnModeler] to [CollabDomainAdapter], emitting granular
/// [CollabMutation]s for DRD elements, requirements, decision tables, literal
/// expressions, boxed contexts, BKM logic, moves, and resizes with exact
/// per-mutation inverse operations for selective per-user undo.
///
/// Remote operations mutate the semantic model directly and rebuild the scene
/// without pushing onto the local `commandStack`.
final class DmnCollabAdapter implements CollabDomainAdapter {
  DmnCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTransactionCommitted;
  }

  final HeadlessDmnModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final int Function() _revisionProvider;

  void Function(
    int transactionId,
    List<Map<String, Object?>> actions,
    List<DiagramElement> dirtyElements,
    String trigger,
  )?
  _previousHook;

  void Function(CollabOperation operation)? _onLocalOp;
  bool _suppressOutgoing = false;
  bool _applyingRemote = false;
  int _seq = 0;

  static const Set<String> _validNodeTypes = <String>{
    DmnSceneBuilder.decisionType,
    DmnSceneBuilder.inputDataType,
    DmnSceneBuilder.bkmType,
    DmnSceneBuilder.knowledgeSourceType,
    DmnSceneBuilder.decisionServiceType,
    DmnSceneBuilder.textAnnotationType,
  };

  @override
  String get domain => 'dmn';

  @override
  String get snapshotFormat => 'dmn-json';

  @override
  set onLocalOperation(void Function(CollabOperation operation)? callback) {
    _onLocalOp = callback;
  }

  @override
  String exportSnapshot() => modeler.exportJson(pretty: false);

  @override
  void importSnapshot(String serializedDocument) {
    _suppressOutgoing = true;
    try {
      modeler.importJson(serializedDocument);
    } finally {
      _suppressOutgoing = false;
    }
  }

  @override
  Set<String> elementIds() {
    final ids = modeler.elementRegistry.getAll().map((e) => e.id).toSet();
    final defs = modeler.definitions;
    if (defs != null) {
      ids.add(defs.diagramId);
      ids.addAll(defs.allIds);
    }
    return ids;
  }

  @override
  Map<String, String?> parentMap() {
    final map = <String, String?>{};
    final defs = modeler.definitions;
    final rootId = defs?.diagramId;
    if (rootId != null) {
      map[rootId] = null;
    }
    for (final el in modeler.elementRegistry.getAll()) {
      final parent = el.parent;
      map[el.id] = switch (parent) {
        final DiagramRoot r => r.id,
        final DiagramShape s => s.id,
        _ => null,
      };
    }
    if (defs != null) {
      for (final id in defs.allIds) {
        map.putIfAbsent(id, () => rootId);
      }
    }
    return map;
  }

  @override
  CollabValidationResult validateOperation(CollabOperation operation) {
    final errors = <String>[];
    final defs = modeler.definitions;
    final ids = elementIds();
    final nodeTypes = <String, String>{};
    if (defs != null) {
      for (final d in defs.decisions) {
        nodeTypes[d.id] = DmnSceneBuilder.decisionType;
      }
      for (final i in defs.inputData) {
        nodeTypes[i.id] = DmnSceneBuilder.inputDataType;
      }
      for (final b in defs.businessKnowledgeModels) {
        nodeTypes[b.id] = DmnSceneBuilder.bkmType;
      }
      for (final k in defs.knowledgeSources) {
        nodeTypes[k.id] = DmnSceneBuilder.knowledgeSourceType;
      }
      for (final s in defs.decisionServices) {
        nodeTypes[s.id] = DmnSceneBuilder.decisionServiceType;
      }
      for (final a in defs.textAnnotations) {
        nodeTypes[a.id] = DmnSceneBuilder.textAnnotationType;
      }
    }

    for (final m in operation.mutations) {
      switch (m) {
        case CreateElementMutation():
          if (m.elementId.trim().isEmpty) {
            errors.add('DMN element creation has an empty ID.');
          } else if (!_validNodeTypes.contains(m.elementType)) {
            errors.add('Unsupported DMN element type "${m.elementType}".');
          } else {
            ids.add(m.elementId);
            nodeTypes[m.elementId] = m.elementType;
          }
        case DeleteElementMutation():
          if (m.elementId.trim().isEmpty) {
            errors.add('DMN delete mutation has an empty element ID.');
          } else {
            ids.remove(m.elementId);
            nodeTypes.remove(m.elementId);
          }
        case CreateConnectionMutation():
          if (m.connectionId.trim().isEmpty) {
            errors.add('DMN requirement has an empty connection ID.');
          }
          if (m.sourceId == m.targetId) {
            errors.add(
              'DMN requirement "${m.connectionId}" cannot connect a node to itself.',
            );
          } else if (!ids.contains(m.sourceId) || !ids.contains(m.targetId)) {
            errors.add(
              'DMN requirement "${m.connectionId}" references a missing element.',
            );
          } else {
            final srcType = nodeTypes[m.sourceId];
            final tgtType = nodeTypes[m.targetId];
            if (srcType != null &&
                tgtType != null &&
                !_isEndpointPairAllowed(srcType, tgtType, m.connectionType)) {
              errors.add(
                'DMN requirement "${m.connectionId}" ($srcType -> $tgtType) is invalid.',
              );
            }
          }
        case UpdatePropertiesMutation():
          _validateTableProperties(m, errors);
        case ResizeElementMutation():
          if (m.bounds.width <= 0 || m.bounds.height <= 0) {
            errors.add(
              'DMN resize bounds for "${m.elementId}" must have positive width and height.',
            );
          }
        case DomainCustomMutation():
          if (m.action == 'documentReplace' && m.payload['json'] is String) {
            try {
              final next = const DmnJsonCodec().decode(
                m.payload['json']! as String,
              );
              for (final issue in const DmnValidator().validate(next)) {
                if (issue.severity == DmnValidationSeverity.error) {
                  errors.add('${issue.ruleId}: ${issue.message}');
                }
              }
            } catch (err) {
              errors.add('Invalid DMN documentReplace JSON: $err');
            }
          }
        case MoveElementMutation():
        case UpdateWaypointsMutation():
        case ReparentElementMutation():
        case UpdateIdMutation():
        case ReconnectConnectionMutation():
        case ReplaceElementMutation():
        case ApplyTemplateMutation():
          break;
      }
    }
    final warnings = modeler
        .validate()
        .map((i) => '${i.ruleId}: ${i.message}')
        .toList(growable: false);
    return CollabValidationResult(
      structuralErrors: errors,
      lintWarnings: warnings,
    );
  }

  static void _validateTableProperties(
    UpdatePropertiesMutation m,
    List<String> errors,
  ) {
    final dtRaw = m.properties['decisionTable'];
    if (dtRaw is Map) {
      try {
        final dt = DmnDecisionTable.fromJson(dtRaw.cast<String, Object?>());
        if (dt.outputs.isEmpty) {
          errors.add(
            'Decision table "${dt.id}" must declare at least one output column.',
          );
        }
        if (dt.hitPolicy != DmnHitPolicy.collect &&
            dt.aggregation != DmnBuiltinAggregator.none) {
          errors.add(
            'Aggregation "${dt.aggregation.xmlValue}" requires COLLECT hit policy.',
          );
        }
        for (final rule in dt.rules) {
          if (rule.inputEntries.length != dt.inputs.length) {
            errors.add(
              'Rule "${rule.id}" input entry count (${rule.inputEntries.length}) does not match input columns (${dt.inputs.length}).',
            );
          }
          if (rule.outputEntries.length != dt.outputs.length) {
            errors.add(
              'Rule "${rule.id}" output entry count (${rule.outputEntries.length}) does not match output columns (${dt.outputs.length}).',
            );
          }
        }
      } catch (err) {
        errors.add('Invalid decisionTable payload for "${m.elementId}": $err');
      }
    }
    final cell = m.properties['ruleCell'];
    if (cell is Map) {
      final r = cell['ruleIndex'];
      final c = cell['columnIndex'];
      if (r is! int || r < 0 || c is! int || c < 0) {
        errors.add('Invalid ruleCell indices for "${m.elementId}".');
      }
    }
  }

  static bool _isEndpointPairAllowed(
    String srcType,
    String tgtType,
    String connectionType,
  ) {
    if (srcType == DmnSceneBuilder.textAnnotationType ||
        tgtType == DmnSceneBuilder.textAnnotationType) {
      return true;
    }
    if ((srcType == DmnSceneBuilder.inputDataType ||
            srcType == DmnSceneBuilder.decisionType) &&
        tgtType == DmnSceneBuilder.decisionType) {
      return connectionType == DmnSceneBuilder.infoReqType;
    }
    if (srcType == DmnSceneBuilder.bkmType &&
        (tgtType == DmnSceneBuilder.decisionType ||
            tgtType == DmnSceneBuilder.bkmType)) {
      return connectionType == DmnSceneBuilder.knowledgeReqType;
    }
    if (srcType == DmnSceneBuilder.knowledgeSourceType &&
        (tgtType == DmnSceneBuilder.decisionType ||
            tgtType == DmnSceneBuilder.bkmType ||
            tgtType == DmnSceneBuilder.knowledgeSourceType)) {
      return connectionType == DmnSceneBuilder.authorityReqType;
    }
    if ((srcType == DmnSceneBuilder.decisionType ||
            srcType == DmnSceneBuilder.inputDataType) &&
        tgtType == DmnSceneBuilder.knowledgeSourceType) {
      return connectionType == DmnSceneBuilder.authorityReqType;
    }
    return false;
  }

  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    final defs = modeler.definitions;
    if (defs == null) return false;
    final movedIds = <String>{};
    final explicitWaypointConnIds = <String>{};
    var changed = false;

    _suppressOutgoing = true;
    _applyingRemote = isRemote;
    try {
      for (final m in operation.mutations) {
        if (_applyMutationDirect(
          defs,
          m,
          movedIds: movedIds,
          explicitWaypointConnIds: explicitWaypointConnIds,
        )) {
          changed = true;
        }
      }
      if (movedIds.isNotEmpty) {
        for (final req in defs.requirements) {
          if (explicitWaypointConnIds.contains(req.id)) continue;
          if (movedIds.contains(req.sourceId) ||
              movedIds.contains(req.targetId)) {
            req.waypoints.clear();
          }
        }
      }
      if (changed) {
        modeler.dmnModeling.rebuildScene();
        modeler.eventBus.fire('import.done', <String, Object?>{
          'definitions': defs,
          'remote': isRemote,
        });
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      _applyingRemote = false;
      _suppressOutgoing = false;
    }
  }

  bool _applyMutationDirect(
    DmnDefinitions defs,
    CollabMutation m, {
    required Set<String> movedIds,
    required Set<String> explicitWaypointConnIds,
  }) {
    switch (m) {
      case DomainCustomMutation():
        if (m.action == 'documentReplace' && m.payload['json'] is String) {
          final next = const DmnJsonCodec().decode(
            m.payload['json']! as String,
          );
          defs
            ..name = next.name
            ..namespace = next.namespace
            ..diagramId = next.diagramId
            ..decisions.clear()
            ..decisions.addAll(next.decisions)
            ..inputData.clear()
            ..inputData.addAll(next.inputData)
            ..businessKnowledgeModels.clear()
            ..businessKnowledgeModels.addAll(next.businessKnowledgeModels)
            ..knowledgeSources.clear()
            ..knowledgeSources.addAll(next.knowledgeSources)
            ..decisionServices.clear()
            ..decisionServices.addAll(next.decisionServices)
            ..textAnnotations.clear()
            ..textAnnotations.addAll(next.textAnnotations)
            ..requirements.clear()
            ..requirements.addAll(next.requirements)
            ..extensionAttributes.clear()
            ..extensionAttributes.addAll(next.extensionAttributes)
            ..preservedUnknownXml.clear()
            ..preservedUnknownXml.addAll(next.preservedUnknownXml);
          return true;
        }
        return false;

      case CreateElementMutation():
        if (defs.elementById(m.elementId) != null) return false;
        final props = m.properties;
        final name = (props['name'] as String?) ?? m.elementId;
        final bounds = DmnBounds(
          x: m.x,
          y: m.y,
          width: m.width > 0 ? m.width : _defaultWidth(m.elementType),
          height: m.height > 0 ? m.height : _defaultHeight(m.elementType),
        );
        switch (m.elementType) {
          case DmnSceneBuilder.decisionType:
            defs.decisions.add(
              DmnDecision(
                id: m.elementId,
                name: name,
                description: props['description'] as String?,
                question: props['question'] as String?,
                allowedAnswers: props['allowedAnswers'] as String?,
                variable: props['variable'] is Map
                    ? DmnInformationItem.fromJson(
                        (props['variable']! as Map).cast<String, Object?>(),
                      )
                    : DmnInformationItem(
                        name: (props['variableName'] as String?) ?? name,
                        typeRef: props['typeRef'] as String?,
                      ),
                decisionLogic: props['decisionLogic'] is Map
                    ? DmnDecisionLogic.fromJson(
                        (props['decisionLogic']! as Map)
                            .cast<String, Object?>(),
                      )
                    : null,
                bounds: bounds,
              ),
            );
            return true;
          case DmnSceneBuilder.inputDataType:
            defs.inputData.add(
              DmnInputData(
                id: m.elementId,
                name: name,
                description: props['description'] as String?,
                variable: props['variable'] is Map
                    ? DmnInformationItem.fromJson(
                        (props['variable']! as Map).cast<String, Object?>(),
                      )
                    : DmnInformationItem(
                        name: (props['variableName'] as String?) ?? name,
                        typeRef: props['typeRef'] as String?,
                      ),
                bounds: bounds,
              ),
            );
            return true;
          case DmnSceneBuilder.bkmType:
            defs.businessKnowledgeModels.add(
              DmnBusinessKnowledgeModel(
                id: m.elementId,
                name: name,
                description: props['description'] as String?,
                variable: props['variable'] is Map
                    ? DmnInformationItem.fromJson(
                        (props['variable']! as Map).cast<String, Object?>(),
                      )
                    : DmnInformationItem(
                        name: (props['variableName'] as String?) ?? name,
                        typeRef: props['typeRef'] as String?,
                      ),
                encapsulatedLogic: props['encapsulatedLogic'] is Map
                    ? DmnFunctionDefinition.fromJson(
                        (props['encapsulatedLogic']! as Map)
                            .cast<String, Object?>(),
                      )
                    : null,
                bounds: bounds,
              ),
            );
            return true;
          case DmnSceneBuilder.knowledgeSourceType:
            defs.knowledgeSources.add(
              DmnKnowledgeSource(
                id: m.elementId,
                name: name,
                description: props['description'] as String?,
                type: props['type'] as String?,
                locationUri: props['locationUri'] as String?,
                bounds: bounds,
              ),
            );
            return true;
          case DmnSceneBuilder.decisionServiceType:
            defs.decisionServices.add(
              DmnDecisionService(
                id: m.elementId,
                name: name,
                description: props['description'] as String?,
                outputDecisionIds: _stringList(props['outputDecisionIds']),
                encapsulatedDecisionIds: _stringList(
                  props['encapsulatedDecisionIds'],
                ),
                inputDecisionIds: _stringList(props['inputDecisionIds']),
                inputDataIds: _stringList(props['inputDataIds']),
                dividerY: (props['dividerY'] as num?)?.toDouble(),
                bounds: bounds,
              ),
            );
            return true;
          case DmnSceneBuilder.textAnnotationType:
            defs.textAnnotations.add(
              DmnTextAnnotation(
                id: m.elementId,
                text: (props['text'] as String?) ?? name,
                bounds: bounds,
              ),
            );
            return true;
        }
        return false;

      case DeleteElementMutation():
        final beforeCount = defs.allIds.length;
        final id = m.elementId;
        defs.decisions.removeWhere((e) => e.id == id);
        defs.inputData.removeWhere((e) => e.id == id);
        defs.businessKnowledgeModels.removeWhere((e) => e.id == id);
        defs.knowledgeSources.removeWhere((e) => e.id == id);
        defs.decisionServices.removeWhere((e) => e.id == id);
        defs.textAnnotations.removeWhere((e) => e.id == id);
        defs.requirements.removeWhere(
          (r) => r.id == id || r.sourceId == id || r.targetId == id,
        );
        for (final ds in defs.decisionServices) {
          ds.outputDecisionIds.remove(id);
          ds.encapsulatedDecisionIds.remove(id);
          ds.inputDecisionIds.remove(id);
          ds.inputDataIds.remove(id);
        }
        return defs.allIds.length != beforeCount;

      case UpdatePropertiesMutation():
        return _applyPropertiesDirect(defs, m.elementId, m.properties);

      case MoveElementMutation():
        final live = modeler.elementRegistry.get(m.elementId);
        final current =
            defs.boundsOf(m.elementId) ??
            (live is DiagramShape
                ? DmnBounds(
                    x: live.x,
                    y: live.y,
                    width: live.width,
                    height: live.height,
                  )
                : null);
        if (current == null) return false;
        defs.setBounds(
          m.elementId,
          DmnBounds(
            x: current.x + m.dx,
            y: current.y + m.dy,
            width: current.width,
            height: current.height,
          ),
        );
        movedIds.add(m.elementId);
        return true;

      case ResizeElementMutation():
        if (defs.elementById(m.elementId) == null) return false;
        defs.setBounds(
          m.elementId,
          DmnBounds(
            x: m.bounds.x,
            y: m.bounds.y,
            width: m.bounds.width,
            height: m.bounds.height,
          ),
        );
        movedIds.add(m.elementId);
        return true;

      case CreateConnectionMutation():
        if (defs.requirementById(m.connectionId) != null) return false;
        if (defs.elementById(m.sourceId) == null ||
            defs.elementById(m.targetId) == null) {
          return false;
        }
        final kind = _requirementKindFromType(m.connectionType);
        defs.requirements.add(
          DmnRequirement(
            id: m.connectionId,
            kind: kind,
            sourceId: m.sourceId,
            targetId: m.targetId,
            waypoints: m.waypoints
                .map((p) => DmnWaypoint(p.x, p.y))
                .toList(),
          ),
        );
        return true;

      case UpdateWaypointsMutation():
        final req = defs.requirementById(m.connectionId);
        if (req == null) return false;
        req.waypoints
          ..clear()
          ..addAll(m.waypoints.map((p) => DmnWaypoint(p.x, p.y)));
        explicitWaypointConnIds.add(req.id);
        return true;

      case ReparentElementMutation():
      case UpdateIdMutation():
      case ReconnectConnectionMutation():
      case ReplaceElementMutation():
      case ApplyTemplateMutation():
        return false;
    }
  }

  bool _applyPropertiesDirect(
    DmnDefinitions defs,
    String elementId,
    Map<String, Object?> props,
  ) {
    final el = defs.elementById(elementId);
    if (el == null) return false;
    var applied = false;

    if (el is DmnDecision) {
      if (props.containsKey('name') && props['name'] is String) {
        el.name = props['name']! as String;
        applied = true;
      }
      if (props.containsKey('variableName') &&
          props['variableName'] is String) {
        el.variable.name = props['variableName']! as String;
        applied = true;
      }
      if (props.containsKey('typeRef')) {
        el.variable.typeRef = props['typeRef'] as String?;
        applied = true;
      }
      if (props.containsKey('description')) {
        el.description = props['description'] as String?;
        applied = true;
      }
      if (props.containsKey('decisionLogic')) {
        el.decisionLogic = props['decisionLogic'] is Map
            ? DmnDecisionLogic.fromJson(
                (props['decisionLogic']! as Map).cast<String, Object?>(),
              )
            : null;
        applied = true;
      }
    } else if (el is DmnInputData) {
      if (props.containsKey('name') && props['name'] is String) {
        el.name = props['name']! as String;
        applied = true;
      }
      if (props.containsKey('variableName') &&
          props['variableName'] is String) {
        el.variable.name = props['variableName']! as String;
        applied = true;
      }
      if (props.containsKey('typeRef')) {
        el.variable.typeRef = props['typeRef'] as String?;
        applied = true;
      }
      if (props.containsKey('description')) {
        el.description = props['description'] as String?;
        applied = true;
      }
    } else if (el is DmnBusinessKnowledgeModel) {
      if (props.containsKey('name') && props['name'] is String) {
        el.name = props['name']! as String;
        applied = true;
      }
      if (props.containsKey('variableName') &&
          props['variableName'] is String) {
        el.variable.name = props['variableName']! as String;
        applied = true;
      }
      if (props.containsKey('typeRef')) {
        el.variable.typeRef = props['typeRef'] as String?;
        applied = true;
      }
      if (props.containsKey('description')) {
        el.description = props['description'] as String?;
        applied = true;
      }
      if (props.containsKey('encapsulatedLogic')) {
        el.encapsulatedLogic = props['encapsulatedLogic'] is Map
            ? DmnFunctionDefinition.fromJson(
                (props['encapsulatedLogic']! as Map).cast<String, Object?>(),
              )
            : null;
        applied = true;
      }
      if (props.containsKey('decisionLogic')) {
        final nextBody = props['decisionLogic'] is Map
            ? DmnDecisionLogic.fromJson(
                (props['decisionLogic']! as Map).cast<String, Object?>(),
              )
            : null;
        if (nextBody != null) {
          final fn = el.encapsulatedLogic ??= DmnFunctionDefinition(
            id: 'Fn_${el.id}',
          );
          fn.body = nextBody;
        } else if (el.encapsulatedLogic != null) {
          el.encapsulatedLogic!.body = null;
        }
        applied = true;
      }
    } else if (el is DmnKnowledgeSource) {
      if (props.containsKey('name') && props['name'] is String) {
        el.name = props['name']! as String;
        applied = true;
      }
      if (props.containsKey('description')) {
        el.description = props['description'] as String?;
        applied = true;
      }
    } else if (el is DmnDecisionService) {
      if (props.containsKey('name') && props['name'] is String) {
        el.name = props['name']! as String;
        applied = true;
      }
      if (props.containsKey('description')) {
        el.description = props['description'] as String?;
        applied = true;
      }
      if (props.containsKey('outputDecisionIds')) {
        el.outputDecisionIds
          ..clear()
          ..addAll(_stringList(props['outputDecisionIds']));
        applied = true;
      }
      if (props.containsKey('encapsulatedDecisionIds')) {
        el.encapsulatedDecisionIds
          ..clear()
          ..addAll(_stringList(props['encapsulatedDecisionIds']));
        applied = true;
      }
      if (props.containsKey('inputDecisionIds')) {
        el.inputDecisionIds
          ..clear()
          ..addAll(_stringList(props['inputDecisionIds']));
        applied = true;
      }
      if (props.containsKey('inputDataIds')) {
        el.inputDataIds
          ..clear()
          ..addAll(_stringList(props['inputDataIds']));
        applied = true;
      }
    } else if (el is DmnTextAnnotation) {
      final txt = props['text'] ?? props['name'];
      if (txt is String) {
        el.text = txt;
        applied = true;
      }
    }

    // Granular logic mutations (shared by Decision and BKM body).
    if (props['decisionTable'] is Map) {
      final dt = DmnDecisionTable.fromJson(
        (props['decisionTable']! as Map).cast<String, Object?>(),
      );
      _setLogicOn(el, dt);
      applied = true;
    }
    if (props.containsKey('hitPolicy') || props.containsKey('aggregation')) {
      final dt = _tableOn(el);
      if (dt != null) {
        if (props['hitPolicy'] is String) {
          dt.hitPolicy = DmnHitPolicy.fromXml(props['hitPolicy']! as String);
        }
        if (props['aggregation'] is String) {
          dt.aggregation = DmnBuiltinAggregator.fromXml(
            props['aggregation']! as String,
          );
        }
        applied = true;
      }
    }
    if (props['ruleCell'] is Map) {
      final dt = _tableOn(el);
      if (dt != null) {
        final cell = (props['ruleCell']! as Map).cast<String, Object?>();
        final rIdx = cell['ruleIndex'] as int?;
        final isInput = cell['isInput'] as bool?;
        final cIdx = cell['columnIndex'] as int?;
        final expr = cell['expression'] as String?;
        if (rIdx != null &&
            isInput != null &&
            cIdx != null &&
            expr != null &&
            rIdx >= 0 &&
            rIdx < dt.rules.length &&
            cIdx >= 0) {
          final target = isInput
              ? dt.rules[rIdx].inputEntries
              : dt.rules[rIdx].outputEntries;
          while (target.length <= cIdx) {
            target.add('');
          }
          target[cIdx] = expr;
          applied = true;
        }
      }
    }
    if (props['ruleDescription'] is Map) {
      final dt = _tableOn(el);
      if (dt != null) {
        final info = (props['ruleDescription']! as Map).cast<String, Object?>();
        final rIdx = info['ruleIndex'] as int?;
        if (rIdx != null && rIdx >= 0 && rIdx < dt.rules.length) {
          dt.rules[rIdx].description = info['description'] as String?;
          applied = true;
        }
      }
    }
    if (props['inputClause'] is Map) {
      final dt = _tableOn(el);
      if (dt != null) {
        final info = (props['inputClause']! as Map).cast<String, Object?>();
        final idx = info['index'] as int?;
        final clauseRaw = info['clause'];
        if (idx != null &&
            idx >= 0 &&
            idx < dt.inputs.length &&
            clauseRaw is Map) {
          dt.inputs[idx] = DmnInputClause.fromJson(
            clauseRaw.cast<String, Object?>(),
          );
          applied = true;
        }
      }
    }
    if (props['outputClause'] is Map) {
      final dt = _tableOn(el);
      if (dt != null) {
        final info = (props['outputClause']! as Map).cast<String, Object?>();
        final idx = info['index'] as int?;
        final clauseRaw = info['clause'];
        if (idx != null &&
            idx >= 0 &&
            idx < dt.outputs.length &&
            clauseRaw is Map) {
          dt.outputs[idx] = DmnOutputClause.fromJson(
            clauseRaw.cast<String, Object?>(),
          );
          applied = true;
        }
      }
    }
    if (props.containsKey('literalText')) {
      final text = (props['literalText'] as String?) ?? '';
      final current = _logicOn(el);
      if (current is DmnLiteralExpression) {
        current.text = text;
      } else {
        _setLogicOn(el, DmnLiteralExpression(id: 'Lit_$elementId', text: text));
      }
      applied = true;
    }
    if (props['contextEntries'] is List) {
      final entries = (props['contextEntries']! as List)
          .whereType<Map<Object?, Object?>>()
          .map((e) => DmnContextEntry.fromJson(e.cast<String, Object?>()))
          .toList();
      final current = _logicOn(el);
      if (current is DmnContext) {
        current.entries
          ..clear()
          ..addAll(entries);
      } else {
        _setLogicOn(el, DmnContext(id: 'Ctx_$elementId', entries: entries));
      }
      applied = true;
    }

    return applied;
  }

  void _handleTransactionCommitted(
    int txId,
    List<Map<String, Object?>> actions,
    List<DiagramElement> dirtyElements,
    String trigger,
  ) {
    _previousHook?.call(txId, actions, dirtyElements, trigger);
    if (_suppressOutgoing || _applyingRemote || _onLocalOp == null) return;
    if (trigger == 'undo') return;

    final hasBulkMove = actions.any((a) => a['command'] == 'elements.move');
    final muts = <CollabMutation>[];
    final inverses = <CollabMutation>[];
    for (final act in actions) {
      final cmd = act['command'] as String? ?? '';
      if (hasBulkMove && cmd == 'shape.move') continue;
      final ctx = act['context'] as Map<String, Object?>? ?? const {};
      if (cmd == 'dmn.model.mutate') {
        final before = ctx['__before'];
        final after = ctx['__after'];
        final subAction = ctx['action'] as String? ?? '';
        final elementId = ctx['elementId'] as String?;
        if (before is DmnDefinitions && after is DmnDefinitions) {
          _emitGranularModelMutation(
            subAction: subAction,
            elementId: elementId,
            before: before,
            after: after,
            muts: muts,
            inverses: inverses,
          );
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
            muts.add(
              MoveElementMutation(elementId: s.id, dx: delta.x, dy: delta.y),
            );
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
      } else if (cmd == 'connection.updateWaypoints') {
        final conn = ctx['connection'];
        final nw = ctx['newWaypoints'];
        final ow = ctx['oldWaypoints'];
        if (conn is DiagramConnection && nw is List<DiagramPoint>) {
          final nextPts = nw.map((p) => CollabPoint(p.x, p.y)).toList();
          final prevPts = ow is List<DiagramPoint>
              ? ow.map((p) => CollabPoint(p.x, p.y)).toList()
              : const <CollabPoint>[];
          muts.add(
            UpdateWaypointsMutation(
              connectionId: conn.id,
              waypoints: nextPts,
              previousWaypoints: prevPts,
            ),
          );
          if (prevPts.isNotEmpty) {
            inverses.add(
              UpdateWaypointsMutation(
                connectionId: conn.id,
                waypoints: prevPts,
                previousWaypoints: nextPts,
              ),
            );
          }
        }
      }
    }
    if (muts.isEmpty) return;

    final op = CollabOperation(
      opId:
          '${clientId}_dmn_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
      clientId: clientId,
      userId: userId,
      documentId: documentId,
      baseRevision: _revisionProvider(),
      timestampUtc: DateTime.now().toUtc(),
      mutations: muts,
      inverseMutations: inverses.isEmpty ? null : inverses,
      metadata: <String, Object?>{'txId': txId, 'trigger': trigger},
    );
    _onLocalOp?.call(op);
  }

  void _emitGranularModelMutation({
    required String subAction,
    required String? elementId,
    required DmnDefinitions before,
    required DmnDefinitions after,
    required List<CollabMutation> muts,
    required List<CollabMutation> inverses,
  }) {
    switch (subAction) {
      case 'createDecision':
      case 'createInputData':
      case 'createBkm':
      case 'createKnowledgeSource':
      case 'createDecisionService':
      case 'createAnnotation':
        final id = elementId;
        final created = id == null ? null : _createMutationForNode(after, id);
        if (created != null) {
          muts.add(created);
          inverses.add(DeleteElementMutation(elementId: id!));
          return;
        }

      case 'connect':
        final req = elementId == null ? null : after.requirementById(elementId);
        if (req != null) {
          muts.add(
            CreateConnectionMutation(
              connectionId: req.id,
              connectionType: DmnSceneBuilder.requirementType(req.kind),
              sourceId: req.sourceId,
              targetId: req.targetId,
              parentId: after.diagramId,
              waypoints: req.waypoints
                  .map((w) => CollabPoint(w.x, w.y))
                  .toList(),
            ),
          );
          inverses.add(DeleteElementMutation(elementId: req.id));
          return;
        }

      case 'deleteElement':
        final beforeIds = before.allIds;
        final afterIds = after.allIds;
        final removedIds = beforeIds.difference(afterIds);
        if (removedIds.isNotEmpty) {
          final deletedNodes = <CollabMutation>[];
          final deletedReqs = <CollabMutation>[];
          for (final id in removedIds) {
            muts.add(DeleteElementMutation(elementId: id));
            final nodeMut = _createMutationForNode(before, id);
            if (nodeMut != null) {
              deletedNodes.add(nodeMut);
            } else {
              final req = before.requirementById(id);
              if (req != null) {
                deletedReqs.add(
                  CreateConnectionMutation(
                    connectionId: req.id,
                    connectionType: DmnSceneBuilder.requirementType(req.kind),
                    sourceId: req.sourceId,
                    targetId: req.targetId,
                    parentId: before.diagramId,
                    waypoints: req.waypoints
                        .map((w) => CollabPoint(w.x, w.y))
                        .toList(),
                  ),
                );
              }
            }
          }
          // Inverse restores nodes first, then connections, then service lists.
          inverses.addAll(deletedNodes);
          inverses.addAll(deletedReqs);
          for (final dsBefore in before.decisionServices) {
            if (removedIds.contains(dsBefore.id)) continue;
            final dsAfter = after.decisionServiceById(dsBefore.id);
            if (dsAfter == null) continue;
            final nextProps = <String, Object?>{};
            final prevProps = <String, Object?>{};
            if (!_listEq(dsBefore.outputDecisionIds, dsAfter.outputDecisionIds)) {
              nextProps['outputDecisionIds'] = dsAfter.outputDecisionIds;
              prevProps['outputDecisionIds'] = dsBefore.outputDecisionIds;
            }
            if (!_listEq(
              dsBefore.encapsulatedDecisionIds,
              dsAfter.encapsulatedDecisionIds,
            )) {
              nextProps['encapsulatedDecisionIds'] =
                  dsAfter.encapsulatedDecisionIds;
              prevProps['encapsulatedDecisionIds'] =
                  dsBefore.encapsulatedDecisionIds;
            }
            if (!_listEq(dsBefore.inputDecisionIds, dsAfter.inputDecisionIds)) {
              nextProps['inputDecisionIds'] = dsAfter.inputDecisionIds;
              prevProps['inputDecisionIds'] = dsBefore.inputDecisionIds;
            }
            if (!_listEq(dsBefore.inputDataIds, dsAfter.inputDataIds)) {
              nextProps['inputDataIds'] = dsAfter.inputDataIds;
              prevProps['inputDataIds'] = dsBefore.inputDataIds;
            }
            if (nextProps.isNotEmpty) {
              muts.add(
                UpdatePropertiesMutation(
                  elementId: dsAfter.id,
                  properties: nextProps,
                  previousProperties: prevProps,
                ),
              );
              inverses.add(
                UpdatePropertiesMutation(
                  elementId: dsAfter.id,
                  properties: prevProps,
                  previousProperties: nextProps,
                ),
              );
            }
          }
          return;
        }

      case 'updateNode':
      case 'updateNodeDetails':
        if (elementId != null) {
          final pair = _diffNodeMetadata(before, after, elementId);
          if (pair != null) {
            muts.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: pair.$1,
                previousProperties: pair.$2,
              ),
            );
            inverses.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: pair.$2,
                previousProperties: pair.$1,
              ),
            );
            return;
          }
        }

      case 'setHitPolicy':
        if (elementId != null) {
          final dtB = _tableById(before, elementId);
          final dtA = _tableById(after, elementId);
          if (dtB != null && dtA != null) {
            final next = <String, Object?>{
              'hitPolicy': dtA.hitPolicy.name,
              'aggregation': dtA.aggregation.name,
            };
            final prev = <String, Object?>{
              'hitPolicy': dtB.hitPolicy.name,
              'aggregation': dtB.aggregation.name,
            };
            muts.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: next,
                previousProperties: prev,
              ),
            );
            inverses.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: prev,
                previousProperties: next,
              ),
            );
            return;
          }
        }

      case 'setRuleCell':
        if (elementId != null) {
          final dtB = _tableById(before, elementId);
          final dtA = _tableById(after, elementId);
          if (dtB != null && dtA != null) {
            for (var r = 0; r < dtA.rules.length; r++) {
              final rA = dtA.rules[r];
              final rB = r < dtB.rules.length ? dtB.rules[r] : null;
              for (var c = 0; c < rA.inputEntries.length; c++) {
                final oldVal = rB != null && c < rB.inputEntries.length
                    ? rB.inputEntries[c]
                    : '';
                final newVal = rA.inputEntries[c];
                if (oldVal != newVal) {
                  final next = <String, Object?>{
                    'ruleCell': <String, Object?>{
                      'ruleIndex': r,
                      'isInput': true,
                      'columnIndex': c,
                      'expression': newVal,
                    },
                  };
                  final prev = <String, Object?>{
                    'ruleCell': <String, Object?>{
                      'ruleIndex': r,
                      'isInput': true,
                      'columnIndex': c,
                      'expression': oldVal,
                    },
                  };
                  muts.add(
                    UpdatePropertiesMutation(
                      elementId: elementId,
                      properties: next,
                      previousProperties: prev,
                    ),
                  );
                  inverses.add(
                    UpdatePropertiesMutation(
                      elementId: elementId,
                      properties: prev,
                      previousProperties: next,
                    ),
                  );
                }
              }
              for (var c = 0; c < rA.outputEntries.length; c++) {
                final oldVal = rB != null && c < rB.outputEntries.length
                    ? rB.outputEntries[c]
                    : '';
                final newVal = rA.outputEntries[c];
                if (oldVal != newVal) {
                  final next = <String, Object?>{
                    'ruleCell': <String, Object?>{
                      'ruleIndex': r,
                      'isInput': false,
                      'columnIndex': c,
                      'expression': newVal,
                    },
                  };
                  final prev = <String, Object?>{
                    'ruleCell': <String, Object?>{
                      'ruleIndex': r,
                      'isInput': false,
                      'columnIndex': c,
                      'expression': oldVal,
                    },
                  };
                  muts.add(
                    UpdatePropertiesMutation(
                      elementId: elementId,
                      properties: next,
                      previousProperties: prev,
                    ),
                  );
                  inverses.add(
                    UpdatePropertiesMutation(
                      elementId: elementId,
                      properties: prev,
                      previousProperties: next,
                    ),
                  );
                }
              }
            }
            if (muts.isNotEmpty) return;
          }
        }

      case 'setRuleDescription':
        if (elementId != null) {
          final dtB = _tableById(before, elementId);
          final dtA = _tableById(after, elementId);
          if (dtB != null && dtA != null) {
            for (var r = 0; r < dtA.rules.length; r++) {
              final oldDesc = r < dtB.rules.length
                  ? dtB.rules[r].description
                  : null;
              final newDesc = dtA.rules[r].description;
              if (oldDesc != newDesc) {
                final next = <String, Object?>{
                  'ruleDescription': <String, Object?>{
                    'ruleIndex': r,
                    'description': newDesc,
                  },
                };
                final prev = <String, Object?>{
                  'ruleDescription': <String, Object?>{
                    'ruleIndex': r,
                    'description': oldDesc,
                  },
                };
                muts.add(
                  UpdatePropertiesMutation(
                    elementId: elementId,
                    properties: next,
                    previousProperties: prev,
                  ),
                );
                inverses.add(
                  UpdatePropertiesMutation(
                    elementId: elementId,
                    properties: prev,
                    previousProperties: next,
                  ),
                );
              }
            }
            if (muts.isNotEmpty) return;
          }
        }

      case 'updateInputClause':
        if (elementId != null) {
          final dtB = _tableById(before, elementId);
          final dtA = _tableById(after, elementId);
          if (dtB != null && dtA != null && dtB.inputs.length == dtA.inputs.length) {
            for (var i = 0; i < dtA.inputs.length; i++) {
              final bJson = dtB.inputs[i].toJson();
              final aJson = dtA.inputs[i].toJson();
              if (!_mapEq(bJson, aJson)) {
                final next = <String, Object?>{
                  'inputClause': <String, Object?>{'index': i, 'clause': aJson},
                };
                final prev = <String, Object?>{
                  'inputClause': <String, Object?>{'index': i, 'clause': bJson},
                };
                muts.add(
                  UpdatePropertiesMutation(
                    elementId: elementId,
                    properties: next,
                    previousProperties: prev,
                  ),
                );
                inverses.add(
                  UpdatePropertiesMutation(
                    elementId: elementId,
                    properties: prev,
                    previousProperties: next,
                  ),
                );
              }
            }
            if (muts.isNotEmpty) return;
          }
        }

      case 'updateOutputClause':
        if (elementId != null) {
          final dtB = _tableById(before, elementId);
          final dtA = _tableById(after, elementId);
          if (dtB != null && dtA != null && dtB.outputs.length == dtA.outputs.length) {
            for (var i = 0; i < dtA.outputs.length; i++) {
              final bJson = dtB.outputs[i].toJson();
              final aJson = dtA.outputs[i].toJson();
              if (!_mapEq(bJson, aJson)) {
                final next = <String, Object?>{
                  'outputClause': <String, Object?>{'index': i, 'clause': aJson},
                };
                final prev = <String, Object?>{
                  'outputClause': <String, Object?>{'index': i, 'clause': bJson},
                };
                muts.add(
                  UpdatePropertiesMutation(
                    elementId: elementId,
                    properties: next,
                    previousProperties: prev,
                  ),
                );
                inverses.add(
                  UpdatePropertiesMutation(
                    elementId: elementId,
                    properties: prev,
                    previousProperties: next,
                  ),
                );
              }
            }
            if (muts.isNotEmpty) return;
          }
        }

      case 'addInputClause':
      case 'removeInputClause':
      case 'addOutputClause':
      case 'removeOutputClause':
      case 'addRule':
      case 'removeRule':
      case 'reorderRule':
        if (elementId != null) {
          final dtB = _tableById(before, elementId);
          final dtA = _tableById(after, elementId);
          if (dtB != null && dtA != null) {
            final next = <String, Object?>{'decisionTable': dtA.toJson()};
            final prev = <String, Object?>{'decisionTable': dtB.toJson()};
            muts.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: next,
                previousProperties: prev,
              ),
            );
            inverses.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: prev,
                previousProperties: next,
              ),
            );
            return;
          }
        }

      case 'setLiteralExpression':
        if (elementId != null) {
          final bEl = before.elementById(elementId);
          final aEl = after.elementById(elementId);
          final bLogic = bEl == null ? null : _logicOn(bEl);
          final aLogic = aEl == null ? null : _logicOn(aEl);
          if (bLogic is DmnLiteralExpression &&
              aLogic is DmnLiteralExpression) {
            final next = <String, Object?>{'literalText': aLogic.text};
            final prev = <String, Object?>{'literalText': bLogic.text};
            muts.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: next,
                previousProperties: prev,
              ),
            );
            inverses.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: prev,
                previousProperties: next,
              ),
            );
            return;
          }
          if (bEl != null && aEl != null) {
            final next = <String, Object?>{'decisionLogic': aLogic?.toJson()};
            final prev = <String, Object?>{'decisionLogic': bLogic?.toJson()};
            muts.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: next,
                previousProperties: prev,
              ),
            );
            inverses.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: prev,
                previousProperties: next,
              ),
            );
            return;
          }
        }

      case 'setContextEntry':
      case 'removeContextEntry':
        if (elementId != null) {
          final bEl = before.elementById(elementId);
          final aEl = after.elementById(elementId);
          final bLogic = bEl == null ? null : _logicOn(bEl);
          final aLogic = aEl == null ? null : _logicOn(aEl);
          if (bLogic is DmnContext && aLogic is DmnContext) {
            final next = <String, Object?>{
              'contextEntries': aLogic.entries.map((e) => e.toJson()).toList(),
            };
            final prev = <String, Object?>{
              'contextEntries': bLogic.entries.map((e) => e.toJson()).toList(),
            };
            muts.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: next,
                previousProperties: prev,
              ),
            );
            inverses.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: prev,
                previousProperties: next,
              ),
            );
            return;
          }
          if (bEl != null && aEl != null) {
            final next = <String, Object?>{'decisionLogic': aLogic?.toJson()};
            final prev = <String, Object?>{'decisionLogic': bLogic?.toJson()};
            muts.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: next,
                previousProperties: prev,
              ),
            );
            inverses.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: prev,
                previousProperties: next,
              ),
            );
            return;
          }
        }

      case 'setDecisionLogic':
        if (elementId != null) {
          final bEl = before.elementById(elementId);
          final aEl = after.elementById(elementId);
          if (bEl != null && aEl != null) {
            final next = <String, Object?>{
              'decisionLogic': _logicOn(aEl)?.toJson(),
            };
            final prev = <String, Object?>{
              'decisionLogic': _logicOn(bEl)?.toJson(),
            };
            muts.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: next,
                previousProperties: prev,
              ),
            );
            inverses.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: prev,
                previousProperties: next,
              ),
            );
            return;
          }
        }

      case 'updateBkmLogic':
        if (elementId != null) {
          final bBkm = before.bkmById(elementId);
          final aBkm = after.bkmById(elementId);
          if (bBkm != null && aBkm != null) {
            final next = <String, Object?>{
              'encapsulatedLogic': aBkm.encapsulatedLogic?.toJson(),
            };
            final prev = <String, Object?>{
              'encapsulatedLogic': bBkm.encapsulatedLogic?.toJson(),
            };
            muts.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: next,
                previousProperties: prev,
              ),
            );
            inverses.add(
              UpdatePropertiesMutation(
                elementId: elementId,
                properties: prev,
                previousProperties: next,
              ),
            );
            return;
          }
        }
    }

    // Fallback for bulk autoLayout or unmapped custom mutations.
    muts.add(
      DomainCustomMutation(
        domain: 'dmn',
        action: 'documentReplace',
        elementId: elementId,
        payload: <String, Object?>{
          'subAction': subAction,
          'json': const DmnJsonCodec().encode(after, pretty: false),
        },
      ),
    );
    inverses.add(
      DomainCustomMutation(
        domain: 'dmn',
        action: 'documentReplace',
        elementId: elementId,
        payload: <String, Object?>{
          'subAction': 'undo:$subAction',
          'json': const DmnJsonCodec().encode(before, pretty: false),
        },
      ),
    );
  }

  CreateElementMutation? _createMutationForNode(
    DmnDefinitions defs,
    String id,
  ) {
    final el = defs.elementById(id);
    return switch (el) {
      final DmnDecision d => CreateElementMutation(
        elementId: d.id,
        elementType: DmnSceneBuilder.decisionType,
        parentId: defs.diagramId,
        x: d.bounds?.x ?? 160,
        y: d.bounds?.y ?? 120,
        width: d.bounds?.width ?? 180,
        height: d.bounds?.height ?? 80,
        properties: <String, Object?>{
          'name': d.name,
          'variable': d.variable.toJson(),
          if (d.description != null) 'description': d.description,
          if (d.question != null) 'question': d.question,
          if (d.allowedAnswers != null) 'allowedAnswers': d.allowedAnswers,
          if (d.decisionLogic != null)
            'decisionLogic': d.decisionLogic!.toJson(),
        },
      ),
      final DmnInputData i => CreateElementMutation(
        elementId: i.id,
        elementType: DmnSceneBuilder.inputDataType,
        parentId: defs.diagramId,
        x: i.bounds?.x ?? 160,
        y: i.bounds?.y ?? 280,
        width: i.bounds?.width ?? 140,
        height: i.bounds?.height ?? 48,
        properties: <String, Object?>{
          'name': i.name,
          'variable': i.variable.toJson(),
          if (i.description != null) 'description': i.description,
        },
      ),
      final DmnBusinessKnowledgeModel b => CreateElementMutation(
        elementId: b.id,
        elementType: DmnSceneBuilder.bkmType,
        parentId: defs.diagramId,
        x: b.bounds?.x ?? 160,
        y: b.bounds?.y ?? 390,
        width: b.bounds?.width ?? 150,
        height: b.bounds?.height ?? 52,
        properties: <String, Object?>{
          'name': b.name,
          'variable': b.variable.toJson(),
          if (b.description != null) 'description': b.description,
          if (b.encapsulatedLogic != null)
            'encapsulatedLogic': b.encapsulatedLogic!.toJson(),
        },
      ),
      final DmnKnowledgeSource k => CreateElementMutation(
        elementId: k.id,
        elementType: DmnSceneBuilder.knowledgeSourceType,
        parentId: defs.diagramId,
        x: k.bounds?.x ?? 430,
        y: k.bounds?.y ?? 270,
        width: k.bounds?.width ?? 120,
        height: k.bounds?.height ?? 68,
        properties: <String, Object?>{
          'name': k.name,
          if (k.description != null) 'description': k.description,
          if (k.type != null) 'type': k.type,
          if (k.locationUri != null) 'locationUri': k.locationUri,
        },
      ),
      final DmnDecisionService s => CreateElementMutation(
        elementId: s.id,
        elementType: DmnSceneBuilder.decisionServiceType,
        parentId: defs.diagramId,
        x: s.bounds?.x ?? 100,
        y: s.bounds?.y ?? 60,
        width: s.bounds?.width ?? 380,
        height: s.bounds?.height ?? 260,
        properties: <String, Object?>{
          'name': s.name,
          if (s.description != null) 'description': s.description,
          'outputDecisionIds': List<String>.of(s.outputDecisionIds),
          'encapsulatedDecisionIds': List<String>.of(s.encapsulatedDecisionIds),
          'inputDecisionIds': List<String>.of(s.inputDecisionIds),
          'inputDataIds': List<String>.of(s.inputDataIds),
          if (s.dividerY != null) 'dividerY': s.dividerY,
        },
      ),
      final DmnTextAnnotation a => CreateElementMutation(
        elementId: a.id,
        elementType: DmnSceneBuilder.textAnnotationType,
        parentId: defs.diagramId,
        x: a.bounds?.x ?? 460,
        y: a.bounds?.y ?? 120,
        width: a.bounds?.width ?? 140,
        height: a.bounds?.height ?? 56,
        properties: <String, Object?>{'text': a.text},
      ),
      _ => null,
    };
  }

  (Map<String, Object?>, Map<String, Object?>)? _diffNodeMetadata(
    DmnDefinitions before,
    DmnDefinitions after,
    String id,
  ) {
    final b = before.elementById(id);
    final a = after.elementById(id);
    if (b == null || a == null) return null;
    final next = <String, Object?>{};
    final prev = <String, Object?>{};

    void diff(String key, Object? oldVal, Object? newVal) {
      if (oldVal != newVal) {
        next[key] = newVal;
        prev[key] = oldVal;
      }
    }

    if (b is DmnDecision && a is DmnDecision) {
      diff('name', b.name, a.name);
      diff('variableName', b.variable.name, a.variable.name);
      diff('typeRef', b.variable.typeRef, a.variable.typeRef);
      diff('description', b.description, a.description);
    } else if (b is DmnInputData && a is DmnInputData) {
      diff('name', b.name, a.name);
      diff('variableName', b.variable.name, a.variable.name);
      diff('typeRef', b.variable.typeRef, a.variable.typeRef);
      diff('description', b.description, a.description);
    } else if (b is DmnBusinessKnowledgeModel &&
        a is DmnBusinessKnowledgeModel) {
      diff('name', b.name, a.name);
      diff('variableName', b.variable.name, a.variable.name);
      diff('typeRef', b.variable.typeRef, a.variable.typeRef);
      diff('description', b.description, a.description);
    } else if (b is DmnKnowledgeSource && a is DmnKnowledgeSource) {
      diff('name', b.name, a.name);
      diff('description', b.description, a.description);
    } else if (b is DmnDecisionService && a is DmnDecisionService) {
      diff('name', b.name, a.name);
      diff('description', b.description, a.description);
    } else if (b is DmnTextAnnotation && a is DmnTextAnnotation) {
      diff('text', b.text, a.text);
    }
    return next.isEmpty ? null : (next, prev);
  }

  static DmnDecisionLogic? _logicOn(Object el) => switch (el) {
    final DmnDecision d => d.decisionLogic,
    final DmnBusinessKnowledgeModel b => b.encapsulatedLogic?.body,
    _ => null,
  };

  static void _setLogicOn(Object el, DmnDecisionLogic logic) {
    if (el is DmnDecision) {
      el.decisionLogic = logic;
    } else if (el is DmnBusinessKnowledgeModel) {
      final fn = el.encapsulatedLogic ??= DmnFunctionDefinition(
        id: 'Fn_${el.id}',
      );
      fn.body = logic;
    }
  }

  static DmnDecisionTable? _tableOn(Object el) {
    final logic = _logicOn(el);
    return logic is DmnDecisionTable ? logic : null;
  }

  static DmnDecisionTable? _tableById(DmnDefinitions defs, String id) {
    final el = defs.elementById(id);
    return el == null ? null : _tableOn(el);
  }

  static DmnRequirementKind _requirementKindFromType(String type) =>
      switch (type) {
        DmnSceneBuilder.knowledgeReqType => DmnRequirementKind.knowledge,
        DmnSceneBuilder.authorityReqType => DmnRequirementKind.authority,
        DmnSceneBuilder.associationType => DmnRequirementKind.association,
        _ => DmnRequirementKind.information,
      };

  static double _defaultWidth(String type) => switch (type) {
    DmnSceneBuilder.decisionType => 180,
    DmnSceneBuilder.inputDataType => 140,
    DmnSceneBuilder.bkmType => 150,
    DmnSceneBuilder.knowledgeSourceType => 120,
    DmnSceneBuilder.decisionServiceType => 360,
    DmnSceneBuilder.textAnnotationType => 150,
    _ => 160,
  };

  static double _defaultHeight(String type) => switch (type) {
    DmnSceneBuilder.decisionType => 80,
    DmnSceneBuilder.inputDataType => 48,
    DmnSceneBuilder.bkmType => 52,
    DmnSceneBuilder.knowledgeSourceType => 68,
    DmnSceneBuilder.decisionServiceType => 240,
    DmnSceneBuilder.textAnnotationType => 56,
    _ => 60,
  };

  static List<String> _stringList(Object? raw) => raw is List
      ? raw.whereType<String>().toList()
      : const <String>[];

  static bool _listEq(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _mapEq(Map<String, Object?> a, Map<String, Object?> b) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || b[e.key] != e.value) return false;
    }
    return true;
  }

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
