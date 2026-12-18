import '../command/command_handler.dart';
import '../command/command_stack.dart';
import '../core/canvas_model.dart';
import '../core/element_registry.dart';
import '../core/event_bus.dart';
import '../features/align_elements.dart';
import '../features/distribute_elements.dart';
import '../features/space_tool.dart';
import '../geometry/point.dart';
import '../geometry/rect.dart';
import '../layout/connection_docking.dart';
import '../layout/layouter.dart';
import '../model/diagram_element.dart';
import '../rules/rules.dart';
import 'cmd/bulk_commands.dart';
import 'cmd/connection_commands.dart';
import 'cmd/shape_commands.dart';

/// Public modeling service wrapping [CommandStack] operations for shapes,
/// connections, labels, alignment, distribution, and space creation (matching
/// `diagram-js/lib/features/modeling/Modeling.js`).
class Modeling {
  Modeling({
    required this.eventBus,
    required this.elementFactory,
    required this.commandStack,
    required this.canvas,
    required this.elementRegistry,
    required this.rules,
    required this.layouter,
    this.connectionDocking,
  }) {
    eventBus.on('diagram.init', (_) => registerHandlers(commandStack));
  }

  final EventBus eventBus;
  final DiagramElementFactory elementFactory;
  final CommandStack commandStack;
  final DiagramCanvas canvas;
  final ElementRegistry elementRegistry;
  final Rules rules;
  final BaseLayouter layouter;
  ConnectionDocking? connectionDocking;

  Map<String, CommandHandler> getHandlers() {
    ConnectionDocking? resolveDocking() => connectionDocking;
    return <String, CommandHandler>{
      'shape.append': AppendShapeHandler(this, layouter, rules),
      'shape.create': CreateShapeHandler(canvas, elementRegistry),
      'shape.delete': DeleteShapeHandler(canvas, this),
      'shape.move': MoveShapeHandler(this, elementRegistry),
      'shape.resize': ResizeShapeHandler(this, elementRegistry),
      'shape.replace': ReplaceShapeHandler(this, rules),
      'shape.toggleCollapse': ToggleShapeCollapseHandler(this, elementRegistry),
      'spaceTool': SpaceToolHandler(this),
      'label.create': CreateLabelHandler(canvas, elementRegistry),
      'connection.create': CreateConnectionHandler(
        canvas,
        elementRegistry,
        layouter,
        resolveDocking,
      ),
      'connection.delete': DeleteConnectionHandler(canvas, this),
      'connection.move': MoveConnectionHandler(elementRegistry),
      'connection.layout': LayoutConnectionHandler(
        layouter,
        elementRegistry,
        resolveDocking,
      ),
      'connection.updateWaypoints': UpdateWaypointsHandler(elementRegistry),
      'connection.reconnect': ReconnectConnectionHandler(
        elementRegistry,
        this,
      ),
      'elements.create': CreateElementsHandler(this),
      'elements.move': MoveElementsHandler(this),
      'elements.delete': DeleteElementsHandler(this),
      'elements.distribute': DistributeElementsHandler(this),
      'elements.align': AlignElementsHandler(this),
      'element.updateAttachment': UpdateAttachmentHandler(),
    };
  }

  void registerHandlers(CommandStack stack) {
    getHandlers().forEach(stack.register);
  }

