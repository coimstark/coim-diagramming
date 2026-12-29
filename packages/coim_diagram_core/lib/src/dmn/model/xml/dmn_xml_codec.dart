import 'package:xml/xml.dart';

import '../model/dmn_model.dart';

/// Diagnostic produced by [DmnXmlCodec.decode].
final class DmnXmlDiagnostic {
  const DmnXmlDiagnostic(this.message);
  final String message;
  @override
  String toString() => message;
}

/// OMG DMN 1.1/1.2/1.3/1.4/1.5 + DMNDI XML round-trip codec.
///
/// Matches the `bpmn-io/dmn-js` / `dmn-moddle` namespace and element structure
/// (`https://www.omg.org/spec/DMN/20191111/MODEL/`, `DMNDI`, `DC`, `DI`).
final class DmnXmlCodec {
  const DmnXmlCodec();

  static const String dmnNs = 'https://www.omg.org/spec/DMN/20191111/MODEL/';
  static const String dmndiNs = 'https://www.omg.org/spec/DMN/20191111/DMNDI/';
  static const String dcNs = 'http://www.omg.org/spec/DMN/20180521/DC/';
  static const String diNs = 'http://www.omg.org/spec/DMN/20180521/DI/';

  /// Parses DMN XML into a [DmnDefinitions] model.
  DmnDefinitions decode(String xmlString) {
    final doc = XmlDocument.parse(xmlString);
    final root = doc.rootElement;
    if (root.localName != 'definitions') {
      throw FormatException(
        'Expected DMN <definitions> root element, found <${root.localName}>.',
      );
    }

    final extAttrs = <String, String>{};
    for (final attr in root.attributes) {
      final name = attr.name.qualified;
      if (name != 'id' &&
          name != 'name' &&
          name != 'namespace' &&
          !name.startsWith('xmlns')) {
        extAttrs[name] = attr.value;
      }
    }

    final defs = DmnDefinitions(
      id: root.getAttribute('id') ?? 'Definitions_1',
      name: root.getAttribute('name') ?? 'Definitions',
      namespace: root.getAttribute('namespace') ?? 'http://coim.uk/schema/dmn',
      extensionAttributes: extAttrs,
    );

    final reqCounter = _IdSeq();
    final shapeBounds = <String, DmnBounds>{};
    final dividerYs = <String, double>{};
    final edgeWaypoints = <String, List<DmnWaypoint>>{};

    for (final child in root.childElements) {
      switch (child.localName) {
        case 'decision':
          defs.decisions.add(_parseDecision(child, defs.requirements, reqCounter));
        case 'inputData':
          defs.inputData.add(_parseInputData(child));
        case 'businessKnowledgeModel':
          defs.businessKnowledgeModels.add(
            _parseBkm(child, defs.requirements, reqCounter),
          );
        case 'knowledgeSource':
          defs.knowledgeSources.add(
            _parseKnowledgeSource(child, defs.requirements, reqCounter),
          );
        case 'decisionService':
          defs.decisionServices.add(_parseDecisionService(child));
        case 'textAnnotation':
          defs.textAnnotations.add(_parseAnnotation(child));
        case 'association':
          final assoc = _parseAssociation(child, reqCounter);
          if (assoc != null) defs.requirements.add(assoc);
        case 'DMNDI':
          _parseDmndi(child, defs, shapeBounds, dividerYs, edgeWaypoints);
        default:
          defs.preservedUnknownXml.add(child.toXmlString());
      }
    }

    for (final entry in shapeBounds.entries) {
      defs.setBounds(entry.key, entry.value);
    }
    for (final entry in dividerYs.entries) {
      final ds = defs.decisionServiceById(entry.key);
      if (ds != null) ds.dividerY = entry.value;
    }
    for (final req in defs.requirements) {
      final wps = edgeWaypoints[req.id];
      if (wps != null && wps.isNotEmpty) {
        req.waypoints
          ..clear()
          ..addAll(wps);
      }
    }

    // Ensure every DRD node has sensible bounds if DMNDI was omitted.
    _ensureDefaultBounds(defs);
    return defs;
  }

