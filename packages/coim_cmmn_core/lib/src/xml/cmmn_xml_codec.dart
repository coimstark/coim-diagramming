import 'package:xml/xml.dart';

import '../model/cmmn_model.dart';

/// OMG CMMN 1.1 XML codec supporting `cmmn:definitions`, `case`,
/// `casePlanModel`, `planItem`, `discretionaryItem`, `planningTable`, `stage`,
/// `task`/`humanTask`/`processTask`/`decisionTask`/`caseTask`, `milestone`,
/// `eventListener`/`timerEventListener`/`userEventListener`, `sentry`
/// (`planItemOnPart` + `ifPart`), `entryCriterion`/`exitCriterion`,
/// `caseFileItem`, `caseRoles`, `textAnnotation`, `association`, and
/// `cmmndi:CMMNDI` shapes/edges.
final class CmmnXmlCodec {
  const CmmnXmlCodec();

  static const String cmmnNs = 'http://www.omg.org/spec/CMMN/20151109/MODEL';
  static const String cmmndiNs = 'http://www.omg.org/spec/CMMN/20151109/CMMNDI';
  static const String dcNs = 'http://www.omg.org/spec/CMMN/20151109/DC';
  static const String diNs = 'http://www.omg.org/spec/CMMN/20151109/DI';

  CmmnDefinitions decode(String xmlString) {
    final doc = XmlDocument.parse(xmlString);
    final root = doc.rootElement;
    if (root.localName != 'definitions') {
      throw FormatException(
        'Expected <definitions> root element, found <${root.name.qualified}>.',
      );
    }

    final extAttrs = <String, String>{};
    for (final a in root.attributes) {
      if (a.name.prefix == 'xmlns' ||
          a.localName == 'id' ||
          a.localName == 'name' ||
          a.localName == 'targetNamespace') {
        continue;
      }
      extAttrs[a.name.qualified] = a.value;
    }

    final shapeBounds = <String, CmmnBounds>{};
    final edgeWaypoints = <String, List<CmmnWaypoint>>{};
    var diagramId = 'CMMNDiagram_1';
    for (final di in root.childElements.where((e) => e.localName == 'CMMNDI')) {
      for (final diag in di.childElements.where((e) => e.localName == 'CMMNDiagram')) {
        diagramId = diag.getAttribute('id') ?? diagramId;
        for (final el in diag.childElements) {
          if (el.localName == 'CMMNShape') {
            final ref = el.getAttribute('cmmnElementRef');
            final b = el.childElements.where((c) => c.localName == 'Bounds').firstOrNull;
            if (ref != null && b != null) {
              shapeBounds[ref] = CmmnBounds(
                x: double.tryParse(b.getAttribute('x') ?? '') ?? 0,
                y: double.tryParse(b.getAttribute('y') ?? '') ?? 0,
                width: double.tryParse(b.getAttribute('width') ?? '') ?? 120,
                height: double.tryParse(b.getAttribute('height') ?? '') ?? 80,
              );
            }
          } else if (el.localName == 'CMMNEdge') {
            final ref = el.getAttribute('cmmnElementRef');
            if (ref != null) {
              edgeWaypoints[ref] = el.childElements
                  .where((c) => c.localName == 'waypoint')
                  .map(
                    (w) => CmmnWaypoint(
                      double.tryParse(w.getAttribute('x') ?? '') ?? 0,
                      double.tryParse(w.getAttribute('y') ?? '') ?? 0,
                    ),
                  )
                  .toList();
            }
          }
        }
      }
    }

    final cases = <CmmnCase>[];
    final preserved = <String>[];
    for (final el in root.childElements) {
      if (el.localName == 'case') {
        cases.add(_parseCase(el, shapeBounds, edgeWaypoints));
      } else if (el.localName != 'CMMNDI' && el.localName != 'caseFileItemDefinitions') {
        preserved.add(el.toXmlString());
      }
    }

    // Attach diagram bounds to criteria and plan items if parsed later.
    return CmmnDefinitions(
      id: root.getAttribute('id') ?? 'Definitions_1',
      name: root.getAttribute('name') ?? 'CMMN Definitions',
      targetNamespace: root.getAttribute('targetNamespace') ?? 'http://coim.uk/schema/cmmn',
      diagramId: diagramId,
      cases: cases,
      extensionAttributes: extAttrs,
      preservedUnknownXml: preserved,
    );
  }

