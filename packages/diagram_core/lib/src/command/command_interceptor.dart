import '../core/event_bus.dart';
import 'command_handler.dart';

typedef CommandHookCallback = Object? Function(
  String command,
  CommandContext context,
  DiagramEvent event,
);

/// Helper base class for behaviors that intercept `CommandStack` lifecycle
/// phases (`canExecute`, `preExecute`, `execute`, `executed`, `postExecute`,
/// `postExecuted`, `revert`, `reverted`).
abstract class CommandInterceptor {
  CommandInterceptor(this.eventBus);

  final EventBus eventBus;

  void _hook(
    Iterable<String> commands,
    String phase,
    CommandHookCallback fn, {
    int priority = EventBus.defaultPriority,
  }) {
    final events = commands
        .map((cmd) => cmd.isEmpty ? 'commandStack.$phase' : 'commandStack.$cmd.$phase')
        .toList(growable: false);
    eventBus.onMany(events, (event) {
      final cmd = event['command'] as String? ?? '';
      final ctx = event['context'] as CommandContext? ?? <String, Object?>{};
      return fn(cmd, ctx, event);
    }, priority: priority);
  }

  void canExecute(
    Iterable<String> commands,
    bool? Function(String command, CommandContext context, DiagramEvent event)
        fn, {
    int priority = EventBus.defaultPriority,
  }) =>
      _hook(commands, 'canExecute', fn, priority: priority);

  void preExecute(
    Iterable<String> commands,
    void Function(String command, CommandContext context, DiagramEvent event) fn, {
    int priority = EventBus.defaultPriority,
  }) =>
      _hook(commands, 'preExecute', (c, ctx, e) {
        fn(c, ctx, e);
        return null;
      }, priority: priority);

  void preExecuted(
    Iterable<String> commands,
    void Function(String command, CommandContext context, DiagramEvent event) fn, {
    int priority = EventBus.defaultPriority,
  }) =>
      _hook(commands, 'preExecuted', (c, ctx, e) {
        fn(c, ctx, e);
        return null;
      }, priority: priority);

  void execute(
    Iterable<String> commands,
    void Function(String command, CommandContext context, DiagramEvent event) fn, {
    int priority = EventBus.defaultPriority,
  }) =>
      _hook(commands, 'execute', (c, ctx, e) {
        fn(c, ctx, e);
        return null;
      }, priority: priority);

  void executed(
    Iterable<String> commands,
    void Function(String command, CommandContext context, DiagramEvent event) fn, {
    int priority = EventBus.defaultPriority,
  }) =>
      _hook(commands, 'executed', (c, ctx, e) {
        fn(c, ctx, e);
        return null;
      }, priority: priority);

  void postExecute(
    Iterable<String> commands,
    void Function(String command, CommandContext context, DiagramEvent event) fn, {
    int priority = EventBus.defaultPriority,
  }) =>
      _hook(commands, 'postExecute', (c, ctx, e) {
        fn(c, ctx, e);
        return null;
      }, priority: priority);

  void postExecuted(
    Iterable<String> commands,
    void Function(String command, CommandContext context, DiagramEvent event) fn, {
    int priority = EventBus.defaultPriority,
  }) =>
      _hook(commands, 'postExecuted', (c, ctx, e) {
        fn(c, ctx, e);
        return null;
      }, priority: priority);

  void revert(
    Iterable<String> commands,
    void Function(String command, CommandContext context, DiagramEvent event) fn, {
    int priority = EventBus.defaultPriority,
  }) =>
      _hook(commands, 'revert', (c, ctx, e) {
        fn(c, ctx, e);
        return null;
      }, priority: priority);

  void reverted(
    Iterable<String> commands,
    void Function(String command, CommandContext context, DiagramEvent event) fn, {
    int priority = EventBus.defaultPriority,
  }) =>
      _hook(commands, 'reverted', (c, ctx, e) {
        fn(c, ctx, e);
        return null;
      }, priority: priority);
}