  /// Serializes [defs] into formatted OMG DMN 1.3 XML including DMNDI.
  String encode(DmnDefinitions defs, {bool pretty = true}) {
    final builder = XmlBuilder();
    builder.processing('xml', 'version="1.0" encoding="UTF-8"');
    final rootAttrs = <String, String>{
      'xmlns': dmnNs,
      'xmlns:dmndi': dmndiNs,
      'xmlns:dc': dcNs,
      'xmlns:di': diNs,
      'id': defs.id,
      'name': defs.name,
      'namespace': defs.namespace,
      ...defs.extensionAttributes,
    };

    builder.element(
      'definitions',
      attributes: rootAttrs,
      nest: () {
        for (final input in defs.inputData) {
          _writeInputData(builder, input);
        }
        for (final bkm in defs.businessKnowledgeModels) {
          _writeBkm(builder, bkm, defs.requirements);
        }
        for (final ks in defs.knowledgeSources) {
          _writeKnowledgeSource(builder, ks, defs.requirements);
        }
        for (final dec in defs.decisions) {
          _writeDecision(builder, dec, defs.requirements);
        }
        for (final ds in defs.decisionServices) {
          _writeDecisionService(builder, ds);
        }
        for (final ann in defs.textAnnotations) {
          builder.element(
            'textAnnotation',
            attributes: {'id': ann.id},
            nest: () {
              builder.element('text', nest: ann.text);
            },
          );
        }
        for (final assoc in defs.requirements.where(
          (r) => r.kind == DmnRequirementKind.association,
        )) {
          builder.element(
            'association',
            attributes: {'id': assoc.id},
            nest: () {
              builder.element('sourceRef', attributes: {'href': '#${assoc.sourceId}'});
              builder.element('targetRef', attributes: {'href': '#${assoc.targetId}'});
            },
          );
        }
        for (final raw in defs.preservedUnknownXml) {
          try {
            final frag = XmlDocument.parse(raw).rootElement;
            builder.xml(frag.toXmlString());
          } catch (_) {
            // Skip corrupted raw fragment.
          }
        }
        _writeDmndi(builder, defs);
      },
    );

    return builder.buildDocument().toXmlString(pretty: pretty, indent: '  ');
  }

  DmnDecision _parseDecision(
    XmlElement el,
    List<DmnRequirement> reqs,
    _IdSeq seq,
  ) {
    final id = el.getAttribute('id') ?? seq.next('Decision');
    final name = el.getAttribute('name') ?? '';
    String? desc;
    String? question;
    String? allowed;
    DmnInformationItem? variable;
    DmnDecisionLogic? logic;

    for (final child in el.childElements) {
      switch (child.localName) {
        case 'description':
          desc = child.innerText.trim();
        case 'question':
          question = child.innerText.trim();
        case 'allowedAnswers':
          allowed = child.innerText.trim();
        case 'variable':
          variable = _parseInfoItem(child, fallbackName: name);
        case 'informationRequirement':
          final reqId = child.getAttribute('id') ?? seq.next('InfoReq');
          final src =
              _hrefTarget(child, 'requiredInput') ??
              _hrefTarget(child, 'requiredDecision');
          if (src != null) {
            reqs.add(
              DmnRequirement(
                id: reqId,
                kind: DmnRequirementKind.information,
                sourceId: src,
                targetId: id,
              ),
            );
          }
        case 'knowledgeRequirement':
          final reqId = child.getAttribute('id') ?? seq.next('KnowReq');
          final src = _hrefTarget(child, 'requiredKnowledge');
          if (src != null) {
            reqs.add(
              DmnRequirement(
                id: reqId,
                kind: DmnRequirementKind.knowledge,
                sourceId: src,
                targetId: id,
              ),
            );
          }
        case 'authorityRequirement':
          final reqId = child.getAttribute('id') ?? seq.next('AuthReq');
          final src =
              _hrefTarget(child, 'requiredAuthority') ??
              _hrefTarget(child, 'requiredDecision') ??
              _hrefTarget(child, 'requiredInput');
          if (src != null) {
            reqs.add(
              DmnRequirement(
                id: reqId,
                kind: DmnRequirementKind.authority,
                sourceId: src,
                targetId: id,
              ),
            );
          }
        default:
          logic ??= _parseLogic(child, seq);
      }
    }

    return DmnDecision(
      id: id,
      name: name,
      description: desc,
      question: question,
      allowedAnswers: allowed,
      variable: variable,
      decisionLogic: logic,
    );
  }

  DmnInputData _parseInputData(XmlElement el) {
    final name = el.getAttribute('name') ?? '';
    String? desc;
    DmnInformationItem? variable;
    for (final child in el.childElements) {
      if (child.localName == 'description') desc = child.innerText.trim();
      if (child.localName == 'variable') {
        variable = _parseInfoItem(child, fallbackName: name);
      }
    }
    return DmnInputData(
      id: el.getAttribute('id') ?? 'InputData_1',
      name: name,
      description: desc,
      variable: variable,
    );
  }