  CmmnCase _parseCase(
    XmlElement el,
    Map<String, CmmnBounds> shapeBounds,
    Map<String, List<CmmnWaypoint>> edgeWaypoints,
  ) {
    final caseId = el.getAttribute('id') ?? 'Case_1';
    final caseName = el.getAttribute('name') ?? 'Case';
    final roles = <CmmnRole>[];
    for (final rolesEl in el.childElements.where((c) => c.localName == 'caseRoles')) {
      for (final r in rolesEl.childElements.where((c) => c.localName == 'role')) {
        roles.add(
          CmmnRole(
            id: r.getAttribute('id') ?? 'Role_${roles.length + 1}',
            name: r.getAttribute('name') ?? 'Role',
          ),
        );
      }
    }

    final cpEl = el.childElements.where((c) => c.localName == 'casePlanModel').firstOrNull;
    final cp = cpEl == null
        ? CmmnCasePlanModel(id: 'CasePlanModel_$caseId', name: caseName)
        : _parseCasePlanModel(cpEl, shapeBounds, edgeWaypoints);

    // Parse caseFileModel if present.
    for (final cfm in el.childElements.where((c) => c.localName == 'caseFileModel')) {
      for (final item in cfm.childElements.where((c) => c.localName == 'caseFileItem')) {
        final fId = item.getAttribute('id') ?? 'CFI_${cp.caseFileItems.length + 1}';
        cp.caseFileItems.add(
          CmmnCaseFileItem(
            id: fId,
            name: item.getAttribute('name') ?? fId,
            definitionType: item.getAttribute('definitionRef') ?? 'document',
            multiplicity: item.getAttribute('multiplicity') ?? 'Unspecified',
            bounds: shapeBounds[fId],
          ),
        );
      }
    }

    return CmmnCase(id: caseId, name: caseName, casePlanModel: cp, roles: roles);
  }

