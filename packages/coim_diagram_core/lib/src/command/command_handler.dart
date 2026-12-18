import 'package:coim_diagram_scene/coim_diagram_scene.dart';

/// Mutable key/value context carried through a [CommandHandler]'s
/// `canExecute`, `preExecute`, `execute`, `postExecute`, and `revert` phases.
typedef CommandContext = Map<String, Object?>;

/// Base contract for undoable diagram modeling commands.
abstract class CommandHandler {
  /// Optional validation hook evaluated when `commandStack.canExecute` is
  /// called. Returning `false` forbids execution.
  bool? canExecute(CommandContext context) => null;

  /// Optional pre-execution hook permitted to execute child commands.
  void preExecute(CommandContext context) {}

  /// Performs the atomic state mutation and returns modified [DiagramElement]s
  /// to be marked dirty in `elements.changed`. Must NOT execute nested commands.
  List<DiagramElement> execute(CommandContext context) =>
      const <DiagramElement>[];

  /// Reverses the mutation performed by [execute] and returns modified
  /// [DiagramElement]s. Must NOT execute nested commands.
  List<DiagramElement> revert(CommandContext context) =>
      const <DiagramElement>[];

  /// Optional post-execution hook permitted to execute child commands.
  void postExecute(CommandContext context) {}
}