  DmnBusinessKnowledgeModel _parseBkm(
    XmlElement el,
    List<DmnRequirement> reqs,
    _IdSeq seq,
  ) {
    final id = el.getAttribute('id') ?? seq.next('BKM');
    final name = el.getAttribute('name') ?? '';
    String? desc;
    DmnInformationItem? variable;
    DmnFunctionDefinition? fn;

    for (final child in el.childElements) {
      switch (child.localName) {
        case 'description':
          desc = child.innerText.trim();
        case 'variable':
          variable = _parseInfoItem(child, fallbackName: name);
        case 'encapsulatedLogic':
          final parsed = _parseLogic(child, seq);
          if (parsed is DmnFunctionDefinition) fn = parsed;
        case 'knowledgeRequirement':
          final src = _hrefTarget(child, 'requiredKnowledge');
          if (src != null) {
            reqs.add(
              DmnRequirement(
                id: child.getAttribute('id') ?? seq.next('KnowReq'),
                kind: DmnRequirementKind.knowledge,
                sourceId: src,
                targetId: id,
              ),
            );
          }
        case 'authorityRequirement':
          final src = _hrefTarget(child, 'requiredAuthority');
          if (src != null) {
            reqs.add(
              DmnRequirement(
                id: child.getAttribute('id') ?? seq.next('AuthReq'),
                kind: DmnRequirementKind.authority,
                sourceId: src,
                targetId: id,
              ),
            );
          }
      }
    }
    return DmnBusinessKnowledgeModel(
      id: id,
      name: name,
      description: desc,
      variable: variable,
      encapsulatedLogic: fn,
    );
  }

  DmnKnowledgeSource _parseKnowledgeSource(
    XmlElement el,
    List<DmnRequirement> reqs,
    _IdSeq seq,
  ) {
    final id = el.getAttribute('id') ?? seq.next('KS');
    String? desc;
    String? type;
    for (final child in el.childElements) {
      if (child.localName == 'description') desc = child.innerText.trim();
      if (child.localName == 'type') type = child.innerText.trim();
      if (child.localName == 'authorityRequirement') {
        final src =
            _hrefTarget(child, 'requiredAuthority') ??
            _hrefTarget(child, 'requiredDecision') ??
            _hrefTarget(child, 'requiredInput');
        if (src != null) {
          reqs.add(
            DmnRequirement(
              id: child.getAttribute('id') ?? seq.next('AuthReq'),
              kind: DmnRequirementKind.authority,
              sourceId: src,
              targetId: id,
            ),
          );
        }
      }
    }
    return DmnKnowledgeSource(
      id: id,
      name: el.getAttribute('name') ?? '',
      description: desc,
      type: type,
      locationUri: el.getAttribute('locationURI'),
    );
  }

  DmnDecisionService _parseDecisionService(XmlElement el) {
    final outIds = <String>[];
    final encIds = <String>[];
    final inDecIds = <String>[];
    final inDataIds = <String>[];
    String? desc;
    for (final child in el.childElements) {
      switch (child.localName) {
        case 'description':
          desc = child.innerText.trim();
        case 'outputDecision':
          final h = _cleanHref(child.getAttribute('href'));
          if (h != null) outIds.add(h);
        case 'encapsulatedDecision':
          final h = _cleanHref(child.getAttribute('href'));
          if (h != null) encIds.add(h);
        case 'inputDecision':
          final h = _cleanHref(child.getAttribute('href'));
          if (h != null) inDecIds.add(h);
        case 'inputData':
          final h = _cleanHref(child.getAttribute('href'));
          if (h != null) inDataIds.add(h);
      }
    }
    return DmnDecisionService(
      id: el.getAttribute('id') ?? 'DecisionService_1',
      name: el.getAttribute('name') ?? '',
      description: desc,
      outputDecisionIds: outIds,
      encapsulatedDecisionIds: encIds,
      inputDecisionIds: inDecIds,
      inputDataIds: inDataIds,
    );
  }

  DmnTextAnnotation _parseAnnotation(XmlElement el) {
    final textEl = el.childElements.where((c) => c.localName == 'text').firstOrNull;
    return DmnTextAnnotation(
      id: el.getAttribute('id') ?? 'TextAnnotation_1',
      text: textEl?.innerText ?? '',
    );
  }

  DmnRequirement? _parseAssociation(XmlElement el, _IdSeq seq) {
    final src = _hrefTarget(el, 'sourceRef');
    final tgt = _hrefTarget(el, 'targetRef');
    if (src == null || tgt == null) return null;
    return DmnRequirement(
      id: el.getAttribute('id') ?? seq.next('Assoc'),
      kind: DmnRequirementKind.association,
      sourceId: src,
      targetId: tgt,
    );
  }

  DmnInformationItem _parseInfoItem(XmlElement el, {String fallbackName = ''}) =>
      DmnInformationItem(
        id: el.getAttribute('id'),
        name: el.getAttribute('name') ?? fallbackName,
        typeRef: el.getAttribute('typeRef'),
      );

