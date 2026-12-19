import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_dmn_core/coim_dmn_core.dart';

/// Server-side structural validator for DMN collaboration rooms checking
/// requirement endpoints, endpoint type legality, table integrity, resize
/// bounds, and full-document replace snapshots.
final class DmnCollabServerValidator implements CollabServerDomainValidator {
  const DmnCollabServerValidator();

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
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  }) {
    final errors = <String>[];
    final knownIds = <String>{};
    final deleted = <String>{};
    final elementTypes = <String, String>{};
    var hasFullState = false;

    void seedFromDefinitions(DmnDefinitions defs) {
      knownIds.clear();
      elementTypes.clear();
      deleted.clear();
      hasFullState = true;
      for (final d in defs.decisions) {
        knownIds.add(d.id);
        elementTypes[d.id] = DmnSceneBuilder.decisionType;
      }
      for (final i in defs.inputData) {
        knownIds.add(i.id);
        elementTypes[i.id] = DmnSceneBuilder.inputDataType;
      }
      for (final b in defs.businessKnowledgeModels) {
        knownIds.add(b.id);
        elementTypes[b.id] = DmnSceneBuilder.bkmType;
      }
      for (final k in defs.knowledgeSources) {
        knownIds.add(k.id);
        elementTypes[k.id] = DmnSceneBuilder.knowledgeSourceType;
      }
      for (final s in defs.decisionServices) {
        knownIds.add(s.id);
        elementTypes[s.id] = DmnSceneBuilder.decisionServiceType;
      }
      for (final a in defs.textAnnotations) {
        knownIds.add(a.id);
        elementTypes[a.id] = DmnSceneBuilder.textAnnotationType;
      }
      for (final r in defs.requirements) {
        knownIds.add(r.id);
      }
    }

    if (latestSnapshot != null &&
        latestSnapshot.serializedDocument.trim().isNotEmpty) {
      try {
        seedFromDefinitions(
          const DmnJsonCodec().decode(latestSnapshot.serializedDocument),
        );
      } catch (_) {
        // Snapshot malformed or non-JSON; fall back to op-log tracking.
      }
    }

    final snapshotRev = latestSnapshot?.revision;
    for (final op in committedOps) {
      if (snapshotRev != null &&
          op.serverRevision != null &&
          op.serverRevision! <= snapshotRev) {
        continue;
      }
      for (final m in op.mutations) {
        switch (m) {
          case CreateElementMutation():
            knownIds.add(m.elementId);
            elementTypes[m.elementId] = m.elementType;
            deleted.remove(m.elementId);
          case CreateConnectionMutation():
            knownIds.add(m.connectionId);
            deleted.remove(m.connectionId);
          case DeleteElementMutation():
            knownIds.remove(m.elementId);
            elementTypes.remove(m.elementId);
            deleted.add(m.elementId);
          case DomainCustomMutation():
            if (m.action == 'documentReplace' && m.payload['json'] is String) {
              try {
                seedFromDefinitions(
                  const DmnJsonCodec().decode(m.payload['json']! as String),
                );
              } catch (_) {}
            }
          default:
            break;
        }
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
            knownIds.add(m.elementId);
            elementTypes[m.elementId] = m.elementType;
            deleted.remove(m.elementId);
          }

        case DeleteElementMutation():
          if (m.elementId.trim().isEmpty) {
            errors.add('DMN delete mutation has an empty element ID.');
          } else {
            knownIds.remove(m.elementId);
            elementTypes.remove(m.elementId);
            deleted.add(m.elementId);
          }

        case CreateConnectionMutation():
          if (m.sourceId == m.targetId) {
            errors.add(
              'DMN requirement "${m.connectionId}" cannot reference the same node as source and target.',
            );
          } else if (deleted.contains(m.sourceId) ||
              deleted.contains(m.targetId)) {
            errors.add(
              'DMN requirement "${m.connectionId}" targets a deleted DRD element.',
            );
          } else if (hasFullState &&
              (!knownIds.contains(m.sourceId) ||
                  !knownIds.contains(m.targetId))) {
            errors.add(
              'DMN requirement "${m.connectionId}" references a missing DRD endpoint.',
            );
          } else {
            final srcType = elementTypes[m.sourceId];
            final tgtType = elementTypes[m.targetId];
            if (srcType != null &&
                tgtType != null &&
                !_isEndpointPairAllowed(srcType, tgtType, m.connectionType)) {
              errors.add(
                'DMN requirement "${m.connectionId}" ($srcType -> $tgtType) violates DMN rules.',
              );
            }
          }

        case UpdatePropertiesMutation():
          _validateTableProperties(m, errors);

        case ResizeElementMutation():
          if (m.bounds.width <= 0 || m.bounds.height <= 0) {
            errors.add(
              'DMN resize bounds for "${m.elementId}" must be positive.',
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

        default:
          break;
      }
    }
    return CollabValidationResult(structuralErrors: errors);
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
            'Aggregation "${dt.aggregation.xmlValue}" is only valid with COLLECT hit policy.',
          );
        }
        for (final rule in dt.rules) {
          if (rule.inputEntries.length != dt.inputs.length) {
            errors.add(
              'Rule "${rule.id}" has ${rule.inputEntries.length} input entries, expected ${dt.inputs.length}.',
            );
          }
          if (rule.outputEntries.length != dt.outputs.length) {
            errors.add(
              'Rule "${rule.id}" has ${rule.outputEntries.length} output entries, expected ${dt.outputs.length}.',
            );
          }
        }
      } catch (err) {
        errors.add('Malformed decisionTable payload for "${m.elementId}": $err');
      }
    }
    final cell = m.properties['ruleCell'];
    if (cell is Map) {
      final r = cell['ruleIndex'];
      final c = cell['columnIndex'];
      if (r is! int || r < 0 || c is! int || c < 0) {
        errors.add('Invalid ruleCell indices for "${m.elementId}".');
      }
      if (cell['expression'] is! String) {
        errors.add('Invalid ruleCell expression for "${m.elementId}".');
      }
    }
    if (m.properties.containsKey('hitPolicy') &&
        m.properties['hitPolicy'] is! String) {
      errors.add('Invalid hitPolicy value for "${m.elementId}".');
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
}
