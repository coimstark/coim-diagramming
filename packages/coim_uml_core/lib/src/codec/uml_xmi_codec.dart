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
    var idx = 0;

    for (final pe in modelEl.childElements.where((e) => e.localName == 'packagedElement')) {
      final type = pe.getAttribute('xmi:type') ?? pe.getAttribute('type') ?? 'uml:Class';
      final id = pe.getAttribute('xmi:id') ?? pe.getAttribute('id') ?? 'el_${++idx}';
      final name = pe.getAttribute('name') ?? id;
      final client = pe.getAttribute('client');
      final supplier = pe.getAttribute('supplier');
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
          ),
        );
      } else {
        final attrs = pe.childElements
            .where((c) => c.localName == 'ownedAttribute')
            .map(
              (a) => UmlAttribute(
                name: a.getAttribute('name') ?? '',
                type: a.getAttribute('type') ?? 'String',
                multiplicity: a.getAttribute('multiplicity'),
              ),
            )
            .toList();
        final ops = pe.childElements
            .where((c) => c.localName == 'ownedOperation')
            .map(
              (o) => UmlOperation(
                name: o.getAttribute('name') ?? '',
                parameters: o.getAttribute('parameters') ?? '',
                returnType: o.getAttribute('returnType') ?? 'void',
              ),
            )
            .toList();
        elements.add(
          UmlElement(
            id: id,
            name: name,
            kind: _fromXmiType(type, pe.getAttribute('isAbstract') == 'true'),
            attributes: attrs,
            operations: ops,
            stereotype: pe.getAttribute('stereotype'),
          ),
        );
        final col = (elements.length - 1) % 3;
        final row = (elements.length - 1) ~/ 3;
        nodes.add(UmlDiagramNode(elementId: id, x: 60 + col * 240, y: 60 + row * 170));
      }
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
    'uml:Generalization' => UmlRelationshipKind.generalization,
    'uml:InterfaceRealization' => UmlRelationshipKind.realization,
    'uml:Dependency' => UmlRelationshipKind.dependency,
    'uml:Include' => UmlRelationshipKind.include,
    'uml:Extend' => UmlRelationshipKind.extend,
    'uml:PackageImport' => UmlRelationshipKind.packageImport,
    'uml:PackageMerge' => UmlRelationshipKind.packageMerge,
    'uml:Deployment' => UmlRelationshipKind.deployment,
    _ => UmlRelationshipKind.association,
  };
}