  CmmnCasePlanModel _parseCasePlanModel(
    XmlElement cpEl,
    Map<String, CmmnBounds> shapeBounds,
    Map<String, List<CmmnWaypoint>> edgeWaypoints,
  ) {
    final cpId = cpEl.getAttribute('id') ?? 'CasePlanModel_1';
    final cp = CmmnCasePlanModel(
      id: cpId,
      name: cpEl.getAttribute('name') ?? 'Case Plan Model',
      autoComplete: cpEl.getAttribute('autoComplete') == 'true',
      bounds: shapeBounds[cpId] ?? CmmnBounds(x: 40, y: 40, width: 720, height: 420),
    );

    final defMap = <String, XmlElement>{};
    void indexDefs(XmlElement container) {
      for (final c in container.childElements) {
        final id = c.getAttribute('id');
        if (id != null &&
            const <String>{
              'stage',
              'task',
              'humanTask',
              'processTask',
              'decisionTask',
              'caseTask',
              'milestone',
              'eventListener',
              'timerEventListener',
              'userEventListener',
            }.contains(c.localName)) {
          defMap[id] = c;
          if (c.localName == 'stage') indexDefs(c);
        }
      }
    }

    indexDefs(cpEl);

    void parseContainer(XmlElement container, String? parentStageId) {
      for (final c in container.childElements) {
        if (c.localName == 'planItem') {
          final piId = c.getAttribute('id') ?? 'PI_${cp.planItems.length + 1}';
          final defRef = c.getAttribute('definitionRef');
          final defEl = defRef == null ? null : defMap[defRef];
          final kind = _kindOfDef(defEl?.localName ?? 'task');
          final ctrlEl = c.childElements.where((x) => x.localName == 'itemControl').firstOrNull;
          final ctrl = CmmnItemControl(
            requiredRule: ctrlEl?.childElements.any((x) => x.localName == 'requiredRule') ?? false,
            repetitionRule: ctrlEl?.childElements.any((x) => x.localName == 'repetitionRule') ?? false,
            manualActivationRule:
                ctrlEl?.childElements.any((x) => x.localName == 'manualActivationRule') ?? false,
            autoComplete: defEl?.getAttribute('autoComplete') == 'true',
          );
          final pi = CmmnPlanItem(
            id: piId,
            name: c.getAttribute('name') ?? defEl?.getAttribute('name') ?? piId,
            kind: kind,
            taskKind: kind == CmmnPlanItemKind.task
                ? CmmnTaskKind.fromXml(defEl?.localName ?? 'task')
                : CmmnTaskKind.generic,
            eventListenerKind: kind == CmmnPlanItemKind.eventListener
                ? CmmnEventListenerKind.fromXml(defEl?.localName ?? 'eventListener')
                : CmmnEventListenerKind.generic,
            parentStageId: parentStageId,
            isBlocking: defEl?.getAttribute('isBlocking') != 'false',
            roleId: defEl?.getAttribute('performerRef'),
            description: defEl?.getAttribute('description') ?? '',
            itemControl: ctrl,
            bounds: shapeBounds[piId],
          );
          cp.planItems.add(pi);
          for (final cr in c.childElements) {
            if (cr.localName == 'entryCriterion' || cr.localName == 'exitCriterion') {
              final crId = cr.getAttribute('id') ?? 'Crit_${cp.criteria.length + 1}';
              cp.criteria.add(
                CmmnCriterion(
                  id: crId,
                  kind: cr.localName == 'exitCriterion'
                      ? CmmnCriterionKind.exit
                      : CmmnCriterionKind.entry,
                  planItemId: piId,
                  sentryRef: cr.getAttribute('sentryRef') ?? '',
                  bounds: shapeBounds[crId],
                ),
              );
            }
          }
          if (kind == CmmnPlanItemKind.stage && defEl != null) {
            parseContainer(defEl, piId);
          }
        } else if (c.localName == 'sentry') {
          final sId = c.getAttribute('id') ?? 'Sentry_${cp.sentries.length + 1}';
          final onParts = <CmmnPlanItemOnPart>[];
          for (final op in c.childElements.where((x) => x.localName == 'planItemOnPart')) {
            final opId = op.getAttribute('id') ?? 'OnPart_${sId}_${onParts.length + 1}';
            final evText = op.childElements
                .where((x) => x.localName == 'standardEvent')
                .firstOrNull
                ?.innerText
                .trim();
            onParts.add(
              CmmnPlanItemOnPart(
                id: opId,
                sourceRef: op.getAttribute('sourceRef') ?? '',
                standardEvent: CmmnStandardEvent.values.firstWhere(
                  (e) => e.name == evText,
                  orElse: () => CmmnStandardEvent.complete,
                ),
                waypoints: edgeWaypoints[opId],
              ),
            );
          }
          final ifText = c.childElements
              .where((x) => x.localName == 'ifPart')
              .firstOrNull
              ?.childElements
              .where((x) => x.localName == 'condition')
              .firstOrNull
              ?.innerText
              .trim();
          cp.sentries.add(
            CmmnSentry(
              id: sId,
              name: c.getAttribute('name') ?? '',
              ifPart: ifText?.isEmpty ?? true ? null : ifText,
              onParts: onParts,
            ),
          );
        } else if (c.localName == 'planningTable') {
          for (final di in c.childElements.where((x) => x.localName == 'discretionaryItem')) {
            final diId = di.getAttribute('id') ?? 'DI_${cp.planItems.length + 1}';
            final defRef = di.getAttribute('definitionRef');
            final defEl = defRef == null ? null : defMap[defRef];
            final kind = _kindOfDef(defEl?.localName ?? 'task');
            cp.planItems.add(
              CmmnPlanItem(
                id: diId,
                name: di.getAttribute('name') ?? defEl?.getAttribute('name') ?? diId,
                kind: kind,
                taskKind: kind == CmmnPlanItemKind.task
                    ? CmmnTaskKind.fromXml(defEl?.localName ?? 'task')
                    : CmmnTaskKind.generic,
                parentStageId: parentStageId,
                isDiscretionary: true,
                bounds: shapeBounds[diId],
              ),
            );
          }
        } else if (c.localName == 'exitCriterion') {
          final crId = c.getAttribute('id') ?? 'Crit_${cp.criteria.length + 1}';
          cp.criteria.add(
            CmmnCriterion(
              id: crId,
              kind: CmmnCriterionKind.exit,
              planItemId: cpId,
              sentryRef: c.getAttribute('sentryRef') ?? '',
              bounds: shapeBounds[crId],
            ),
          );
        } else if (c.localName == 'textAnnotation') {
          final aId = c.getAttribute('id') ?? 'Ann_${cp.textAnnotations.length + 1}';
          final text = c.childElements
                  .where((x) => x.localName == 'text')
                  .firstOrNull
                  ?.innerText ??
              '';
          cp.textAnnotations.add(
            CmmnTextAnnotation(id: aId, text: text, bounds: shapeBounds[aId]),
          );
        } else if (c.localName == 'association') {
          final assocId = c.getAttribute('id') ?? 'Assoc_${cp.associations.length + 1}';
          cp.associations.add(
            CmmnAssociation(
              id: assocId,
              sourceRef: c.getAttribute('sourceRef') ?? '',
              targetRef: c.getAttribute('targetRef') ?? '',
              waypoints: edgeWaypoints[assocId],
            ),
          );
        }
      }
    }

    parseContainer(cpEl, null);
    return cp;
  }