  DmnDecisionLogic? _parseLogic(XmlElement el, _IdSeq seq) {
    switch (el.localName) {
      case 'decisionTable':
        final inputs = <DmnInputClause>[];
        final outputs = <DmnOutputClause>[];
        final rules = <DmnDecisionRule>[];
        final annotations = <String>[];
        for (final c in el.childElements) {
          if (c.localName == 'input') {
            final expr = c.childElements
                .where((e) => e.localName == 'inputExpression')
                .firstOrNull;
            final text = expr?.childElements
                .where((e) => e.localName == 'text')
                .firstOrNull
                ?.innerText;
            final inputVals = c.childElements
                .where((e) => e.localName == 'inputValues')
                .firstOrNull
                ?.childElements
                .where((e) => e.localName == 'text')
                .firstOrNull
                ?.innerText;
            inputs.add(
              DmnInputClause(
                id: c.getAttribute('id') ?? seq.next('Input'),
                label: c.getAttribute('label') ?? '',
                expression: (text ?? '').trim(),
                typeRef: expr?.getAttribute('typeRef'),
                inputValues: inputVals?.trim(),
                expressionLanguage:
                    expr?.getAttribute('expressionLanguage') ?? 'feel',
              ),
            );
          } else if (c.localName == 'output') {
            final outVals = c.childElements
                .where((e) => e.localName == 'outputValues')
                .firstOrNull
                ?.childElements
                .where((e) => e.localName == 'text')
                .firstOrNull
                ?.innerText;
            final defOut = c.childElements
                .where((e) => e.localName == 'defaultOutputEntry')
                .firstOrNull
                ?.childElements
                .where((e) => e.localName == 'text')
                .firstOrNull
                ?.innerText;
            outputs.add(
              DmnOutputClause(
                id: c.getAttribute('id') ?? seq.next('Output'),
                label: c.getAttribute('label') ?? '',
                name: c.getAttribute('name') ?? '',
                typeRef: c.getAttribute('typeRef'),
                outputValues: outVals?.trim(),
                defaultOutputEntry: defOut?.trim(),
              ),
            );
          } else if (c.localName == 'rule') {
            final ins = <String>[];
            final outs = <String>[];
            final anns = <String>[];
            String? desc;
            for (final rc in c.childElements) {
              if (rc.localName == 'description') {
                desc = rc.innerText.trim();
              } else if (rc.localName == 'inputEntry') {
                ins.add(_childText(rc));
              } else if (rc.localName == 'outputEntry') {
                outs.add(_childText(rc));
              } else if (rc.localName == 'annotationEntry') {
                anns.add(_childText(rc));
              }
            }
            rules.add(
              DmnDecisionRule(
                id: c.getAttribute('id') ?? seq.next('Rule'),
                description: desc,
                inputEntries: ins,
                outputEntries: outs,
                annotationEntries: anns,
              ),
            );
          } else if (c.localName == 'annotation') {
            annotations.add(c.getAttribute('name') ?? '');
          }
        }
        return DmnDecisionTable(
          id: el.getAttribute('id') ?? seq.next('DecisionTable'),
          hitPolicy: DmnHitPolicy.fromXml(el.getAttribute('hitPolicy')),
          aggregation: DmnBuiltinAggregator.fromXml(
            el.getAttribute('aggregation'),
          ),
          inputs: inputs,
          outputs: outputs,
          rules: rules,
          annotations: annotations,
        );
      case 'literalExpression':
        return DmnLiteralExpression(
          id: el.getAttribute('id') ?? seq.next('LiteralExpr'),
          text: _childText(el),
          expressionLanguage: el.getAttribute('expressionLanguage') ?? 'feel',
          typeRef: el.getAttribute('typeRef'),
        );
      case 'context':
        final entries = <DmnContextEntry>[];
        for (final ce in el.childElements.where(
          (c) => c.localName == 'contextEntry',
        )) {
          DmnInformationItem? v;
          DmnDecisionLogic? val;
          for (final cc in ce.childElements) {
            if (cc.localName == 'variable') {
              v = _parseInfoItem(cc);
            } else {
              val ??= _parseLogic(cc, seq);
            }
          }
          entries.add(DmnContextEntry(variable: v, value: val));
        }
        return DmnContext(
          id: el.getAttribute('id') ?? seq.next('Context'),
          entries: entries,
        );
      case 'invocation':
        var calledFn = '';
        final bindings = <DmnBinding>[];
        for (final ic in el.childElements) {
          if (ic.localName == 'literalExpression') {
            calledFn = _childText(ic);
          } else if (ic.localName == 'binding') {
            final param = ic.childElements
                .where((c) => c.localName == 'parameter')
                .firstOrNull;
            final exprEl = ic.childElements
                .where((c) => c.localName != 'parameter')
                .firstOrNull;
            bindings.add(
              DmnBinding(
                parameterName: param?.getAttribute('name') ?? '',
                expression: exprEl == null ? null : _parseLogic(exprEl, seq),
              ),
            );
          }
        }
        return DmnInvocation(
          id: el.getAttribute('id') ?? seq.next('Invocation'),
          calledFunction: calledFn,
          bindings: bindings,
        );
      case 'list':
        return DmnListExpression(
          id: el.getAttribute('id') ?? seq.next('List'),
          elements: el.childElements
              .map((c) => _parseLogic(c, seq))
              .whereType<DmnDecisionLogic>()
              .toList(),
        );
      case 'functionDefinition':
      case 'encapsulatedLogic':
        final params = <DmnInformationItem>[];
        DmnDecisionLogic? body;
        for (final fc in el.childElements) {
          if (fc.localName == 'formalParameter') {
            params.add(_parseInfoItem(fc));
          } else {
            body ??= _parseLogic(fc, seq);
          }
        }
        return DmnFunctionDefinition(
          id: el.getAttribute('id') ?? seq.next('FnDef'),
          kind: el.getAttribute('kind') ?? 'FEEL',
          formalParameters: params,
          body: body,
        );
      case 'relation':
        final cols = <DmnInformationItem>[];
        final rows = <List<String>>[];
        for (final rc in el.childElements) {
          if (rc.localName == 'column') {
            cols.add(_parseInfoItem(rc));
          } else if (rc.localName == 'row') {
            rows.add(
              rc.childElements
                  .where((c) => c.localName == 'literalExpression')
                  .map(_childText)
                  .toList(),
            );
          }
        }
        return DmnRelation(
          id: el.getAttribute('id') ?? seq.next('Relation'),
          columns: cols,
          rows: rows,
        );
      default:
        return null;
    }
  }

