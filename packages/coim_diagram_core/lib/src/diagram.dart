import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'command/command_stack.dart';
import 'features/align_elements.dart';
import 'features/auto_place.dart';
import 'features/auto_resize.dart';
import 'features/auto_scroll.dart';
import 'features/copy_paste.dart';
import 'features/distribute_elements.dart';
import 'features/keep_selection_visible.dart';
import 'features/snapping.dart';
import 'layout/connection_docking.dart';
import 'layout/layouter.dart';
import 'modeling/modeling.dart';
import 'rules/rules.dart';

/// Top-level pure-Dart editable diagram container extending [DiagramScene] with
/// command stack, rules, layout, connection docking, modeling, and editing
/// features.
class Diagram extends DiagramScene {
  Diagram({
    super.modules = const <DiagramModule>[],
    int maxHistoryLength = 500,
    super.elementFactory,
    BaseLayouter? layouter,
    BaseLayouter Function(ElementRegistry elementRegistry)? layouterFactory,
    Modeling Function({
      required EventBus eventBus,
      required DiagramElementFactory elementFactory,
      required CommandStack commandStack,
      required DiagramCanvas canvas,
      required ElementRegistry elementRegistry,
      required Rules rules,
      required BaseLayouter layouter,
    })?
    modelingFactory,
    GeometricConnectionDocking? connectionDocking,
    Snapping? snapping,
    super.translator,
  }) : super(autoInit: false) {
    commandStack = CommandStack(eventBus, maxHistoryLength: maxHistoryLength);
    rules = Rules(commandStack);
    this.layouter =
        layouter ??
        (layouterFactory != null
            ? layouterFactory(elementRegistry)
            : ManhattanLayouter());
    this.connectionDocking = connectionDocking ?? GeometricConnectionDocking();
    this.snapping = snapping ?? const Snapping();

    modeling = modelingFactory != null
        ? modelingFactory(
            eventBus: eventBus,
            elementFactory: elementFactory,
            commandStack: commandStack,
            canvas: canvas,
            elementRegistry: elementRegistry,
            rules: rules,
            layouter: this.layouter,
          )
        : Modeling(
            eventBus: eventBus,
            elementFactory: elementFactory,
            commandStack: commandStack,
            canvas: canvas,
            elementRegistry: elementRegistry,
            rules: rules,
            layouter: this.layouter,
            connectionDocking: this.connectionDocking,
          );
    modeling.connectionDocking ??= this.connectionDocking;

    autoPlace = AutoPlace(
      eventBus: eventBus,
      elementRegistry: elementRegistry,
      modeling: modeling,
    );
    autoResize = AutoResize(
      eventBus: eventBus,
      modeling: modeling,
      rules: rules,
    );
    copyPaste = CopyPaste(
      elementFactory: elementFactory,
      modeling: modeling,
      eventBus: eventBus,
      rules: rules,
    );
    alignElements = AlignElements(modeling: modeling, rules: rules);
    distributeElements = DistributeElements(modeling: modeling, rules: rules);
    keepSelectionVisible = KeepSelectionVisible(
      eventBus: eventBus,
      canvas: canvas,
      selection: selection,
      scheduler: scheduler,
    );
    autoScroll = AutoScrollController(eventBus: eventBus, canvas: canvas);

    services
      ..register<Diagram>(this)
      ..register<CommandStack>(commandStack)
      ..register<Rules>(rules)
      ..register<BaseLayouter>(this.layouter)
      ..register<ConnectionDocking>(this.connectionDocking)
      ..register<GeometricConnectionDocking>(this.connectionDocking)
      ..register<Snapping>(this.snapping)
      ..register<Modeling>(modeling)
      ..register<AutoPlace>(autoPlace)
      ..register<AutoResize>(autoResize)
      ..register<CopyPaste>(copyPaste)
      ..register<AlignElements>(alignElements)
      ..register<DistributeElements>(distributeElements)
      ..register<KeepSelectionVisible>(keepSelectionVisible)
      ..register<AutoScrollController>(autoScroll);

    initializeModules();
  }

  late final CommandStack commandStack;
  late final Rules rules;
  late final BaseLayouter layouter;
  late final GeometricConnectionDocking connectionDocking;
  late final Snapping snapping;
  late final Modeling modeling;
  late final AutoPlace autoPlace;
  late final AutoResize autoResize;
  late final CopyPaste copyPaste;
  late final AlignElements alignElements;
  late final DistributeElements distributeElements;
  late final KeepSelectionVisible keepSelectionVisible;
  late final AutoScrollController autoScroll;
}