  DiagramShape createShape(
    DiagramShape shape,
    DiagramPoint position,
    DiagramContainer? target, {
    int? parentIndex,
    DiagramShape? host,
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('shape.create', <String, Object?>{
      'shape': shape,
      'position': position,
      'parent': target ?? canvas.rootElement,
      'parentIndex': parentIndex,
      'host': host,
      'hints': hints ?? const <String, Object?>{},
    });
    return shape;
  }

  DiagramLabel createLabel(
    DiagramElement target,
    DiagramPoint position,
    DiagramLabel label, {
    DiagramContainer? parent,
  }) {
    commandStack.execute('label.create', <String, Object?>{
      'shape': label,
      'labelTarget': target,
      'position': position,
      'parent': parent ?? target.parent ?? canvas.rootElement,
    });
    return label;
  }

  DiagramShape appendShape(
    DiagramShape source,
    DiagramShape shape,
    DiagramPoint position, {
    DiagramContainer? target,
    DiagramConnection? connection,
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('shape.append', <String, Object?>{
      'source': source,
      'shape': shape,
      'position': position,
      'target': target ?? source.parent ?? canvas.rootElement,
      'connection': ?connection,
      'hints': hints ?? const <String, Object?>{},
    });
    return shape;
  }

  void removeShape(DiagramShape shape, {Map<String, Object?>? hints}) {
    commandStack.execute('shape.delete', <String, Object?>{
      'shape': shape,
      'hints': hints ?? const <String, Object?>{},
    });
  }

  void moveShape(
    DiagramShape shape,
    DiagramPoint delta, {
    DiagramContainer? newParent,
    int? newParentIndex,
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('shape.move', <String, Object?>{
      'shape': shape,
      'delta': delta,
      'newParent': ?newParent,
      'newParentIndex': ?newParentIndex,
      'hints': hints ?? const <String, Object?>{},
    });
  }

  void resizeShape(
    DiagramShape shape,
    DiagramRect newBounds, {
    DiagramRect? minBounds,
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('shape.resize', <String, Object?>{
      'shape': shape,
      'newBounds': newBounds,
      'minBounds': ?minBounds,
      'hints': hints ?? const <String, Object?>{},
    });
  }

  DiagramShape replaceShape(
    DiagramShape oldShape,
    DiagramShape newShape, {
    Map<String, Object?>? hints,
  }) {
    final context = <String, Object?>{
      'oldShape': oldShape,
      'newShape': newShape,
      'hints': hints ?? const <String, Object?>{},
    };
    commandStack.execute('shape.replace', context);
    return context['newShape'] as DiagramShape;
  }

  void toggleCollapse(DiagramShape shape, {DiagramRect? newBounds}) {
    commandStack.execute('shape.toggleCollapse', <String, Object?>{
      'shape': shape,
      'newBounds': ?newBounds,
    });
  }

  void updateAttachment(DiagramShape shape, DiagramShape? newHost) {
    commandStack.execute('element.updateAttachment', <String, Object?>{
      'shape': shape,
      'newHost': newHost,
    });
  }

  DiagramConnection createConnection(
    DiagramElement source,
    DiagramElement target,
    DiagramConnection connection,
    DiagramContainer? parent, {
    int? parentIndex,
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('connection.create', <String, Object?>{
      'source': source,
      'target': target,
      'connection': connection,
      'parent': parent ?? source.parent ?? canvas.rootElement,
      'parentIndex': parentIndex,
      'hints': hints ?? const <String, Object?>{},
    });
    return connection;
  }

  DiagramConnection connect(
    DiagramElement source,
    DiagramElement target, {
    String type = 'connection',
    Object? businessObject,
    Object? di,
    DiagramContainer? parent,
    Map<String, Object?>? hints,
  }) {
    final conn = elementFactory.createConnection(
      type: type,
      businessObject: businessObject,
      di: di,
    );
    return createConnection(
      source,
      target,
      conn,
      parent ?? source.parent,
      hints: hints,
    );
  }

  void removeConnection(
    DiagramConnection connection, {
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('connection.delete', <String, Object?>{
      'connection': connection,
      'hints': hints ?? const <String, Object?>{},
    });
  }

  void moveConnection(
    DiagramConnection connection,
    DiagramPoint delta, {
    DiagramContainer? newParent,
    int? newParentIndex,
  }) {
    commandStack.execute('connection.move', <String, Object?>{
      'connection': connection,
      'delta': delta,
      'newParent': ?newParent,
      'newParentIndex': ?newParentIndex,
    });
  }

  void layoutConnection(
    DiagramConnection connection, {
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('connection.layout', <String, Object?>{
      'connection': connection,
      'hints': hints ?? const <String, Object?>{},
    });
  }

  void updateWaypoints(
    DiagramConnection connection,
    List<DiagramPoint> newWaypoints, {
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('connection.updateWaypoints', <String, Object?>{
      'connection': connection,
      'newWaypoints': newWaypoints,
      'hints': hints ?? const <String, Object?>{},
    });
  }

  void reconnectStart(
    DiagramConnection connection,
    DiagramElement newSource, {
    List<DiagramPoint>? dockingOrWaypoints,
  }) {
    reconnect(
      connection,
      newSource,
      connection.target!,
      dockingOrWaypoints: dockingOrWaypoints,
    );
  }

  void reconnectEnd(
    DiagramConnection connection,
    DiagramElement newTarget, {
    List<DiagramPoint>? dockingOrWaypoints,
  }) {
    reconnect(
      connection,
      connection.source!,
      newTarget,
      dockingOrWaypoints: dockingOrWaypoints,
    );
  }

  void reconnect(
    DiagramConnection connection,
    DiagramElement newSource,
    DiagramElement newTarget, {
    List<DiagramPoint>? dockingOrWaypoints,
  }) {
    commandStack.execute('connection.reconnect', <String, Object?>{
      'connection': connection,
      'newSource': newSource,
      'newTarget': newTarget,
      'dockingOrWaypoints': ?dockingOrWaypoints,
    });
  }

  List<DiagramElement> createElements(
    List<DiagramElement> elements,
    DiagramPoint position,
    DiagramContainer? parent, {
    DiagramShape? host,
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('elements.create', <String, Object?>{
      'elements': elements,
      'position': position,
      'parent': parent ?? canvas.rootElement,
      'host': ?host,
      'hints': hints ?? const <String, Object?>{},
    });
    return elements;
  }

  void moveElements(
    List<DiagramElement> shapes,
    DiagramPoint delta, {
    DiagramContainer? newParent,
    DiagramShape? newHost,
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('elements.move', <String, Object?>{
      'shapes': shapes,
      'delta': delta,
      'newParent': ?newParent,
      'newHost': ?newHost,
      'hints': hints ?? const <String, Object?>{},
    });
  }

  void removeElements(List<DiagramElement> elements) {
    commandStack.execute('elements.delete', <String, Object?>{
      'elements': elements,
    });
  }

  void alignElements(List<DiagramShape> elements, AlignDirection alignment) {
    commandStack.execute('elements.align', <String, Object?>{
      'elements': elements,
      'alignment': alignment,
    });
  }

  void distributeElements(
    List<DistributeGroup> groups,
    DistributeAxis axis,
  ) {
    commandStack.execute('elements.distribute', <String, Object?>{
      'groups': groups,
      'axis': axis,
    });
  }

  void createSpace(
    List<DiagramShape> movingShapes,
    List<DiagramShape> resizingShapes,
    DiagramPoint delta,
    SpaceDirection direction,
    double start,
  ) {
    commandStack.execute('spaceTool', <String, Object?>{
      'movingShapes': movingShapes,
      'resizingShapes': resizingShapes,
      'delta': delta,
      'direction': direction,
      'start': start,
    });
  }
}