  void _parseDmndi(
    XmlElement dmndiEl,
    DmnDefinitions defs,
    Map<String, DmnBounds> shapeBounds,
    Map<String, double> dividerYs,
    Map<String, List<DmnWaypoint>> edgeWaypoints,
  ) {
    final diag = dmndiEl.childElements
        .where((c) => c.localName == 'DMNDiagram')
        .firstOrNull;
    if (diag == null) return;
    final diagId = diag.getAttribute('id');
    if (diagId != null && diagId.isNotEmpty) defs.diagramId = diagId;

    for (final child in diag.childElements) {
      if (child.localName == 'DMNShape') {
        final ref = child.getAttribute('dmnElementRef');
        final b = child.childElements
            .where((c) => c.localName == 'Bounds')
            .firstOrNull;
        if (ref != null && b != null) {
          shapeBounds[ref] = DmnBounds(
            x: double.tryParse(b.getAttribute('x') ?? '') ?? 0,
            y: double.tryParse(b.getAttribute('y') ?? '') ?? 0,
            width: double.tryParse(b.getAttribute('width') ?? '') ?? 180,
            height: double.tryParse(b.getAttribute('height') ?? '') ?? 80,
          );
        }
        final divider = child.childElements
            .where((c) => c.localName == 'DMNDecisionServiceDividerLine')
            .firstOrNull;
        final wp = divider?.childElements
            .where((c) => c.localName == 'waypoint')
            .firstOrNull;
        if (ref != null && wp != null) {
          final y = double.tryParse(wp.getAttribute('y') ?? '');
          if (y != null) dividerYs[ref] = y;
        }
      } else if (child.localName == 'DMNEdge') {
        final ref = child.getAttribute('dmnElementRef');
        if (ref == null) continue;
        final wps = child.childElements
            .where((c) => c.localName == 'waypoint')
            .map(
              (w) => DmnWaypoint(
                double.tryParse(w.getAttribute('x') ?? '') ?? 0,
                double.tryParse(w.getAttribute('y') ?? '') ?? 0,
              ),
            )
            .toList();
        if (wps.isNotEmpty) edgeWaypoints[ref] = wps;
      }
    }
  }

  void _writeInputData(XmlBuilder b, DmnInputData input) {
    b.element(
      'inputData',
      attributes: {'id': input.id, 'name': input.name},
      nest: () {
        if (input.description != null && input.description!.isNotEmpty) {
          b.element('description', nest: input.description!);
        }
        _writeInfoItem(b, 'variable', input.variable);
      },
    );
  }

  void _writeBkm(
    XmlBuilder b,
    DmnBusinessKnowledgeModel bkm,
    List<DmnRequirement> allReqs,
  ) {
    b.element(
      'businessKnowledgeModel',
      attributes: {'id': bkm.id, 'name': bkm.name},
      nest: () {
        if (bkm.description != null && bkm.description!.isNotEmpty) {
          b.element('description', nest: bkm.description!);
        }
        _writeInfoItem(b, 'variable', bkm.variable);
        if (bkm.encapsulatedLogic != null) {
          final fn = bkm.encapsulatedLogic!;
          b.element(
            'encapsulatedLogic',
            attributes: {'id': fn.id, 'kind': fn.kind},
            nest: () {
              for (final p in fn.formalParameters) {
                _writeInfoItem(b, 'formalParameter', p);
              }
              if (fn.body != null) _writeLogic(b, fn.body!);
            },
          );
        }
        _writeElementRequirements(b, bkm.id, allReqs);
      },
    );
  }

