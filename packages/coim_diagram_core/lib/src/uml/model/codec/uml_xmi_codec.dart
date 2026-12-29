import 'package:xml/xml.dart';

import '../model/uml_model.dart';
import 'uml_json_codec.dart';

/// Practical OMG XMI 2.5 / UML 2.5 interchange codec.
///
/// Maps standard classifiers, packages, actors, use cases, components, nodes,
/// stereotypes, states, activities, lifelines, attributes, operations, and
/// core relationships to `packagedElement` entries. Visual diagram layouts,
/// combined fragments, and timing intervals round-trip losslessly via an
/// `<xmi:Extension extender="coim-uml">` block (documented boundary).
final class UmlXmiCodec {
  const UmlXmiCodec();

  static const String xmiNs = 'http://www.omg.org/spec/XMI/20131001';
  static const String umlNs = 'http://www.omg.org/spec/UML/20131001';

  String encode(UmlModel model, {bool pretty = true}) {
    final b = XmlBuilder();
    b.processing('xml', 'version="1.0" encoding="UTF-8"');
    b.element(
      'xmi:XMI',
      attributes: <String, String>{
        'xmlns:xmi': xmiNs,
        'xmlns:uml': umlNs,
        'xmi:version': '2.5',
      },
      nest: () {
        b.element(
          'uml:Model',
          attributes: <String, String>{
            'xmi:id': model.id,
            'name': model.name,
          },
          nest: () {
            for (final el in model.elements) {
              b.element(
                'packagedElement',
                attributes: <String, String>{
                  'xmi:type': _xmiType(el.kind),
                  'xmi:id': el.id,
                  'name': el.name,
                  if (el.kind == UmlElementKind.abstractClass) 'isAbstract': 'true',
                  if (el.stereotype != null) 'stereotype': el.stereotype!,
                },
                nest: () {
                  for (final attr in el.attributes) {
                    b.element(
                      'ownedAttribute',
                      attributes: <String, String>{
                        'xmi:type': 'uml:Property',
                        'name': attr.name,
                        'type': attr.type,
                        'visibility': attr.visibility.name,
                        if (attr.multiplicity != null) 'multiplicity': attr.multiplicity!,
                      },
                    );
                  }
                  for (final op in el.operations) {
                    b.element(
                      'ownedOperation',
                      attributes: <String, String>{
                        'xmi:type': 'uml:Operation',
                        'name': op.name,
                        'returnType': op.returnType,
                        'visibility': op.visibility.name,
                        if (op.parameters.isNotEmpty) 'parameters': op.parameters,
                        if (op.isAbstract) 'isAbstract': 'true',
                        if (op.isStatic) 'isStatic': 'true',
                      },
                    );
                  }
                  for (final lit in el.literals) {
                    b.element(
                      'ownedLiteral',
                      attributes: <String, String>{
                        'xmi:type': 'uml:EnumerationLiteral',
                        'name': lit,
                      },
                    );
                  }
                },
              );
            }
            for (final rel in model.relationships) {
              b.element(
                'packagedElement',
                attributes: <String, String>{
                  'xmi:type': _relXmiType(rel.kind),
                  'xmi:id': rel.id,
                  'client': rel.sourceId,
                  'supplier': rel.targetId,
                  if (rel.label.isNotEmpty) 'name': rel.label,
                  if (rel.sourceMultiplicity != null)
                    'sourceMultiplicity': rel.sourceMultiplicity!,
                  if (rel.targetMultiplicity != null)
                    'targetMultiplicity': rel.targetMultiplicity!,
                  if (rel.sourceRole != null) 'sourceRole': rel.sourceRole!,
                  if (rel.targetRole != null) 'targetRole': rel.targetRole!,
                },
              );
            }
          },
        );
        // Preserve full diagram layouts, fragments, timing, and custom metadata.
        b.element(
          'xmi:Extension',
          attributes: const <String, String>{'extender': 'coim-uml'},
          nest: () => b.cdata(const UmlJsonCodec().encode(model, pretty: false)),
        );
      },
    );
    return b.buildDocument().toXmlString(pretty: pretty);
  }

