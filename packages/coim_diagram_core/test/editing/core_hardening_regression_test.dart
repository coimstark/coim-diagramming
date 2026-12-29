import 'dart:async';

import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

final class _ThrowingPostHandler extends CommandHandler {
  @override
  void preExecute(CommandContext context) {
    final modeling = context['modeling'] as Modeling;
    final root = context['root'] as DiagramRoot;
    final temp = context['tempShape'] as DiagramShape;
    modeling.createShape(temp, const DiagramPoint(100, 100), root);
  }

  @override
  List<DiagramElement> execute(CommandContext context) => const [];

  @override
  void postExecute(CommandContext context) {
    throw StateError('Simulated postExecute failure');
  }
}

final class _TestAutoResizeProvider extends AutoResizeProvider {
  @override
  bool canResize(List<DiagramElement> elements, DiagramShape target) => true;
}

final class _DenyShapeResizeRules extends RuleProvider {
  _DenyShapeResizeRules(super.eventBus, this.resizableIds);

  final Set<String> resizableIds;

  @override
  void init() {
    addRule('shape.resize', (ctx) {
      final shape = ctx['shape'] as DiagramShape?;
      if (shape == null) return false;
      return resizableIds.contains(shape.id);
    });
  }
}

void main() {
  group('Phase B: CommandStack, EventBus & Rules hardening', () {
    test('failed composite execute reverts sub-commands, preserves redo tail, and keeps events firing', () {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);

      final s1 = diagram.elementFactory.createShape(
        id: 's1',
        width: 100,
        height: 80,
      );
      diagram.modeling.createShape(s1, const DiagramPoint(100, 100), root);
      diagram.modeling.moveShape(s1, const DiagramPoint(40, 0));
      diagram.commandStack.undo(); // Create a redo entry
      expect(diagram.commandStack.canRedo, isTrue);

      diagram.commandStack.register('test.throwPost', _ThrowingPostHandler());

      var changedNotifications = 0;
      diagram.eventBus.on('elements.changed', (_) {
        changedNotifications++;
        return null;
      });

      final temp = diagram.elementFactory.createShape(
        id: 'temp',
        width: 60,
        height: 60,
      );
      expect(
        () => diagram.commandStack.execute('test.throwPost', <String, Object?>{
          'modeling': diagram.modeling,
          'root': root,
          'tempShape': temp,
        }),
        throwsStateError,
      );

      // Failed composite sub-command was rolled back and redo tail survived
      expect(diagram.elementRegistry.get('temp'), isNull);
      expect(diagram.commandStack.canRedo, isTrue);

      // Stack must NOT be bricked: subsequent edits fire elements.changed normally
      final before = changedNotifications;
      diagram.modeling.moveShape(s1, const DiagramPoint(10, 10));
      expect(changedNotifications, greaterThan(before));
    });

    test('runTransaction rollback survives maxHistoryLength overflow', () {
      final diagram = Diagram(maxHistoryLength: 2);
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);

      final a = diagram.elementFactory.createShape(
        id: 'a',
        width: 80,
        height: 60,
      );
      final b = diagram.elementFactory.createShape(
        id: 'b',
        width: 80,
        height: 60,
      );
      diagram.modeling.createShape(a, const DiagramPoint(100, 100), root);
      diagram.modeling.createShape(b, const DiagramPoint(300, 100), root);
      final beforeCount = root.children.length;

      expect(
        () => diagram.commandStack.runTransaction(() {
          for (var i = 0; i < 5; i++) {
            final extra = diagram.elementFactory.createShape(
              id: 'tx_$i',
              width: 50,
              height: 50,
            );
            diagram.modeling.createShape(
              extra,
              DiagramPoint(100.0 + i * 20, 250),
              root,
            );
          }
          throw StateError('Abort transaction');
        }),
        throwsStateError,
      );

      expect(root.children.length, beforeCount);
      for (var i = 0; i < 5; i++) {
        expect(diagram.elementRegistry.get('tx_$i'), isNull);
      }
      expect(diagram.commandStack.stackLength, 2);
    });

    test('maxHistoryLength counts distinct user undo groups rather than raw sub-commands', () {
      final diagram = Diagram(maxHistoryLength: 2);
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);

      final s1 = diagram.elementFactory.createShape(
        id: 's1',
        width: 80,
        height: 60,
      );
      final s2 = diagram.elementFactory.createShape(
        id: 's2',
        width: 80,
        height: 60,
      );
      diagram.modeling.createShape(s1, const DiagramPoint(100, 100), root);
      diagram.modeling.createShape(s2, const DiagramPoint(300, 100), root);

      // Composite bulk move creates > 2 atomic commands inside 1 undo group
      diagram.commandStack.runTransaction(() {
        diagram.modeling.moveShape(s1, const DiagramPoint(10, 0));
        diagram.modeling.moveShape(s2, const DiagramPoint(10, 0));
        diagram.modeling.moveShape(s1, const DiagramPoint(10, 0));
      });
      // Group count is 3 -> evicts only the oldest group (s1 create) or retains 2 groups;
      // the entire bulk transaction remains intact as one undoable step.
      expect(diagram.commandStack.canUndo, isTrue);
      diagram.commandStack.undo();
      expect(s1.x, 60); // 100 - 80/2 = 60
      expect(s2.x, 260);
      expect(
        diagram.commandStack.canUndo,
        isTrue,
      ); // s2 create still in history!
    });

    test('preventDefault across specific & generic CommandStack phases, EventBus off tombstone, and Rules.evaluate', () {
      final bus = EventBus();
      final cs = CommandStack(bus);
      final rules = Rules(cs);
      cs.register('custom.op', _ThrowingPostHandler());

      bus.on('commandStack.custom.op.canExecute', (event) {
        event.preventDefault();
        return null;
      }, priority: 2000);
      bus.on('commandStack.canExecute', (_) => true, priority: 100);
      expect(cs.canExecute('custom.op'), isFalse);

      // Tombstone unsubscribe during dispatch
      var lowRan = false;
      late void Function() lowOff;
      bus.on('ping', (_) {
        lowOff();
        return null;
      }, priority: 2000);
      lowOff = bus.on('ping', (_) {
        lowRan = true;
        return null;
      }, priority: 500);
      bus.fire('ping');
      expect(lowRan, isFalse);

      // EventBus.handleError
      Object? caught;
      bus.on('error', (event) {
        caught = event['error'];
        return false;
      });
      expect(bus.handleError(ArgumentError('boom')), isTrue);
      expect(caught, isA<ArgumentError>());

      // Rules.evaluate structured values
      bus.on('commandStack.shape.connectHint.canExecute', (_) {
        return <String, String>{'type': 'custom:Flow'};
      });
      expect(rules.evaluate('shape.connectHint'), <String, String>{
        'type': 'custom:Flow',
      });
    });
  });

  group('Phase B: Graph integrity & command handlers', () {
    test('DeleteShapeHandler self-loop and container-with-connections undo cleanly without StateError', () {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);

      final container = diagram.elementFactory.createShape(
        id: 'sub',
        width: 320,
        height: 180,
      );
      diagram.modeling.createShape(
        container,
        const DiagramPoint(260, 190),
        root,
      );

      final a = diagram.elementFactory.createShape(
        id: 'a',
        width: 80,
        height: 60,
      );
      final b = diagram.elementFactory.createShape(
        id: 'b',
        width: 80,
        height: 60,
      );
      diagram.modeling.createShape(a, const DiagramPoint(160, 190), container);
      diagram.modeling.createShape(b, const DiagramPoint(340, 190), container);
      final childConn = diagram.modeling.connect(a, b);
      final selfLoop = diagram.modeling.connect(a, a);

      expect(selfLoop.waypoints.length, greaterThanOrEqualTo(4));

      // Delete container holding both shapes and both connections
      diagram.modeling.removeShape(container);
      expect(diagram.elementRegistry.get(childConn.id), isNull);
      expect(diagram.elementRegistry.get(selfLoop.id), isNull);

      // Undo must restore container, children, child connection, and self-loop without StateError
      diagram.commandStack.undo();
      expect(diagram.elementRegistry.get('sub'), same(container));
      expect(diagram.elementRegistry.get('a'), same(a));
      expect(diagram.elementRegistry.get('b'), same(b));
      expect(diagram.elementRegistry.get(childConn.id), same(childConn));
      expect(diagram.elementRegistry.get(selfLoop.id), same(selfLoop));
      expect(selfLoop.source, same(a));
      expect(selfLoop.target, same(a));
      expect(childConn.source, same(a));
      expect(childConn.target, same(b));
    });

    test('MoveShapeHandler & MoveElementsHandler update connections without stale anchors or double shift', () {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);

      final a = diagram.elementFactory.createShape(
        id: 'a',
        width: 100,
        height: 80,
      );
      final b = diagram.elementFactory.createShape(
        id: 'b',
        width: 100,
        height: 80,
      );
      final c = diagram.elementFactory.createShape(
        id: 'c',
        width: 100,
        height: 80,
      );
      diagram.modeling.createShape(a, const DiagramPoint(150, 140), root);
      diagram.modeling.createShape(b, const DiagramPoint(350, 140), root);
      diagram.modeling.createShape(c, const DiagramPoint(550, 140), root);

      final ab = diagram.modeling.connect(a, b);
      final abLabel = diagram.elementFactory.createLabel(
        id: 'ab_lbl',
        width: 40,
        height: 20,
        metadata: const {'text': 'next'},
      );
      diagram.modeling.createLabel(ab, const DiagramPoint(250, 120), abLabel);
      final bc = diagram.modeling.connect(b, c);

      // Single moveShape updates bc's start endpoint onto moved b.bounds
      diagram.modeling.moveShape(b, const DiagramPoint(0, 100));
      expect(pointInRect(bc.waypoints.first, b.bounds, 2), isTrue);

      // Moving [a, b] together must shift ab and abLabel once, NOT double-shift
      final prevAbFirst = ab.waypoints.first;
      final prevLabelPos = abLabel.bounds.topLeft;
      diagram.modeling.moveElements(<DiagramElement>[
        a,
        b,
      ], const DiagramPoint(80, 40));
      expect(ab.waypoints.first, prevAbFirst.translate(80, 40));
      expect(abLabel.bounds.topLeft, prevLabelPos.translate(80, 40));
      // External connection bc re-layouts cleanly onto moved b
      expect(pointInRect(bc.waypoints.first, b.bounds, 2), isTrue);
    });

    test(
      'ResizeShapeHandler repositions attachers and re-layouts connections',
      () {
        final diagram = Diagram();
        final root = diagram.elementFactory.createRoot(id: 'root_1');
        diagram.canvas.addRootElement(root, activate: true);

        final host = diagram.elementFactory.createShape(
          id: 'h',
          width: 100,
          height: 80,
        );
        final peer = diagram.elementFactory.createShape(
          id: 'p',
          width: 100,
          height: 80,
        );
        diagram.modeling.createShape(
          host,
          const DiagramPoint(150, 140),
          root,
        ); // (100, 100, 100, 80)
        diagram.modeling.createShape(peer, const DiagramPoint(400, 140), root);

        final attacher = diagram.elementFactory.createShape(
          id: 'att',
          width: 36,
          height: 36,
        );
        diagram.modeling.createShape(
          attacher,
          DiagramPoint(host.bounds.right, host.mid.y),
          root,
          host: host,
        );
        final conn = diagram.modeling.connect(host, peer);

        diagram.modeling.resizeShape(
          host,
          const DiagramRect(100, 100, 160, 80),
        );
        // Attacher must track resized right edge (x = 260 -> center 260)
        expect(attacher.mid.x, closeTo(260, 1));
        // Connection start must dock on new right edge (260), not stale 200
        expect(conn.waypoints.first.x, closeTo(260, 2));
      },
    );

    test('ReplaceShapeHandler preserves parentIndex, children connections, self-loops & labels; ToggleCollapse respects inner collapsed child', () {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);

      final sub = diagram.elementFactory.createShape(
        id: 'sub',
        width: 300,
        height: 200,
      );
      final outer = diagram.elementFactory.createShape(
        id: 'outer',
        width: 420,
        height: 260,
      );
      diagram.modeling.createShape(outer, const DiagramPoint(300, 200), root);
      diagram.modeling.createShape(sub, const DiagramPoint(300, 200), outer);

      final c1 = diagram.elementFactory.createShape(
        id: 'c1',
        width: 80,
        height: 60,
      );
      final c2 = diagram.elementFactory.createShape(
        id: 'c2',
        width: 80,
        height: 60,
      );
      diagram.modeling.createShape(c1, const DiagramPoint(220, 200), sub);
      diagram.modeling.createShape(c2, const DiagramPoint(380, 200), sub);
      final innerConn = diagram.modeling.connect(c1, c2);

      // Collapse inner `sub`, then collapse & expand `outer`
      diagram.modeling.toggleCollapse(sub);
      expect(c1.hidden, isTrue);
      diagram.modeling.toggleCollapse(outer);
      expect(sub.hidden, isTrue);
      diagram.modeling.toggleCollapse(outer);
      expect(sub.hidden, isFalse);
      expect(
        c1.hidden,
        isTrue,
      ); // Inner collapsed container keeps children hidden

      // Re-expand inner `sub`, add external label + self-loop and replace `sub`
      diagram.modeling.toggleCollapse(sub);
      final lbl = diagram.elementFactory.createLabel(
        id: 'sub_lbl',
        width: 60,
        height: 20,
      );
      diagram.modeling.createLabel(sub, const DiagramPoint(300, 320), lbl);
      final loop = diagram.modeling.connect(sub, sub);
      final idxBefore = outer.children.indexOf(sub);

      final repSub = diagram.elementFactory.createShape(
        id: 'sub_rep',
        width: 320,
        height: 220,
      );
      diagram.modeling.replaceShape(
        sub,
        repSub,
        hints: const <String, Object?>{'moveLabels': true},
      );
      expect(outer.children.indexOf(repSub), idxBefore);
      expect(repSub.children, contains(c1));
      expect(repSub.children, contains(c2));
      expect(repSub.children, contains(innerConn));
      expect(lbl.labelTarget, same(repSub));
      expect(loop.source, same(repSub));
      expect(loop.target, same(repSub));
    });

    test('ReconnectConnectionHandler handles 1-point docking; CreateElementsHandler routes DiagramLabel via label.create; Canvas & SpatialIndex harden edge cases', () {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);

      final a = diagram.elementFactory.createShape(
        id: 'a',
        width: 100,
        height: 80,
      );
      final b = diagram.elementFactory.createShape(
        id: 'b',
        width: 100,
        height: 80,
      );
      final c = diagram.elementFactory.createShape(
        id: 'c',
        width: 100,
        height: 80,
      );
      diagram.modeling.createShape(a, const DiagramPoint(150, 140), root);
      diagram.modeling.createShape(b, const DiagramPoint(350, 140), root);
      diagram.modeling.createShape(c, const DiagramPoint(350, 340), root);

      final conn = diagram.modeling.connect(a, b);
      diagram.modeling.reconnectEnd(
        conn,
        c,
        dockingOrWaypoints: <DiagramPoint>[c.mid],
      );
      expect(conn.waypoints.length, greaterThanOrEqualTo(2));
      expect(pointInRect(conn.waypoints.last, c.bounds, 2), isTrue);

      // Marker migration on updateId & findRoot detached null check
      diagram.canvas.addMarker(a, 'active');
      diagram.elementRegistry.updateId(a, 'a_renamed');
      expect(diagram.canvas.hasMarker('a_renamed', 'active'), isTrue);
      expect(diagram.canvas.hasMarker('a', 'active'), isFalse);

      final detached = diagram.elementFactory.createShape(
        id: 'det',
        width: 10,
        height: 10,
      );
      expect(diagram.canvas.findRoot(detached), isNull);

      // Non-finite SpatialIndex bounds ignored & empty subtrees pruned
      final index = SpatialIndex<String>(maxObjectsPerNode: 2);
      index.insert('bad', const DiagramRect(double.nan, 0, 10, 10));
      expect(index.length, 0);
      for (var i = 0; i < 6; i++) {
        index.insert('item_$i', DiagramRect(i * 100.0, 0, 50, 50));
      }
      for (var i = 0; i < 6; i++) {
        expect(index.remove('item_$i'), isTrue);
      }
      expect(index.length, 0);
    });
  });

  group('Phase B: Layout, Docking & Feature services', () {
    test('ManhattanLayout self-loop, pointsOnLine U-turn guard, GeometricConnectionDocking cropping, and SpaceTool constraints', () {
      const rect = DiagramRect(100, 100, 100, 80);
      final loopWps = connectRectangles(rect, rect);
      expect(loopWps.length, greaterThanOrEqualTo(4));
      final loopBox = getBBox(loopWps.map((p) => DiagramRect(p.x, p.y, 1, 1)));
      expect(loopBox.width, greaterThan(10));
      expect(loopBox.height, greaterThan(10));

      // Backtracking U-turn A(0,0) -> B(100,0) -> C(50,0) must NOT collapse B
      const pA = DiagramPoint(0, 0);
      const pB = DiagramPoint(100, 0);
      const pC = DiagramPoint(50, 0);
      expect(pointsOnLine(pA, pC, pB, 0), isFalse);
      final cleaned = withoutRedundantPoints(const <DiagramPoint>[pA, pB, pC]);
      expect(cleaned, hasLength(3));

      // ConnectionDocking keeps exterior bendpoints on 3-segment L-path and drops inside waypoints
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);
      final src = diagram.elementFactory.createShape(
        id: 's',
        width: 100,
        height: 80,
        x: 100,
        y: 100,
      );
      final tgt = diagram.elementFactory.createShape(
        id: 't',
        width: 100,
        height: 80,
        x: 400,
        y: 300,
      );
      diagram.canvas.addShape(src, root);
      diagram.canvas.addShape(tgt, root);
      final c = diagram.elementFactory.createConnection(
        id: 'c',
        source: src,
        target: tgt,
        waypoints: const <DiagramPoint>[
          DiagramPoint(120, 140), // inside src
          DiagramPoint(150, 140), // still inside src
          DiagramPoint(450, 140), // exterior corner bendpoint!
          DiagramPoint(450, 340), // inside tgt
        ],
      );
      final cropped = diagram.connectionDocking.getCroppedWaypoints(
        c,
        source: src,
        target: tgt,
      );
      expect(cropped.first.x, 200);
      expect(cropped, contains(const DiagramPoint(450, 140)));
      expect(cropped.last.y, 300);

      // SpaceTool skips non-resizable shapes via rules and clamps west shrink without shifting right edge
      _DenyShapeResizeRules(diagram.eventBus, const <String>{'pool'});
      final pool = diagram.elementFactory.createShape(
        id: 'pool',
        x: 50,
        y: 50,
        width: 500,
        height: 300,
      );
      final task = diagram.elementFactory.createShape(
        id: 'task',
        x: 180,
        y: 140,
        width: 100,
        height: 80,
      );
      final adj = calculateSpaceAdjustments(
        <DiagramShape>[pool, task],
        SpaceDirection.east,
        200,
        rules: diagram.rules,
      );
      expect(adj.resizingShapes, <DiagramShape>[pool]);
      expect(adj.resizingShapes, isNot(contains(task)));

      final shrunkWest = computeResizedSpaceBounds(
        pool,
        SpaceDirection.west,
        const DiagramPoint(1000, 0),
        minWidth: 100,
      );
      expect(shrunkWest.right, 550);
      expect(shrunkWest.left, 450);
    });

    test('CopyPaste preserves connection labels, hidden state, JSON round-trip, cut, and duplicate', () {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);

      final sub = diagram.elementFactory.createShape(
        id: 'sub',
        width: 240,
        height: 160,
        collapsed: true,
      );
      diagram.modeling.createShape(sub, const DiagramPoint(220, 180), root);
      final hiddenChild = diagram.elementFactory.createShape(
        id: 'hc',
        width: 80,
        height: 60,
      )..hidden = true;
      diagram.modeling.createShape(
        hiddenChild,
        const DiagramPoint(220, 180),
        sub,
      );

      final t1 = diagram.elementFactory.createShape(
        id: 't1',
        width: 80,
        height: 60,
      );
      final t2 = diagram.elementFactory.createShape(
        id: 't2',
        width: 80,
        height: 60,
      );
      diagram.modeling.createShape(t1, const DiagramPoint(100, 400), root);
      diagram.modeling.createShape(t2, const DiagramPoint(300, 400), root);
      final flow = diagram.modeling.connect(t1, t2);
      final flowLbl = diagram.elementFactory.createLabel(
        id: 'fl',
        width: 50,
        height: 20,
        metadata: const {'text': 'go'},
      );
      diagram.modeling.createLabel(flow, const DiagramPoint(200, 380), flowLbl);

      diagram.copyPaste.copy(<DiagramElement>[sub, t1, t2]);
      final json = diagram.copyPaste.exportClipboardJson();

      final targetDiagram = Diagram();
      final targetRoot = targetDiagram.elementFactory.createRoot(id: 'root_2');
      targetDiagram.canvas.addRootElement(targetRoot, activate: true);
      targetDiagram.copyPaste.importClipboardJson(json);

      final pasted = targetDiagram.copyPaste.paste(
        parent: targetRoot,
        position: const DiagramPoint(400, 300),
      );
      final pastedConns = pasted.whereType<DiagramConnection>().toList();
      final pastedLabels = pasted.whereType<DiagramLabel>().toList();
      final pastedShapes = pasted
          .whereType<DiagramShape>()
          .where((s) => !s.isLabel)
          .toList();

      expect(pastedConns, hasLength(1));
      expect(pastedLabels, hasLength(1));
      expect(pastedLabels.single.labelTarget, same(pastedConns.single));
      expect(pastedShapes.any((s) => s.hidden), isTrue);

      // Duplicate & cut
      final dup = targetDiagram.copyPaste.duplicate(
        pastedConns,
        parent: targetRoot,
      );
      expect(dup, isNotEmpty);
      targetDiagram.copyPaste.cut(<DiagramElement>[pastedShapes.first]);
      expect(targetRoot.children.contains(pastedShapes.first), isFalse);
    });

    test('AutoResize recurses up ancestors, AutoPlace skips grandparent Pool, Snapping snaps all edges, DiagramSearch matches labels & types', () {
      final diagram = Diagram();
      diagram.autoResize.provider = _TestAutoResizeProvider();
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);

      final pool = diagram.elementFactory.createShape(
        id: 'pool',
        x: 50,
        y: 50,
        width: 320,
        height: 220,
      );
      final lane = diagram.elementFactory.createShape(
        id: 'lane',
        x: 80,
        y: 50,
        width: 290,
        height: 220,
      );
      final node = diagram.elementFactory.createShape(
        id: 'node_1',
        type: 'bpmn:ServiceTask',
        x: 310,
        y: 120,
        width: 80,
        height: 60,
      );
      diagram.canvas.addShape(pool, root);
      diagram.canvas.addShape(lane, pool);
      diagram.canvas.addShape(node, lane);

      // Move node beyond lane + pool right edge -> recursive AutoResize expands both lane and pool
      diagram.modeling.moveElements(<DiagramElement>[
        node,
      ], const DiagramPoint(150, 0));
      expect(lane.bounds.right, greaterThanOrEqualTo(node.bounds.right));
      expect(pool.bounds.right, greaterThanOrEqualTo(lane.bounds.right));

      // AutoPlace near right edge of lane inside grandparent pool must stay on same row (skipping pool)
      final nextNode = diagram.elementFactory.createShape(
        id: 'node_2',
        width: 80,
        height: 60,
      );
      final pos = diagram.autoPlace.getPlacementPosition(node, nextNode);
      expect(pos.y, node.mid.y);

      // Snapping right & bottom edges + resize + bendpoint
      final peer = diagram.elementFactory.createShape(
        id: 'peer',
        x: 200,
        y: 300,
        width: 100,
        height: 80,
      );
      final snapRight = diagram.snapping.snapShapeOrigin(
        const DiagramPoint(217, 303),
        const DiagramPoint(80, 80),
        <DiagramShape>[peer],
      );
      expect(
        snapRight.point.x,
        220,
      ); // right = 300 aligns with peer.right = 300
      expect(snapRight.point.y, 300); // top = 300 aligns with peer.y = 300

      final resizeSnap = diagram.snapping.snapResizeBounds(
        const DiagramRect(100, 300, 197, 80),
        'e',
        <DiagramShape>[peer],
      );
      expect(resizeSnap.bounds.right, 300);

      final bpSnap = diagram.snapping.snapBendpoint(
        const DiagramPoint(203, 148),
        const <DiagramPoint>[DiagramPoint(200, 100), DiagramPoint(300, 150)],
      );
      expect(bpSnap.point, const DiagramPoint(200, 150));

      // DiagramSearch matches type and attached label metadata
      final lbl = diagram.elementFactory.createLabel(
        id: 'node_1_lbl',
        width: 50,
        height: 20,
        metadata: const {'text': 'Charge Card'},
      );
      diagram.modeling.createLabel(node, const DiagramPoint(460, 200), lbl);
      expect(
        diagram.search.find('ServiceTask').map((r) => r.element),
        contains(node),
      );
      expect(
        diagram.search.find('charge card').map((r) => r.element),
        contains(node),
      );
    });
  });

  group('Phase B: 4 newly completed diagram-js core services', () {
    test('DiagramI18n interpolates templates and fires i18n.changed', () {
      final diagram = Diagram();
      expect(
        diagram.i18n.translate('Delete {count} items', {'count': 3}),
        'Delete 3 items',
      );

      var changedFired = 0;
      diagram.eventBus.on('i18n.changed', (_) {
        changedFired++;
        return null;
      });
      diagram.i18n.setTranslator((tpl, [rep]) => 'DE:$tpl');
      expect(changedFired, 1);
      expect(diagram.i18n.translate('Task'), 'DE:Task');
    });

    test(
      'DiagramScheduler deduplicates by id and cancels on dispose',
      () async {
        final diagram = Diagram();
        var runs = 0;
        unawaited(
          diagram.scheduler.schedule(
            () => runs++,
            id: 'job',
            delay: const Duration(milliseconds: 20),
          ),
        );
        final second = diagram.scheduler.schedule(
          () => runs += 10,
          id: 'job',
          delay: const Duration(milliseconds: 20),
        );
        await second;
        expect(runs, 10);

        var cancelledRuns = 0;
        unawaited(
          diagram.scheduler.schedule(
            () => cancelledRuns++,
            id: 'never',
            delay: const Duration(milliseconds: 30),
          ),
        );
        expect(diagram.scheduler.pendingCount, 1);
        diagram.dispose();
        expect(diagram.scheduler.pendingCount, 0);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(cancelledRuns, 0);
      },
    );

    test('KeepSelectionVisible scrolls previously visible clipped selection into view on canvas.resized', () {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'root_1');
      diagram.canvas.addRootElement(root, activate: true);
      diagram.canvas.setViewportSize(800, 600);

      final s1 = diagram.elementFactory.createShape(
        id: 's1',
        x: 650,
        y: 200,
        width: 100,
        height: 80,
      );
      diagram.canvas.addShape(s1, root);
      diagram.selection.select(s1);
      diagram.keepSelectionVisible.updateVisibilityState();
      expect(diagram.keepSelectionVisible.selectionWasVisible, isTrue);

      // Shrink viewport so x=650..750 is clipped outside 400px width
      diagram.canvas.setViewportSize(400, 600);
      final visible = diagram.canvas.viewbox().visibleRect;
      expect(visible.intersects(s1.bounds), isTrue);
      diagram.dispose();
    });

    test(
      'AutoScrollController emits edge scroll ticks and stops cleanly',
      () async {
        final diagram = Diagram();
        final ticks = <DiagramPoint>[];
        diagram.autoScroll.config = const AutoScrollConfig(
          thresholdIn: 24,
          step: 10,
          interval: Duration(milliseconds: 10),
        );
        diagram.autoScroll.onScrollStep = (dx, dy) =>
            ticks.add(DiagramPoint(dx, dy));

        diagram.autoScroll.startDrag();
        diagram.autoScroll.updatePointer(const DiagramPoint(5, 300), 800, 600);
        expect(diagram.autoScroll.isScrolling, isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 45));
        diagram.autoScroll.stopDrag();
        expect(diagram.autoScroll.isScrolling, isFalse);
        expect(ticks, isNotEmpty);
        expect(ticks.first.x, greaterThan(0));
        diagram.dispose();
      },
    );
  });
}