  void _writeKnowledgeSource(
    XmlBuilder b,
    DmnKnowledgeSource ks,
    List<DmnRequirement> allReqs,
  ) {
    final attrs = <String, String>{'id': ks.id, 'name': ks.name};
    if (ks.locationUri != null) attrs['locationURI'] = ks.locationUri!;
    b.element(
      'knowledgeSource',
      attributes: attrs,
      nest: () {
        if (ks.description != null && ks.description!.isNotEmpty) {
          b.element('description', nest: ks.description!);
        }
        if (ks.type != null && ks.type!.isNotEmpty) {
          b.element('type', nest: ks.type!);
        }
        _writeElementRequirements(b, ks.id, allReqs);
      },
    );
  }

  void _writeDecision(
    XmlBuilder b,
    DmnDecision dec,
    List<DmnRequirement> allReqs,
  ) {
    b.element(
      'decision',
      attributes: {'id': dec.id, 'name': dec.name},
      nest: () {
        if (dec.description != null && dec.description!.isNotEmpty) {
          b.element('description', nest: dec.description!);
        }
        if (dec.question != null && dec.question!.isNotEmpty) {
          b.element('question', nest: dec.question!);
        }
        if (dec.allowedAnswers != null && dec.allowedAnswers!.isNotEmpty) {
          b.element('allowedAnswers', nest: dec.allowedAnswers!);
        }
        _writeInfoItem(b, 'variable', dec.variable);
        _writeElementRequirements(b, dec.id, allReqs);
        if (dec.decisionLogic != null) {
          _writeLogic(b, dec.decisionLogic!);
        }
      },
    );
  }

  void _writeDecisionService(XmlBuilder b, DmnDecisionService ds) {
    b.element(
      'decisionService',
      attributes: {'id': ds.id, 'name': ds.name},
      nest: () {
        if (ds.description != null && ds.description!.isNotEmpty) {
          b.element('description', nest: ds.description!);
        }
        for (final id in ds.outputDecisionIds) {
          b.element('outputDecision', attributes: {'href': '#$id'});
        }
        for (final id in ds.encapsulatedDecisionIds) {
          b.element('encapsulatedDecision', attributes: {'href': '#$id'});
        }
        for (final id in ds.inputDecisionIds) {
          b.element('inputDecision', attributes: {'href': '#$id'});
        }
        for (final id in ds.inputDataIds) {
          b.element('inputData', attributes: {'href': '#$id'});
        }
      },
    );
  }

  void _writeElementRequirements(
    XmlBuilder b,
    String targetId,
    List<DmnRequirement> allReqs,
  ) {
    for (final req in allReqs.where((r) => r.targetId == targetId)) {
      switch (req.kind) {
        case DmnRequirementKind.information:
          b.element(
            'informationRequirement',
            attributes: {'id': req.id},
            nest: () {
              final tag = req.sourceId.toLowerCase().contains('input')
                  ? 'requiredInput'
                  : 'requiredDecision';
              b.element(tag, attributes: {'href': '#${req.sourceId}'});
            },
          );
        case DmnRequirementKind.knowledge:
          b.element(
            'knowledgeRequirement',
            attributes: {'id': req.id},
            nest: () {
              b.element(
                'requiredKnowledge',
                attributes: {'href': '#${req.sourceId}'},
              );
            },
          );
        case DmnRequirementKind.authority:
          b.element(
            'authorityRequirement',
            attributes: {'id': req.id},
            nest: () {
              b.element(
                'requiredAuthority',
                attributes: {'href': '#${req.sourceId}'},
              );
            },
          );
        case DmnRequirementKind.association:
          break;
      }
    }
  }

  void _writeInfoItem(XmlBuilder b, String tag, DmnInformationItem item) {
    final attrs = <String, String>{};
    if (item.id != null) attrs['id'] = item.id!;
    attrs['name'] = item.name;
    if (item.typeRef != null && item.typeRef!.isNotEmpty) {
      attrs['typeRef'] = item.typeRef!;
    }
    b.element(tag, attributes: attrs);
  }

