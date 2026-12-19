import 'package:coim_uml_modeler/coim_uml_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('UmlModeling enforces per-diagram rules across all 14 kinds and propagates shared renames', () {
    final m = HeadlessUmlModeler()..createBlankModel(name: 'Platform');
    for (final k in UmlDiagramKind.values) {
      expect(m.umlRules.allowedElementKinds(k), isNotEmpty);
      expect(m.umlRules.allowedRelationshipKinds(k), isNotEmpty);
    }

    final cls = m.umlModeling.createElement(name: 'Account', kind: UmlElementKind.umlClass);
    final iface = m.umlModeling.createElement(name: 'Auditable', kind: UmlElementKind.umlInterface);
    expect(
      m.umlModeling.connect(kind: UmlRelationshipKind.generalization, sourceId: cls.id, targetId: cls.id),
      isNull,
    );
    expect(
      m.umlModeling.connect(kind: UmlRelationshipKind.realization, sourceId: cls.id, targetId: iface.id),
      isNotNull,
    );

    final compDiag = m.umlModeling.createDiagram(name: 'Components', kind: UmlDiagramKind.componentDiagram);
    m.umlModeling.placeExistingElement(cls.id, compDiag.id);
    m.umlModeling.renameElement(cls.id, 'BankAccount');

    expect(m.model!.diagramsUsing(cls.id).length, 2);
    expect(m.elementRegistry.get(cls.id)!.metadata['name'], 'BankAccount');

    m.undo();
    expect(m.model!.elementById(cls.id)!.name, 'Account');
    m.redo();
    expect(m.model!.elementById(cls.id)!.name, 'BankAccount');
    m.dispose();
  });
}
