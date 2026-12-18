import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:test/test.dart';

void main() {
  test('DiagramScene initializes lightweight read-only services without command stack', () {
    final scene = DiagramScene();
    final root = scene.elementFactory.createRoot(id: 'Root_1');
    scene.canvas.addRootElement(root, activate: true);
    final a = scene.elementFactory.createShape(
      id: 'Node_A',
      type: 'custom:Node',
      x: 10,
      y: 20,
      width: 100,
      height: 60,
      metadata: <String, Object?>{'name': 'Alpha'},
    );
    scene.canvas.addShape(a, root);
    scene.selection.select(a);

    expect(scene.isInitialized, isTrue);
    expect(scene.elementRegistry.get('Node_A'), same(a));
    expect(scene.selection.isSelected(a), isTrue);
    expect(scene.search.find('Alpha').map((r) => r.element.id), <String>[
      'Node_A',
    ]);
    expect(
      scene.i18n.translate('Hello {name}', <String, Object?>{'name': 'Coim'}),
      'Hello Coim',
    );
    expect(scene.services.has<DiagramScene>(), isTrue);
    expect(scene.services.has<DiagramCanvas>(), isTrue);

    scene.dispose();
    expect(scene.isDisposed, isTrue);
    expect(scene.elementRegistry.length, 0);
  });
}