  CmmnPlanItemKind _kindOfDef(String localName) => switch (localName) {
    'stage' => CmmnPlanItemKind.stage,
    'milestone' => CmmnPlanItemKind.milestone,
    'eventListener' ||
    'timerEventListener' ||
    'userEventListener' => CmmnPlanItemKind.eventListener,
    _ => CmmnPlanItemKind.task,
  };

  String encode(CmmnDefinitions defs, {bool pretty = true}) {
    final b = XmlBuilder();
    b.processing('xml', 'version="1.0" encoding="UTF-8"');
    b.element(
      'cmmn:definitions',
      attributes: <String, String>{
        'xmlns:cmmn': cmmnNs,
        'xmlns:cmmndi': cmmndiNs,
        'xmlns:dc': dcNs,
        'xmlns:di': diNs,
        'id': defs.id,
        'name': defs.name,
        'targetNamespace': defs.targetNamespace,
        ...defs.extensionAttributes,
      },
      nest: () {
        for (final c in defs.cases) {
          b.element(
            'cmmn:case',
            attributes: <String, String>{'id': c.id, 'name': c.name},
            nest: () {
              final cp = c.casePlanModel;
              if (cp.caseFileItems.isNotEmpty) {
                b.element(
                  'cmmn:caseFileModel',
                  nest: () {
                    for (final f in cp.caseFileItems) {
                      b.element(
                        'cmmn:caseFileItem',
                        attributes: <String, String>{
                          'id': f.id,
                          'name': f.name,
                          'definitionRef': f.definitionType,
                          'multiplicity': f.multiplicity,
                        },
                      );
                    }
                  },
                );
              }
              if (c.roles.isNotEmpty) {
                b.element(
                  'cmmn:caseRoles',
                  nest: () {
                    for (final r in c.roles) {
                      b.element(
                        'cmmn:role',
                        attributes: <String, String>{'id': r.id, 'name': r.name},
                      );
                    }
                  },
                );
              }
              b.element(
                'cmmn:casePlanModel',
                attributes: <String, String>{
                  'id': cp.id,
                  'name': cp.name,
                  if (cp.autoComplete) 'autoComplete': 'true',
                },
                nest: () => _buildPlanContainer(b, cp, null),
              );
            },
          );
        }

        // Preserve unrecognized top-level fragments.
        for (final frag in defs.preservedUnknownXml) {
          try {
            b.xml(frag);
          } catch (_) {
            // Skip malformed fragments.
          }
        }

        // Emit CMMNDI.
        b.element(
          'cmmndi:CMMNDI',
          nest: () {
            b.element(
              'cmmndi:CMMNDiagram',
              attributes: <String, String>{'id': defs.diagramId},
              nest: () {
                for (final c in defs.cases) {
                  final cp = c.casePlanModel;
                  if (cp.bounds != null) {
                    _emitShape(b, cp.id, cp.bounds!);
                  }
                  for (final p in cp.planItems) {
                    if (p.bounds != null) _emitShape(b, p.id, p.bounds!);
                  }
                  for (final cr in cp.criteria) {
                    if (cr.bounds != null) _emitShape(b, cr.id, cr.bounds!);
                  }
                  for (final f in cp.caseFileItems) {
                    if (f.bounds != null) _emitShape(b, f.id, f.bounds!);
                  }
                  for (final a in cp.textAnnotations) {
                    if (a.bounds != null) _emitShape(b, a.id, a.bounds!);
                  }
                  for (final s in cp.sentries) {
                    for (final op in s.onParts) {
                      _emitEdge(b, op.id, op.waypoints);
                    }
                  }
                  for (final assoc in cp.associations) {
                    _emitEdge(b, assoc.id, assoc.waypoints);
                  }
                }
              },
            );
          },
        );
      },
    );
    return b.buildDocument().toXmlString(pretty: pretty);
  }