  void _writeLogic(XmlBuilder b, DmnDecisionLogic logic) {
    switch (logic) {
      case final DmnDecisionTable dt:
        final attrs = <String, String>{
          'id': dt.id,
          'hitPolicy': dt.hitPolicy.xmlValue,
        };
        if (dt.hitPolicy == DmnHitPolicy.collect &&
            dt.aggregation != DmnBuiltinAggregator.none) {
          attrs['aggregation'] = dt.aggregation.xmlValue;
        }
        b.element(
          'decisionTable',
          attributes: attrs,
          nest: () {
            for (final inp in dt.inputs) {
              b.element(
                'input',
                attributes: {'id': inp.id, 'label': inp.label},
                nest: () {
                  final eAttrs = <String, String>{
                    'id': '${inp.id}_expr',
                    'expressionLanguage': inp.expressionLanguage,
                    if (inp.typeRef != null && inp.typeRef!.isNotEmpty)
                      'typeRef': inp.typeRef!,
                  };
                  b.element(
                    'inputExpression',
                    attributes: eAttrs,
                    nest: () {
                      b.element('text', nest: inp.expression);
                    },
                  );
                  if (inp.inputValues != null && inp.inputValues!.isNotEmpty) {
                    b.element(
                      'inputValues',
                      nest: () => b.element('text', nest: inp.inputValues!),
                    );
                  }
                },
              );
            }
            for (final out in dt.outputs) {
              final oAttrs = <String, String>{
                'id': out.id,
                'label': out.label,
                'name': out.name,
                if (out.typeRef != null && out.typeRef!.isNotEmpty)
                  'typeRef': out.typeRef!,
              };
              b.element(
                'output',
                attributes: oAttrs,
                nest: () {
                  if (out.outputValues != null &&
                      out.outputValues!.isNotEmpty) {
                    b.element(
                      'outputValues',
                      nest: () => b.element('text', nest: out.outputValues!),
                    );
                  }
                  if (out.defaultOutputEntry != null &&
                      out.defaultOutputEntry!.isNotEmpty) {
                    b.element(
                      'defaultOutputEntry',
                      nest: () =>
                          b.element('text', nest: out.defaultOutputEntry!),
                    );
                  }
                },
              );
            }
            for (final ann in dt.annotations) {
              b.element('annotation', attributes: {'name': ann});
            }
            for (final rule in dt.rules) {
              b.element(
                'rule',
                attributes: {'id': rule.id},
                nest: () {
                  if (rule.description != null &&
                      rule.description!.isNotEmpty) {
                    b.element('description', nest: rule.description!);
                  }
                  for (var i = 0; i < dt.inputs.length; i++) {
                    final val = i < rule.inputEntries.length
                        ? rule.inputEntries[i]
                        : '';
                    b.element(
                      'inputEntry',
                      attributes: {'id': '${rule.id}_in_$i'},
                      nest: () => b.element('text', nest: val),
                    );
                  }
                  for (var i = 0; i < dt.outputs.length; i++) {
                    final val = i < rule.outputEntries.length
                        ? rule.outputEntries[i]
                        : '';
                    b.element(
                      'outputEntry',
                      attributes: {'id': '${rule.id}_out_$i'},
                      nest: () => b.element('text', nest: val),
                    );
                  }
                  for (final a in rule.annotationEntries) {
                    b.element(
                      'annotationEntry',
                      nest: () => b.element('text', nest: a),
                    );
                  }
                },
              );
            }
          },
        );
      case final DmnLiteralExpression le:
        final attrs = <String, String>{
          'id': le.id,
          'expressionLanguage': le.expressionLanguage,
          if (le.typeRef != null && le.typeRef!.isNotEmpty)
            'typeRef': le.typeRef!,
        };
        b.element(
          'literalExpression',
          attributes: attrs,
          nest: () => b.element('text', nest: le.text),
        );
      case final DmnContext ctx:
        b.element(
          'context',
          attributes: {'id': ctx.id},
          nest: () {
            for (final entry in ctx.entries) {
              b.element(
                'contextEntry',
                nest: () {
                  if (entry.variable != null) {
                    _writeInfoItem(b, 'variable', entry.variable!);
                  }
                  if (entry.value != null) _writeLogic(b, entry.value!);
                },
              );
            }
          },
        );
      case final DmnInvocation inv:
        b.element(
          'invocation',
          attributes: {'id': inv.id},
          nest: () {
            b.element(
              'literalExpression',
              nest: () => b.element('text', nest: inv.calledFunction),
            );
            for (final binding in inv.bindings) {
              b.element(
                'binding',
                nest: () {
                  b.element(
                    'parameter',
                    attributes: {'name': binding.parameterName},
                  );
                  if (binding.expression != null) {
                    _writeLogic(b, binding.expression!);
                  }
                },
              );
            }
          },
        );
      case final DmnListExpression list:
        b.element(
          'list',
          attributes: {'id': list.id},
          nest: () {
            for (final item in list.elements) {
              _writeLogic(b, item);
            }
          },
        );
      case final DmnFunctionDefinition fn:
        b.element(
          'functionDefinition',
          attributes: {'id': fn.id, 'kind': fn.kind},
          nest: () {
            for (final p in fn.formalParameters) {
              _writeInfoItem(b, 'formalParameter', p);
            }
            if (fn.body != null) _writeLogic(b, fn.body!);
          },
        );
      case final DmnRelation rel:
        b.element(
          'relation',
          attributes: {'id': rel.id},
          nest: () {
            for (final col in rel.columns) {
              _writeInfoItem(b, 'column', col);
            }
            for (final row in rel.rows) {
              b.element(
                'row',
                nest: () {
                  for (final cell in row) {
                    b.element(
                      'literalExpression',
                      nest: () => b.element('text', nest: cell),
                    );
                  }
                },
              );
            }
          },
        );
    }
  }