  UmlModel decode(String xmiString) {
    final doc = XmlDocument.parse(xmiString);
    final root = doc.rootElement;
    // If Coim extension payload exists, decode exact layout & all 14 diagrams.
    final ext = root.childElements
        .where((e) => e.localName == 'Extension' && e.getAttribute('extender') == 'coim-uml')
        .firstOrNull;
    if (ext != null && ext.innerText.trim().isNotEmpty) {
      return const UmlJsonCodec().decode(ext.innerText.trim());
    }

    // Otherwise import foreign OMG XMI 2.5 packages/classifiers/relationships.
    final modelEl = root.localName == 'Model'
        ? root
        : root.childElements.where((e) => e.localName == 'Model').firstOrNull;
    if (modelEl == null) {
      throw const FormatException('No <uml:Model> found in XMI document.');
    }
    final elements = <UmlElement>[];
    final relationships = <UmlRelationship>[];
    final nodes = <UmlDiagramNode>[];
    final endById = <String, _XmiEnd>{};
    final pendingAssociations = <({XmlElement el, String id, String name, String type})>[];
    var idx = 0;

    void parseContainer(XmlElement container, String? packageId) {
      for (final pe in container.childElements.where((e) => e.localName == 'packagedElement')) {
        final type = pe.getAttribute('xmi:type') ?? pe.getAttribute('type') ?? 'uml:Class';
        final id = pe.getAttribute('xmi:id') ?? pe.getAttribute('id') ?? 'el_${++idx}';
        final name = pe.getAttribute('name') ?? id;
        final client = pe.getAttribute('client');
        final supplier = pe.getAttribute('supplier');
        final ownedEnds = pe.childElements.where((c) => c.localName == 'ownedEnd').toList();
        final memberEndAttr = pe.getAttribute('memberEnd');

        if (client != null && supplier != null) {
          relationships.add(
            UmlRelationship(
              id: id,
              kind: _fromRelXmiType(type),
              sourceId: client,
              targetId: supplier,
              label: pe.getAttribute('name') ?? '',
              sourceMultiplicity: pe.getAttribute('sourceMultiplicity'),
              targetMultiplicity: pe.getAttribute('targetMultiplicity'),
              sourceRole: pe.getAttribute('sourceRole'),
              targetRole: pe.getAttribute('targetRole'),
              stereotype: pe.getAttribute('stereotype'),
            ),
          );
          continue;
        }

        if (type == 'uml:Association' ||
            type == 'uml:Aggregation' ||
            type == 'uml:Composition' ||
            ownedEnds.isNotEmpty ||
            memberEndAttr != null) {
          for (final oe in ownedEnds) {
            final oeId = oe.getAttribute('xmi:id') ?? oe.getAttribute('id');
            final parsed = _parseEnd(oe, ownerElementId: null);
            if (oeId != null && oeId.isNotEmpty) {
              endById[oeId] = parsed;
            }
          }
          pendingAssociations.add((el: pe, id: id, name: pe.getAttribute('name') ?? '', type: type));
          continue;
        }

        final attrs = <UmlAttribute>[];
        for (final a in pe.childElements.where((c) => c.localName == 'ownedAttribute')) {
          final aId = a.getAttribute('xmi:id') ?? a.getAttribute('id');
          if (aId != null && aId.isNotEmpty) {
            endById[aId] = _parseEnd(a, ownerElementId: id);
          }
          attrs.add(
            UmlAttribute(
              name: a.getAttribute('name') ?? '',
              type: a.getAttribute('type') ?? _extractTypeName(a) ?? 'String',
              visibility: _parseVisibility(
                a.getAttribute('visibility'),
                fallback: UmlVisibility.private,
              ),
              multiplicity: a.getAttribute('multiplicity') ?? _parseChildMultiplicity(a),
              defaultValue: a.getAttribute('defaultValue'),
              isStatic: a.getAttribute('isStatic') == 'true',
            ),
          );
        }

        final ops = <UmlOperation>[];
        for (final o in pe.childElements.where((c) => c.localName == 'ownedOperation')) {
          var params = o.getAttribute('parameters') ?? '';
          var returnType = o.getAttribute('returnType');
          final ownedParams = o.childElements.where((c) => c.localName == 'ownedParameter');
          if (params.isEmpty || returnType == null) {
            final inParams = <String>[];
            for (final opParam in ownedParams) {
              final dir = opParam.getAttribute('direction') ?? 'in';
              final pType = opParam.getAttribute('type') ?? _extractTypeName(opParam) ?? 'Object';
              final pName = opParam.getAttribute('name') ?? '';
              if (dir == 'return') {
                returnType ??= pType;
              } else {
                inParams.add(pName.isEmpty ? pType : '$pName: $pType');
              }
            }
            if (params.isEmpty && inParams.isNotEmpty) {
              params = inParams.join(', ');
            }
          }
          ops.add(
            UmlOperation(
              name: o.getAttribute('name') ?? '',
              parameters: params,
              returnType: returnType ?? 'void',
              visibility: _parseVisibility(
                o.getAttribute('visibility'),
                fallback: UmlVisibility.public,
              ),
              isAbstract: o.getAttribute('isAbstract') == 'true',
              isStatic: o.getAttribute('isStatic') == 'true',
            ),
          );
        }

        final literals = <String>[];
        for (final l in pe.childElements.where((c) => c.localName == 'ownedLiteral')) {
          final lit = l.getAttribute('name') ?? l.getAttribute('value') ?? '';
          if (lit.isNotEmpty) literals.add(lit);
        }

        elements.add(
          UmlElement(
            id: id,
            name: name,
            kind: _fromXmiType(type, pe.getAttribute('isAbstract') == 'true'),
            packageId: packageId,
            attributes: attrs,
            operations: ops,
            literals: literals,
            stereotype: pe.getAttribute('stereotype'),
          ),
        );
        final col = (elements.length - 1) % 3;
        final row = (elements.length - 1) ~/ 3;
        nodes.add(
          UmlDiagramNode(
            elementId: id,
            x: 60 + col * 240,
            y: 60 + row * 170,
            parentElementId: packageId,
          ),
        );

        for (final g in pe.childElements.where((c) => c.localName == 'generalization')) {
          final general = g.getAttribute('general');
          if (general != null && general.isNotEmpty) {
            relationships.add(
              UmlRelationship(
                id: g.getAttribute('xmi:id') ?? g.getAttribute('id') ?? 'gen_${++idx}',
                kind: UmlRelationshipKind.generalization,
                sourceId: id,
                targetId: general,
              ),
            );
          }
        }

        for (final ir in pe.childElements.where((c) => c.localName == 'interfaceRealization')) {
          final sup = ir.getAttribute('supplier') ?? ir.getAttribute('contract');
          final cli = ir.getAttribute('client') ?? id;
          if (sup != null && sup.isNotEmpty) {
            relationships.add(
              UmlRelationship(
                id: ir.getAttribute('xmi:id') ?? ir.getAttribute('id') ?? 'real_${++idx}',
                kind: UmlRelationshipKind.realization,
                sourceId: cli,
                targetId: sup,
              ),
            );
          }
        }

        if (pe.childElements.any((c) => c.localName == 'packagedElement')) {
          parseContainer(pe, id);
        }
      }
    }

    parseContainer(modelEl, null);

    // Second pass: resolve standard UML <ownedEnd> / <memberEnd> associations.
    for (final assoc in pendingAssociations) {
      final pe = assoc.el;
      final ends = <_XmiEnd>[];
      final memberEndAttr = pe.getAttribute('memberEnd');
      if (memberEndAttr != null && memberEndAttr.trim().isNotEmpty) {
        for (final ref in memberEndAttr.trim().split(RegExp(r'\s+'))) {
          final found = endById[ref];
          if (found != null) ends.add(found);
        }
      }
      if (ends.length < 2) {
        final ownedEnds = pe.childElements.where((c) => c.localName == 'ownedEnd').toList();
        for (final oe in ownedEnds) {
          final parsed = _parseEnd(oe, ownerElementId: null);
          if (!ends.contains(parsed)) ends.add(parsed);
        }
      }
      if (ends.length < 2) continue;

      final first = ends[0];
      final second = ends[1];
      final srcId = first.type ?? second.ownerElementId;
      final tgtId = second.type ?? first.ownerElementId;
      if (srcId == null || tgtId == null || srcId.isEmpty || tgtId.isEmpty) continue;

      var relKind = _fromRelXmiType(assoc.type);
      if (first.aggregation == 'composite' || second.aggregation == 'composite') {
        relKind = UmlRelationshipKind.composition;
      } else if (first.aggregation == 'shared' || second.aggregation == 'shared') {
        relKind = UmlRelationshipKind.aggregation;
      }

      relationships.add(
        UmlRelationship(
          id: assoc.id,
          kind: relKind,
          sourceId: srcId,
          targetId: tgtId,
          label: assoc.name,
          sourceMultiplicity: pe.getAttribute('sourceMultiplicity') ?? first.multiplicity,
          targetMultiplicity: pe.getAttribute('targetMultiplicity') ?? second.multiplicity,
          sourceRole: pe.getAttribute('sourceRole') ?? (first.name.isEmpty ? null : first.name),
          targetRole: pe.getAttribute('targetRole') ?? (second.name.isEmpty ? null : second.name),
          stereotype: pe.getAttribute('stereotype'),
        ),
      );
    }

    return UmlModel(
      id: modelEl.getAttribute('xmi:id') ?? 'Model_1',
      name: modelEl.getAttribute('name') ?? 'Imported UML',
      elements: elements,
      relationships: relationships,
      diagrams: <UmlDiagram>[
        UmlDiagram(
          id: 'diag_imported',
          name: 'Imported Class Diagram',
          kind: UmlDiagramKind.classDiagram,
          nodes: nodes,
          edges: relationships.map((r) => UmlDiagramEdge(relationshipId: r.id)).toList(),
        ),
      ],
    );
  }

