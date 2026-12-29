import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

class _TestCounterHandler extends CommandHandler {
  _TestCounterHandler(this.log, this.state);

  final List<String> log;
  final List<int> state;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final delta = context['delta'] as int;
    state[0] += delta;
    log.add('exec:$delta');
    return const <DiagramElement>[];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final delta = context['delta'] as int;
    state[0] -= delta;
    log.add('revert:$delta');
    return const <DiagramElement>[];
  }
}

class _TestRuleProvider extends RuleProvider {
  _TestRuleProvider(super.eventBus);

  @override
  void init() {
    addRule('shape.create', (ctx) {
      return ctx['allow'] as bool? ?? true;
    });
  }
}

void main() {
  group('EventBus, CommandStack, Rules & Selection', () {
    test(
      'EventBus invokes listeners in priority order and supports cancellation',
      () {
        final bus = EventBus();
        final order = <int>[];

        bus.on('evt', (_) {
          order.add(100);
          return null;
        }, priority: 100);
        bus.on('evt', (_) {
          order.add(2000);
          return null;
        }, priority: 2000);
        bus.on('evt', (_) {
          order.add(1000);
          return false;
        });

        final res = bus.fire('evt');
        expect(res, isFalse);
        expect(order, [2000, 1000]);
      },
    );

    test(
      'CommandStack handles 100-step undo/redo symmetry and bounded history',
      () {
        final bus = EventBus();
        final stack = CommandStack(bus, maxHistoryLength: 50);
        final log = <String>[];
        final state = <int>[0];
        stack.register('add', _TestCounterHandler(log, state));

        for (var i = 1; i <= 100; i++) {
          stack.execute('add', {'delta': 1});
        }
        expect(state[0], 100);
        expect(stack.stackLength, 50);

        var undos = 0;
        while (stack.canUndo) {
          stack.undo();
          undos++;
        }
        expect(undos, 50);
        expect(state[0], 50);

        while (stack.canRedo) {
          stack.redo();
        }
        expect(state[0], 100);
      },
    );

    test('CommandStack.runTransaction rolls back on exception', () {
      final bus = EventBus();
      final stack = CommandStack(bus);
      final log = <String>[];
      final state = <int>[10];
      stack.register('add', _TestCounterHandler(log, state));

      expect(
        () => stack.runTransaction(() {
          stack.execute('add', {'delta': 5});
          stack.execute('add', {'delta': 7});
          throw StateError('boom');
        }),
        throwsStateError,
      );

      expect(state[0], 10);
      expect(stack.canUndo, isFalse);
    });

    test('Rules and Selection integrate with EventBus', () {
      final bus = EventBus();
      final stack = CommandStack(bus);
      final rules = Rules(stack);
      _TestRuleProvider(bus);

      expect(rules.allowed('shape.create', {'allow': true}), isTrue);
      expect(rules.allowed('shape.create', {'allow': false}), isFalse);

      final selection = Selection(bus);
      final s1 = DiagramShape(id: 's1');
      final s2 = DiagramShape(id: 's2');
      selection.select(s1);
      selection.select(s2, add: true);
      expect(selection.selectedElements, [s1, s2]);
      selection.deselect(s1);
      expect(selection.selectedElements, [s2]);
      selection.clear();
      expect(selection.selectedElements, isEmpty);
    });
  });
}