  void _writeDmndi(XmlBuilder b, DmnDefinitions defs) {
    _ensureDefaultBounds(defs);
    b.element(
      'dmndi:DMNDI',
      nest: () {
        b.element(
          'dmndi:DMNDiagram',
          attributes: {'id': defs.diagramId},
          nest: () {
            for (final ds in defs.decisionServices) {
              _writeShape(b, ds.id, ds.bounds!, dividerY: ds.dividerY);
            }
            for (final d in defs.decisions) {
              _writeShape(b, d.id, d.bounds!);
            }
            for (final i in defs.inputData) {
              _writeShape(b, i.id, i.bounds!);
            }
            for (final k in defs.businessKnowledgeModels) {
              _writeShape(b, k.id, k.bounds!);
            }
            for (final s in defs.knowledgeSources) {
              _writeShape(b, s.id, s.bounds!);
            }
            for (final a in defs.textAnnotations) {
              _writeShape(b, a.id, a.bounds!);
            }
            for (final r in defs.requirements) {
              final wps = r.waypoints.isNotEmpty
                  ? r.waypoints
                  : _defaultWaypoints(defs, r.sourceId, r.targetId);
              if (wps.isEmpty) continue;
              b.element(
                'dmndi:DMNEdge',
                attributes: {'id': '${r.id}_di', 'dmnElementRef': r.id},
                nest: () {
                  for (final wp in wps) {
                    b.element(
                      'di:waypoint',
                      attributes: {'x': '${wp.x}', 'y': '${wp.y}'},
                    );
                  }
                },
              );
            }
          },
        );
      },
    );
  }

  void _writeShape(
    XmlBuilder b,
    String refId,
    DmnBounds bounds, {
    double? dividerY,
  }) {
    b.element(
      'dmndi:DMNShape',
      attributes: {'id': '${refId}_di', 'dmnElementRef': refId},
      nest: () {
        b.element(
          'dc:Bounds',
          attributes: {
            'x': '${bounds.x}',
            'y': '${bounds.y}',
            'width': '${bounds.width}',
            'height': '${bounds.height}',
          },
        );
        if (dividerY != null) {
          b.element(
            'dmndi:DMNDecisionServiceDividerLine',
            nest: () {
              b.element(
                'di:waypoint',
                attributes: {'x': '${bounds.x}', 'y': '$dividerY'},
              );
              b.element(
                'di:waypoint',
                attributes: {
                  'x': '${bounds.x + bounds.width}',
                  'y': '$dividerY',
                },
              );
            },
          );
        }
      },
    );
  }

  void _ensureDefaultBounds(DmnDefinitions defs) {
    var col = 0;
    for (final d in defs.decisions) {
      d.bounds ??= DmnBounds(x: 160 + (col++ % 4) * 230, y: 120, width: 180, height: 80);
    }
    col = 0;
    for (final i in defs.inputData) {
      i.bounds ??= DmnBounds(x: 160 + (col++ % 4) * 200, y: 280, width: 140, height: 48);
    }
    col = 0;
    for (final k in defs.businessKnowledgeModels) {
      k.bounds ??= DmnBounds(x: 160 + (col++ % 4) * 210, y: 390, width: 150, height: 52);
    }
    col = 0;
    for (final s in defs.knowledgeSources) {
      s.bounds ??= DmnBounds(x: 430 + (col++ % 3) * 180, y: 270, width: 120, height: 68);
    }
    col = 0;
    for (final ds in defs.decisionServices) {
      ds.bounds ??= DmnBounds(x: 110 + (col++ % 2) * 420, y: 60, width: 380, height: 260);
      ds.dividerY ??= ds.bounds!.y + ds.bounds!.height * 0.5;
    }
    col = 0;
    for (final a in defs.textAnnotations) {
      a.bounds ??= DmnBounds(x: 460 + (col++ % 3) * 160, y: 120, width: 140, height: 56);
    }
  }

  List<DmnWaypoint> _defaultWaypoints(
    DmnDefinitions defs,
    String sourceId,
    String targetId,
  ) {
    final s = defs.boundsOf(sourceId);
    final t = defs.boundsOf(targetId);
    if (s == null || t == null) return const <DmnWaypoint>[];
    return <DmnWaypoint>[
      DmnWaypoint(s.x + s.width / 2, s.y + s.height / 2),
      DmnWaypoint(t.x + t.width / 2, t.y + t.height / 2),
    ];
  }

  String _childText(XmlElement el) =>
      el.childElements
          .where((c) => c.localName == 'text')
          .firstOrNull
          ?.innerText ??
      '';

  String? _hrefTarget(XmlElement parent, String childLocalName) {
    final child = parent.childElements
        .where((c) => c.localName == childLocalName)
        .firstOrNull;
    return _cleanHref(child?.getAttribute('href'));
  }

  String? _cleanHref(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return raw.startsWith('#') ? raw.substring(1) : raw;
  }
}

final class _IdSeq {
  int _n = 0;
  String next(String prefix) => '${prefix}_${++_n}';
}
