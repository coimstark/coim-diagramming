import 'command/command_stack.dart';
import 'core/canvas_model.dart';
import 'core/element_registry.dart';
import 'core/event_bus.dart';
import 'core/service_registry.dart';
import 'features/align_elements.dart';
import 'features/auto_place.dart';
import 'features/auto_resize.dart';
import 'features/auto_scroll.dart';
import 'features/copy_paste.dart';
import 'features/diagram_i18n.dart';
import 'features/diagram_scheduler.dart';
import 'features/distribute_elements.dart';
import 'features/keep_selection_visible.dart';
import 'features/search.dart';
import 'features/snapping.dart';
import 'layout/connection_docking.dart';
import 'layout/layouter.dart';
import 'model/diagram_element.dart';
import 'modeling/modeling.dart';
import 'rules/rules.dart';
import 'selection/selection.dart';

/// Top-level pure-Dart diagram container wiring core services, command stack,
/// rules, layout, selection, modeling, and extension modules (matching
/// `diagram-js/lib/Diagram.js`).
class Diagram {
  Diagram({
    Iterable<DiagramModule> modules = const <DiagramModule>[],
    int maxHistoryLength = 500,
    DiagramElementFactory? elementFactory,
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
    })? modelingFactory,
    GeometricConnectionDocking? connectionDocking,
    Snapping? snapping,
    DiagramTranslator? translator,
  }) {
    services = DiagramServices();
    eventBus = EventBus();
    this.elementFactory = elementFactory ?? DiagramElementFactory();
    elementRegistry = ElementRegistry(eventBus);
    canvas = DiagramCanvas(eventBus, elementRegistry);
    commandStack = CommandStack(eventBus, maxHistoryLength: maxHistoryLength);
    rules = Rules(commandStack);
    selection = Selection(eventBus);
    this.layouter = layouter ??
        (layouterFactory != null
            ? layouterFactory(elementRegistry)
            : ManhattanLayouter());
    this.connectionDocking = connectionDocking ?? GeometricConnectionDocking();
    this.snapping = snapping ?? const Snapping();

    modeling = modelingFactory != null
        ? modelingFactory(
            eventBus: eventBus,
            elementFactory: this.elementFactory,
            commandStack: commandStack,
            canvas: canvas,
            elementRegistry: elementRegistry,
            rules: rules,
            layouter: this.layouter,
          )
        : Modeling(
            eventBus: eventBus,
            elementFactory: this.elementFactory,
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
      elementFactory: this.elementFactory,
      modeling: modeling,
      eventBus: eventBus,
      rules: rules,
    );
    search = DiagramSearch(elementRegistry);
    alignElements = AlignElements(modeling: modeling, rules: rules);
    distributeElements = DistributeElements(modeling: modeling, rules: rules);
    i18n = DiagramI18n(eventBus, translator: translator);
    scheduler = DiagramScheduler(eventBus);
    keepSelectionVisible = KeepSelectionVisible(
      eventBus: eventBus,
      canvas: canvas,
      selection: selection,
      scheduler: scheduler,
    );
    autoScroll = AutoScrollController(
      eventBus: eventBus,
      canvas: canvas,
    );

    services
      ..register<Diagram>(this)
      ..register<EventBus>(eventBus)
      ..register<DiagramElementFactory>(this.elementFactory)
      ..register<ElementRegistry>(elementRegistry)
      ..register<DiagramCanvas>(canvas)
      ..register<CommandStack>(commandStack)
      ..register<Rules>(rules)
      ..register<Selection>(selection)
      ..register<BaseLayouter>(this.layouter)
      ..register<ConnectionDocking>(this.connectionDocking)
      ..register<GeometricConnectionDocking>(this.connectionDocking)
      ..register<Snapping>(this.snapping)
      ..register<Modeling>(modeling)
      ..register<AutoPlace>(autoPlace)
      ..register<AutoResize>(autoResize)
      ..register<CopyPaste>(copyPaste)
      ..register<DiagramSearch>(search)
      ..register<AlignElements>(alignElements)
      ..register<DistributeElements>(distributeElements)
      ..register<DiagramI18n>(i18n)
      ..register<DiagramScheduler>(scheduler)
      ..register<KeepSelectionVisible>(keepSelectionVisible)
      ..register<AutoScrollController>(autoScroll);

    final moduleList = modules.toList(growable: false);
    for (final m in moduleList) {
      m.register(services);
    }
    for (final m in moduleList) {
      m.initialize(services);
    }

    eventBus.fire('diagram.init');
  }

  late final DiagramServices services;
  late final EventBus eventBus;
  late final DiagramElementFactory elementFactory;
  late final ElementRegistry elementRegistry;
  late final DiagramCanvas canvas;
  late final CommandStack commandStack;
  late final Rules rules;
  late final Selection selection;
  late final BaseLayouter layouter;
  late final GeometricConnectionDocking connectionDocking;
  late final Snapping snapping;
  late final Modeling modeling;
  late final AutoPlace autoPlace;
  late final AutoResize autoResize;
  late final CopyPaste copyPaste;
  late final DiagramSearch search;
  late final AlignElements alignElements;
  late final DistributeElements distributeElements;
  late final DiagramI18n i18n;
  late final DiagramScheduler scheduler;
  late final KeepSelectionVisible keepSelectionVisible;
  late final AutoScrollController autoScroll;

  bool _disposed = false;
  bool get isDisposed => _disposed;

  /// Clears all elements and command history without destroying the instance.
  void clear() {
    eventBus.fire('diagram.clear');
  }

  /// Releases listeners, clears spatial indices and command history.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    clear();
    eventBus.fire('diagram.destroy');
  }
}