  _XmiEnd _parseEnd(XmlElement el, {required String? ownerElementId}) => _XmiEnd(
    id: el.getAttribute('xmi:id') ?? el.getAttribute('id'),
    name: el.getAttribute('name') ?? '',
    type: el.getAttribute('type') ?? _extractTypeName(el),
    ownerElementId: ownerElementId,
    aggregation: el.getAttribute('aggregation'),
    multiplicity: el.getAttribute('multiplicity') ?? _parseChildMultiplicity(el),
  );

  String? _parseChildMultiplicity(XmlElement el) {
    final lower = el.childElements
        .where((c) => c.localName == 'lowerValue')
        .firstOrNull
        ?.getAttribute('value');
    final upper = el.childElements
        .where((c) => c.localName == 'upperValue')
        .firstOrNull
        ?.getAttribute('value');
    if (lower == null && upper == null) return null;
    if (lower == upper) return lower;
    if (lower == null) return upper;
    if (upper == null) return lower;
    return '$lower..$upper';
  }

  String? _extractTypeName(XmlElement el) {
    final typeEl = el.childElements.where((c) => c.localName == 'type').firstOrNull;
    return typeEl?.getAttribute('href') ?? typeEl?.getAttribute('xmi:idref');
  }

  UmlVisibility _parseVisibility(String? raw, {required UmlVisibility fallback}) => switch (raw) {
    'public' || '+' => UmlVisibility.public,
    'private' || '-' => UmlVisibility.private,
    'protected' || '#' => UmlVisibility.protected,
    'package' || '~' => UmlVisibility.package,
    _ => fallback,
  };

