import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_erd_core/coim_erd_core.dart';

/// Modeling rule provider enforcing structural ERD constraints:
/// - Foreign-key relationships may connect only `erd:Table` shapes (including
///   self-referencing tables).
/// - Notes and Groups may not be FK endpoints.
class ErdRules {
  ErdRules(this._eventBus) {
    _eventBus.on('commandStack.connection.create.canExecute', (event) {
      final ctx = event['context'] as Map<String, Object?>? ?? const {};
      final src = ctx['source'];
      final tgt = ctx['target'];
      if (src is DiagramElement && tgt is DiagramElement) {
        return canConnect(src, tgt);
      }
      return null;
    }, priority: 1500);

    _eventBus.on('commandStack.connection.reconnect.canExecute', (event) {
      final ctx = event['context'] as Map<String, Object?>? ?? const {};
      final src = ctx['newSource'];
      final tgt = ctx['newTarget'];
      if (src is DiagramElement && tgt is DiagramElement) {
        return canConnect(src, tgt);
      }
      return null;
    }, priority: 1500);
  }

  final EventBus _eventBus;

  bool canConnect(DiagramElement source, DiagramElement target) =>
      source.type == ErdSceneBuilder.tableType &&
      target.type == ErdSceneBuilder.tableType;

  bool canResize(DiagramShape shape) =>
      shape.type == ErdSceneBuilder.tableType ||
      shape.type == ErdSceneBuilder.groupType ||
      shape.type == ErdSceneBuilder.noteType;

  bool canMove(DiagramElement element) => !element.isRoot;
}