  void _buildPlanContainer(
    XmlBuilder b,
    CmmnCasePlanModel cp,
    String? parentStageId,
  ) {
    final children = cp.planItems.where((p) => p.parentStageId == parentStageId).toList();
    final regular = children.where((p) => !p.isDiscretionary).toList();
    final discretionary = children.where((p) => p.isDiscretionary).toList();

    for (final p in regular) {
      b.element(
        'cmmn:planItem',
        attributes: <String, String>{
          'id': p.id,
          'definitionRef': 'Def_${p.id}',
          if (p.name.isNotEmpty) 'name': p.name,
        },
        nest: () {
          if (p.itemControl.requiredRule ||
              p.itemControl.repetitionRule ||
              p.itemControl.manualActivationRule) {
            b.element(
              'cmmn:itemControl',
              nest: () {
                if (p.itemControl.requiredRule) b.element('cmmn:requiredRule');
                if (p.itemControl.repetitionRule) b.element('cmmn:repetitionRule');
                if (p.itemControl.manualActivationRule) {
                  b.element('cmmn:manualActivationRule');
                }
              },
            );
          }
          for (final cr in cp.criteria.where((x) => x.planItemId == p.id)) {
            b.element(
              cr.kind == CmmnCriterionKind.exit
                  ? 'cmmn:exitCriterion'
                  : 'cmmn:entryCriterion',
              attributes: <String, String>{
                'id': cr.id,
                'sentryRef': cr.sentryRef,
              },
            );
          }
        },
      );
    }

    if (discretionary.isNotEmpty) {
      b.element(
        'cmmn:planningTable',
        attributes: <String, String>{'id': 'PT_${parentStageId ?? cp.id}'},
        nest: () {
          for (final p in discretionary) {
            b.element(
              'cmmn:discretionaryItem',
              attributes: <String, String>{
                'id': p.id,
                'definitionRef': 'Def_${p.id}',
                if (p.name.isNotEmpty) 'name': p.name,
              },
            );
          }
        },
      );
    }

    // Emit definitions in the same container.
    for (final p in children) {
      final tag = switch (p.kind) {
        CmmnPlanItemKind.stage => 'cmmn:stage',
        CmmnPlanItemKind.milestone => 'cmmn:milestone',
        CmmnPlanItemKind.eventListener => 'cmmn:${p.eventListenerKind.xmlElement}',
        CmmnPlanItemKind.task => 'cmmn:${p.taskKind.xmlElement}',
      };
      b.element(
        tag,
        attributes: <String, String>{
          'id': 'Def_${p.id}',
          'name': p.name,
          if (!p.isBlocking && p.kind == CmmnPlanItemKind.task) 'isBlocking': 'false',
          if (p.roleId != null) 'performerRef': p.roleId!,
          if (p.itemControl.autoComplete && p.kind == CmmnPlanItemKind.stage)
            'autoComplete': 'true',
        },
        nest: p.kind == CmmnPlanItemKind.stage
            ? () => _buildPlanContainer(b, cp, p.id)
            : null,
      );
    }

    if (parentStageId == null) {
      for (final s in cp.sentries) {
        b.element(
          'cmmn:sentry',
          attributes: <String, String>{
            'id': s.id,
            if (s.name.isNotEmpty) 'name': s.name,
          },
          nest: () {
            for (final op in s.onParts) {
              b.element(
                'cmmn:planItemOnPart',
                attributes: <String, String>{
                  'id': op.id,
                  'sourceRef': op.sourceRef,
                },
                nest: () {
                  b.element('cmmn:standardEvent', nest: op.standardEvent.name);
                },
              );
            }
            if (s.ifPart != null && s.ifPart!.isNotEmpty) {
              b.element(
                'cmmn:ifPart',
                nest: () {
                  b.element('cmmn:condition', nest: s.ifPart!);
                },
              );
            }
          },
        );
      }
      for (final cr in cp.criteria.where((x) => x.planItemId == cp.id)) {
        b.element(
          'cmmn:exitCriterion',
          attributes: <String, String>{'id': cr.id, 'sentryRef': cr.sentryRef},
        );
      }
      for (final a in cp.textAnnotations) {
        b.element(
          'cmmn:textAnnotation',
          attributes: <String, String>{'id': a.id},
          nest: () => b.element('cmmn:text', nest: a.text),
        );
      }
      for (final assoc in cp.associations) {
        b.element(
          'cmmn:association',
          attributes: <String, String>{
            'id': assoc.id,
            'sourceRef': assoc.sourceRef,
            'targetRef': assoc.targetRef,
          },
        );
      }
    }
  }

  void _emitShape(XmlBuilder b, String refId, CmmnBounds bounds) {
    b.element(
      'cmmndi:CMMNShape',
      attributes: <String, String>{
        'id': 'Shape_$refId',
        'cmmnElementRef': refId,
      },
      nest: () {
        b.element(
          'dc:Bounds',
          attributes: <String, String>{
            'x': bounds.x.toStringAsFixed(1),
            'y': bounds.y.toStringAsFixed(1),
            'width': bounds.width.toStringAsFixed(1),
            'height': bounds.height.toStringAsFixed(1),
          },
        );
      },
    );
  }

  void _emitEdge(XmlBuilder b, String refId, List<CmmnWaypoint> wps) {
    if (wps.length < 2) return;
    b.element(
      'cmmndi:CMMNEdge',
      attributes: <String, String>{
        'id': 'Edge_$refId',
        'cmmnElementRef': refId,
      },
      nest: () {
        for (final wp in wps) {
          b.element(
            'di:waypoint',
            attributes: <String, String>{
              'x': wp.x.toStringAsFixed(1),
              'y': wp.y.toStringAsFixed(1),
            },
          );
        }
      },
    );
  }
}