  String _xmiType(UmlElementKind k) => switch (k) {
    UmlElementKind.umlPackage => 'uml:Package',
    UmlElementKind.umlInterface => 'uml:Interface',
    UmlElementKind.enumeration => 'uml:Enumeration',
    UmlElementKind.dataType => 'uml:DataType',
    UmlElementKind.objectInstance => 'uml:InstanceSpecification',
    UmlElementKind.component => 'uml:Component',
    UmlElementKind.artifact => 'uml:Artifact',
    UmlElementKind.node || UmlElementKind.device || UmlElementKind.executionEnvironment => 'uml:Node',
    UmlElementKind.profile => 'uml:Profile',
    UmlElementKind.stereotype => 'uml:Stereotype',
    UmlElementKind.actor => 'uml:Actor',
    UmlElementKind.useCase => 'uml:UseCase',
    UmlElementKind.state || UmlElementKind.compositeState => 'uml:State',
    UmlElementKind.action => 'uml:OpaqueAction',
    UmlElementKind.lifeline => 'uml:Lifeline',
    _ => 'uml:Class',
  };

  UmlElementKind _fromXmiType(String t, bool isAbstract) => switch (t) {
    'uml:Package' => UmlElementKind.umlPackage,
    'uml:Interface' => UmlElementKind.umlInterface,
    'uml:Enumeration' => UmlElementKind.enumeration,
    'uml:DataType' => UmlElementKind.dataType,
    'uml:InstanceSpecification' => UmlElementKind.objectInstance,
    'uml:Component' => UmlElementKind.component,
    'uml:Artifact' => UmlElementKind.artifact,
    'uml:Node' => UmlElementKind.node,
    'uml:Profile' => UmlElementKind.profile,
    'uml:Stereotype' => UmlElementKind.stereotype,
    'uml:Actor' => UmlElementKind.actor,
    'uml:UseCase' => UmlElementKind.useCase,
    'uml:State' => UmlElementKind.state,
    'uml:OpaqueAction' => UmlElementKind.action,
    'uml:Lifeline' => UmlElementKind.lifeline,
    _ => isAbstract ? UmlElementKind.abstractClass : UmlElementKind.umlClass,
  };

