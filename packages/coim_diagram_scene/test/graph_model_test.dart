import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:test/test.dart';

void main() {
  group('Graph model & bidirectional references', () {
    test(
      'synchronizes parent/children, host/attachers, labels, and connections',
      () {
        final factory = DiagramElementFactory();
        final root = factory.createRoot(id: 'root');
        final sub = factory.createShape(
          id: 'sub',
          x: 50,
          y: 50,
          width: 300,
          height: 200,
        );
        final task = factory.createShape(
          id: 'task',
          x: 100,
          y: 100,
          width: 100,
          height: 80,
        );
        final boundary = factory.createShape(
          id: 'boundary',
          x: 180,
          y: 162,
          width: 36,
          height: 36,
        );
        final label = factory.createLabel(
          id: 'label',
          x: 160,
          y: 200,
          width: 60,
          height: 20,
        );
        final conn = factory.createConnection(
          id: 'flow',
          waypoints: const [DiagramPoint(200, 140), DiagramPoint(300, 140)],
        );

        root.children.add(sub);
        expect(sub.parent, same(root));

        task.parent = sub;
        expect(sub.children, contains(task));

        boundary.host = task;
        expect(task.attachers, contains(boundary));

        task.label = label;
        expect(label.labelTarget, same(task));
        expect(task.labels, contains(label));

        conn.source = task;
        conn.target = sub;
        expect(task.outgoing, contains(conn));
        expect(sub.incoming, contains(conn));

        // Removing from list clears inverse
        sub.children.remove(task);
        expect(task.parent, isNull);
        task.attachers.remove(boundary);
        expect(boundary.host, isNull);
        task.labels.clear();
        expect(label.labelTarget, isNull);
        conn.source = null;
        expect(task.outgoing, isEmpty);
      },
    );

    test('getClosure collects children, attachers, labels, and enclosed connections', () {
      final factory = DiagramElementFactory();
      final root = factory.createRoot(id: 'root');
      final sub = factory.createShape(
        id: 'sub',
        x: 0,
        y: 0,
        width: 300,
        height: 200,
      )..parent = root;
      final t1 = factory.createShape(
        id: 't1',
        x: 20,
        y: 20,
        width: 80,
        height: 60,
      )..parent = sub;
      final t2 = factory.createShape(
        id: 't2',
        x: 160,
        y: 20,
        width: 80,
        height: 60,
      )..parent = sub;
      final external = factory.createShape(
        id: 'ext',
        x: 400,
        y: 20,
        width: 80,
        height: 60,
      )..parent = root;
      final attacher =
          factory.createShape(id: 'att', x: 80, y: 62, width: 36, height: 36)
            ..parent = sub
            ..host = t1;
      final lbl =
          factory.createLabel(id: 'lbl', x: 70, y: 100, width: 40, height: 14)
            ..parent = sub
            ..labelTarget = attacher;
      final internalFlow = factory.createConnection(
        id: 'f1',
        source: t1,
        target: t2,
      )..parent = sub;
      final externalFlow = factory.createConnection(
        id: 'f2',
        source: t2,
        target: external,
      )..parent = root;

      final closure = getClosure([sub]);
      expect(
        closure.enclosedElements,
        containsAll([sub, t1, t2, attacher, lbl]),
      );
      expect(closure.enclosedConnections, contains(internalFlow));
      expect(closure.enclosedConnections, isNot(contains(externalFlow)));
      expect(closure.allConnections, containsAll([internalFlow, externalFlow]));

      final bfs = bfsOutgoing(t1);
      expect(bfs, [t1, t2, external]);
      final dfs = dfsOutgoing(t1);
      expect(dfs, [t1, t2, external]);
    });
  });
}
