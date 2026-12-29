import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

class _AllowAutoResizeRules extends RuleProvider {
  _AllowAutoResizeRules(super.eventBus);

  @override
  void init() {
    addRule('element.autoResize', (_) => true);
  }
}

class _CustomBannerModule implements DiagramModule {
  @override
  void register(DiagramServices services) {
    services.registerNamed('custom.flag', 'enabled');
  }

  @override
  void initialize(DiagramServices services) {}
}

void main() {
  group('Modeling commands, pure-Dart features & Diagram lifecycle', () {
    test(
      'supports full shape/connection modeling lifecycle with undo/redo',
      () {
        final diagram = Diagram(modules: [_CustomBannerModule()]);
        expect(diagram.services.tryGetByName<String>('custom.flag'), 'enabled');

        final root = diagram.elementFactory.createRoot(id: 'root_1');
        diagram.canvas.addRootElement(root, activate: true);

        final s1 = diagram.elementFactory.createShape(
          id: 's1',
          type: 'task',
          width: 100,
          height: 80,
          metadata: {'name': 'Review'},
        );
        diagram.modeling.createShape(s1, const DiagramPoint(150, 140), root);
        expect(s1.x, 100);
        expect(s1.y, 100);
        expect(diagram.elementRegistry.get('s1'), same(s1));

        final s2 = diagram.elementFactory.createShape(
          id: 's2',
          type: 'task',
          width: 100,
          height: 80,
        );
        final appended = diagram.autoPlace.append(s1, s2);
        expect(appended.x, greaterThanOrEqualTo(250));
        expect(s1.outgoing, hasLength(1));

        final conn = s1.outgoing.single;
        diagram.modeling.moveElements([s2], const DiagramPoint(0, 80));
        expect(s2.y, greaterThan(100));

        diagram.modeling.resizeShape(s1, const DiagramRect(100, 100, 140, 100));
        expect(s1.width, 140);

        // Search
        final hits = diagram.search.find('rev');
        expect(hits.single.element, same(s1));

        // Align & distribute
        final s3 = diagram.elementFactory.createShape(
          id: 's3',
          width: 100,
          height: 80,
        );
        diagram.modeling.createShape(s3, const DiagramPoint(500, 300), root);
        diagram.modeling.alignElements([s1, s2, s3], AlignDirection.top);
        expect(s2.y, s1.y);
        expect(s3.y, s1.y);

        final groups = createDistributeGroups([
          s1,
          s2,
          s3,
        ], DistributeAxis.horizontal);
        diagram.modeling.distributeElements(groups, DistributeAxis.horizontal);
        final gap1 = s2.x - s1.bounds.right;
        final gap2 = s3.x - s2.bounds.right;
        expect((gap1 - gap2).abs(), lessThanOrEqualTo(2));

        // Space tool
        diagram.modeling.createSpace(
          [s3],
          const [],
          const DiagramPoint(60, 0),
          SpaceDirection.east,
          s2.bounds.right,
        );

        // Replace shape
        final replacement = diagram.elementFactory.createShape(
          id: 's2_rep',
          width: 100,
          height: 80,
        );
        diagram.modeling.replaceShape(s2, replacement);
        expect(diagram.elementRegistry.get('s2'), isNull);
        expect(conn.target, same(replacement));

        // Copy & paste
        final copied = diagram.copyPaste.copy([s1, replacement]);
        expect(copied, isNotEmpty);
        final pasted = diagram.copyPaste.paste(
          parent: root,
          position: const DiagramPoint(400, 500),
        );
        expect(pasted.whereType<DiagramShape>(), hasLength(2));
        expect(pasted.whereType<DiagramConnection>(), hasLength(1));

        // Undo everything cleanly back to empty root
        while (diagram.commandStack.canUndo) {
          diagram.commandStack.undo();
        }
        expect(root.children, isEmpty);

        // Redo everything back
        while (diagram.commandStack.canRedo) {
          diagram.commandStack.redo();
        }
        expect(root.children, isNotEmpty);

        diagram.dispose();
        expect(diagram.isDisposed, isTrue);
      },
    );

    test(
      'AutoResize expands container and Snapping emits alignment guides',
      () {
        final diagram = Diagram();
        _AllowAutoResizeRules(diagram.eventBus);
        final root = diagram.elementFactory.createRoot(id: 'root');
        diagram.canvas.addRootElement(root, activate: true);

        final container = diagram.elementFactory.createShape(
          id: 'sub',
          x: 50,
          y: 50,
          width: 200,
          height: 150,
        );
        diagram.modeling.createShape(
          container,
          const DiagramPoint(150, 125),
          root,
        );

        final child = diagram.elementFactory.createShape(
          id: 'c1',
          width: 80,
          height: 60,
        );
        diagram.modeling.createShape(
          child,
          const DiagramPoint(260, 125),
          container,
        );

        // AutoResize should expand container to enclose child + padding
        expect(
          container.bounds.right,
          greaterThanOrEqualTo(child.bounds.right),
        );

        final snap = diagram.snapping.snapShapeOrigin(
          const DiagramPoint(53, 250),
          const DiagramPoint(80, 60),
          [container],
        );
        expect(snap.point.x, 50);
        expect(snap.guides, isNotEmpty);
        diagram.dispose();
      },
    );
  });
}