  String _relXmiType(UmlRelationshipKind k) => switch (k) {
    UmlRelationshipKind.aggregation => 'uml:Aggregation',
    UmlRelationshipKind.composition => 'uml:Composition',
    UmlRelationshipKind.generalization => 'uml:Generalization',
    UmlRelationshipKind.realization => 'uml:InterfaceRealization',
    UmlRelationshipKind.dependency => 'uml:Dependency',
    UmlRelationshipKind.include => 'uml:Include',
    UmlRelationshipKind.extend => 'uml:Extend',
    UmlRelationshipKind.packageImport => 'uml:PackageImport',
    UmlRelationshipKind.packageMerge => 'uml:PackageMerge',
    UmlRelationshipKind.deployment => 'uml:Deployment',
    _ => 'uml:Association',
  };

  UmlRelationshipKind _fromRelXmiType(String t) => switch (t) {
    'uml:Aggregation' => UmlRelationshipKind.aggregation,
    'uml:Composition' => UmlRelationshipKind.composition,
    'uml:Generalization' => UmlRelationshipKind.generalization,
    'uml:InterfaceRealization' || 'uml:Realization' => UmlRelationshipKind.realization,
    'uml:Dependency' || 'uml:Usage' => UmlRelationshipKind.dependency,
    'uml:Include' => UmlRelationshipKind.include,
    'uml:Extend' => UmlRelationshipKind.extend,
    'uml:PackageImport' => UmlRelationshipKind.packageImport,
    'uml:PackageMerge' => UmlRelationshipKind.packageMerge,
    'uml:Deployment' => UmlRelationshipKind.deployment,
    _ => UmlRelationshipKind.association,
  };
}

final class _XmiEnd {
  const _XmiEnd({
    required this.id,
    required this.name,
    required this.type,
    required this.ownerElementId,
    required this.aggregation,
    required this.multiplicity,
  });

  final String? id;
  final String name;
  final String? type;
  final String? ownerElementId;
  final String? aggregation;
  final String? multiplicity;
}
