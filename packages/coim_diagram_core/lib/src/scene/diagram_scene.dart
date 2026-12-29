import 'package:meta/meta.dart';

import 'core/canvas_model.dart';
import 'core/element_registry.dart';
import 'core/event_bus.dart';
import 'core/service_registry.dart';
import 'features/diagram_i18n.dart';
import 'features/diagram_scheduler.dart';
import 'features/search.dart';
import 'model/diagram_element.dart';
import 'selection/selection.dart';

/// Lightweight pure-Dart read-only diagram scene container wiring core
/// services (event bus, element registry, canvas, selection, search, i18n, and
/// scheduler) without allocating editing, command-stack, or modeling services.
///
/// Full editing engines extend [DiagramScene] (for example `Diagram` from
/// `coim_diagram_core`) by passing `autoInit: false`, registering additional
/// services, and then calling [initializeModules].
class DiagramScene {
  DiagramScene({
    Iterable<DiagramModule> modules = const <DiagramModule>[],
    DiagramElementFactory? elementFactory,
    DiagramTranslator? translator,
    bool autoInit = true,
  }) : _pendingModules = modules.toList(growable: false) {
    services = DiagramServices();
    eventBus = EventBus();
    this.elementFactory = elementFactory ?? DiagramElementFactory();
    elementRegistry = ElementRegistry(eventBus);
    canvas = DiagramCanvas(eventBus, elementRegistry);
    selection = Selection(eventBus);
    search = DiagramSearch(elementRegistry);
    i18n = DiagramI18n(eventBus, translator: translator);
    scheduler = DiagramScheduler(eventBus);

    services
      ..register<DiagramScene>(this)
      ..register<EventBus>(eventBus)
      ..register<DiagramElementFactory>(this.elementFactory)
      ..register<ElementRegistry>(elementRegistry)
      ..register<DiagramCanvas>(canvas)
      ..register<Selection>(selection)
      ..register<DiagramSearch>(search)
      ..register<DiagramI18n>(i18n)
      ..register<DiagramScheduler>(scheduler);

    if (autoInit) {
      initializeModules();
    }
  }

  final List<DiagramModule> _pendingModules;
  bool _initialized = false;
  bool _disposed = false;

  late final DiagramServices services;
  late final EventBus eventBus;
  late final DiagramElementFactory elementFactory;
  late final ElementRegistry elementRegistry;
  late final DiagramCanvas canvas;
  late final Selection selection;
  late final DiagramSearch search;
  late final DiagramI18n i18n;
  late final DiagramScheduler scheduler;

  bool get isInitialized => _initialized;
  bool get isDisposed => _disposed;

  /// Registers and initializes pending [DiagramModule]s and fires
  /// `'diagram.init'`. Called automatically when `autoInit` is `true`, or once
  /// by subclasses after registering their own services.
  @protected
  void initializeModules() {
    if (_initialized) return;
    _initialized = true;
    for (final m in _pendingModules) {
      m.register(services);
    }
    for (final m in _pendingModules) {
      m.initialize(services);
    }
    eventBus.fire('diagram.init');
  }

  /// Clears all elements and transient scene state without destroying this
  /// instance.
  void clear() {
    eventBus.fire('diagram.clear');
  }

  /// Releases listeners, cancels scheduled tasks, and clears spatial indices.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    clear();
    eventBus.fire('diagram.destroy');
  }
}
