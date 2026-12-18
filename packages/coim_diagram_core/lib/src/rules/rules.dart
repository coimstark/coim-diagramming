import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../command/command_handler.dart';
import '../command/command_stack.dart';

/// Rule evaluation service hooking into [CommandStack.canExecute] (matching
/// `diagram-js/lib/features/rules/Rules.js`).
final class Rules {
  Rules(this._commandStack);

  final CommandStack _commandStack;

  /// Evaluates raw rule result for [action] with [context].
  Object? evaluate(String action, [CommandContext? context]) {
    return _commandStack.canExecuteResult(action, context);
  }

  /// Returns `true` if [action] is allowed with [context], `false` if
  /// disallowed.
  bool allowed(String action, [CommandContext? context]) {
    return _commandStack.canExecute(action, context);
  }
}

/// Evaluator callback for a [RuleProvider] rule.
/// Return `true`/non-null to allow, `false` to deny, or `null` to defer to
/// lower priority rules.
typedef RuleEvaluator = Object? Function(CommandContext context);

/// Base class for declarative modeling rule providers (matching
/// `diagram-js/lib/features/rules/RuleProvider.js`).
abstract class RuleProvider {
  RuleProvider(this.eventBus) {
    init();
  }

  final EventBus eventBus;

  /// Override to register rules using [addRule].
  void init();

  /// Registers a rule [evaluator] for [actions] at [priority].
  void addRule(
    Object actions,
    RuleEvaluator evaluator, {
    int priority = EventBus.defaultPriority,
  }) {
    final actionList = actions is Iterable<String>
        ? actions.toList(growable: false)
        : <String>[actions as String];
    for (final action in actionList) {
      eventBus.on('commandStack.$action.canExecute', (event) {
        final ctx = event['context'] as CommandContext? ?? <String, Object?>{};
        return evaluator(ctx);
      }, priority: priority);
    }
  }
}
