import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../providers/default_context_pad_provider.dart';
import '../providers/default_palette_provider.dart';
import '../providers/default_properties_provider.dart';
import '../providers/element_template_properties_provider.dart';
import 'bpmn_extension_contracts.dart';

/// Public controller coordinating a full native BPMN 2.0.2 editing session,
/// viewport, selection, undo/redo, validation, diffing, simulation, and export.
///
/// Implements [BpmnSearchTarget] so viewer components such as
/// [CoimBpmnSearchOverlay] integrate seamlessly. Heavy optional subsystems
/// ([tokenSimulator], linter) are initialized lazily on first access.
class CoimBpmnController extends ChangeNotifier implements BpmnSearchTarget {
  CoimBpmnController({
    this.profile = BpmnModdleProfile.standard,
    BpmnThemeData? theme,
    this.lintConfig = BpmnLintConfig.recommended,
    List<BpmnLintRule> customLintRules = const <BpmnLintRule>[],
    List<DiagramElementRenderer> customRenderers =
        const <DiagramElementRenderer>[],
    List<BpmnPaletteProvider>? paletteProviders,
    List<BpmnContextPadProvider>? contextPadProviders,
    List<BpmnPropertiesProvider>? propertiesProviders,
    List<ModdlePackageDescriptor> additionalPackages =
        const <ModdlePackageDescriptor>[],
    bool readOnly = false,
  }) : theme = theme ?? BpmnThemeData.light(),
       _customLintRules = List<BpmnLintRule>.of(customLintRules),
       _readOnly = readOnly {
    modeler = HeadlessBpmnModeler(
      profile: profile,
      additionalPackages: additionalPackages,
    );

    viewport = DiagramViewportController(
      canvas: modeler.canvas,
      eventBus: modeler.eventBus,
    );
    scene = DiagramSceneController(modeler.diagram);
    overlays = DiagramOverlayController();
    _defaultRenderer = BpmnElementRenderer(bpmnTheme: this.theme);
    rendererRegistry = DiagramRendererRegistry(
      initialRenderers: <DiagramElementRenderer>[
        _defaultRenderer,
        ...customRenderers,
      ],
    );
    interaction = DiagramInteractionController(
      diagram: modeler.diagram,
      scene: scene,
      viewport: viewport,
      readOnly: readOnly,
      canResizePredicate: _canResizeShape,
      canMovePredicate: _canMoveElement,
    );

    _paletteProviders.addAll(
      paletteProviders ??
          <BpmnPaletteProvider>[const DefaultBpmnPaletteProvider()],
    );
    _paletteProviders.sort((a, b) => b.priority.compareTo(a.priority));

    _contextPadProviders.addAll(
      contextPadProviders ??
          <BpmnContextPadProvider>[const DefaultBpmnContextPadProvider()],
    );
    _contextPadProviders.sort((a, b) => b.priority.compareTo(a.priority));

    _propertiesProviders.addAll(
      propertiesProviders ??
          <BpmnPropertiesProvider>[
            const DefaultBpmnPropertiesProvider(),
            const ElementTemplatePropertiesProvider(),
            const Camunda7PropertiesProvider(),
            const ZeebePropertiesProvider(),
            const CustomExtensionPropertiesProvider(),
          ],
    );
    _propertiesProviders.sort((a, b) => b.priority.compareTo(a.priority));

    _subscriptions.add(
      modeler.eventBus.on('commandStack.changed', (event) {
        final trigger = event['trigger'] as String? ?? 'execute';
        _changesController.add(
          BpmnDocumentChangeEvent(
            command: event['command'] as String? ?? trigger,
            isUndo: trigger == 'undo',
            isRedo: trigger == 'redo',
          ),
        );
        notifyListeners();
        return null;
      }),
    );

    _subscriptions.add(
      modeler.eventBus.onMany(
        const <String>['selection.changed', 'root.set', 'import.done'],
        (_) {
          notifyListeners();
          return null;
        },
      ),
    );
  }

  final BpmnModdleProfile profile;
  BpmnThemeData theme;
  BpmnLintConfig lintConfig;
  final List<BpmnLintRule> _customLintRules;
  bool _readOnly;

  late final HeadlessBpmnModeler modeler;
  @override
  late final DiagramViewportController viewport;
  late final DiagramSceneController scene;
  late final DiagramInteractionController interaction;
  late final DiagramRendererRegistry rendererRegistry;
  late BpmnElementRenderer _defaultRenderer;
  late final DiagramOverlayController overlays;

  BpmnTokenSimulator? _tokenSimulator;
  BpmnLinter? _linter;

  /// Lazily initialized token simulator (zero cost unless accessed).
  BpmnTokenSimulator get tokenSimulator {
    final existing = _tokenSimulator;
    if (existing != null) return existing;
    final created = BpmnTokenSimulator(modeler);
    created.addListener(_onSimulationSnapshot);
    _tokenSimulator = created;
    return created;
  }

  /// Lazily initialized linter (zero cost unless linting is invoked).
  BpmnLinter get _effectiveLinter =>
      _linter ??= BpmnLinter(config: lintConfig, customRules: _customLintRules);

  @override
  DiagramSearch get search => modeler.search;

  @override
  Selection get selection => modeler.selection;

  final List<BpmnPaletteProvider> _paletteProviders = <BpmnPaletteProvider>[];
  final List<BpmnContextPadProvider> _contextPadProviders =
      <BpmnContextPadProvider>[];
  final List<BpmnPropertiesProvider> _propertiesProviders =
      <BpmnPropertiesProvider>[];
  final List<void Function()> _subscriptions = <void Function()>[];
  final StreamController<BpmnDocumentChangeEvent> _changesController =
      StreamController<BpmnDocumentChangeEvent>.broadcast();

  final Map<String, BpmnElementStatus> _statuses =
      <String, BpmnElementStatus>{};
  final Set<String> _diffMarkedIds = <String>{};
  final Set<String> _simOverlayIds = <String>{};
  final Map<String, int> _simGatewayChoiceIdx = <String, int>{};
  final List<DiagramRoot> _breadcrumbs = <DiagramRoot>[];
  List<FeelVariableInfo> feelContextVariables = const <FeelVariableInfo>[];

  /// Returns external [feelContextVariables] merged with process variables
  /// automatically extracted from the current BPMN model around [target].
  List<FeelVariableInfo> extractFeelVariables([DiagramElement? target]) {
    final extracted = FeelProcessVariableExtractor.extract(
      definitions,
      scopeElement: getBusinessObject(target),
    );
    if (feelContextVariables.isEmpty) return extracted;
    final merged = <String, FeelVariableInfo>{
      for (final v in extracted) v.name: v,
      for (final v in feelContextVariables) v.name: v,
    };
    return merged.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  BpmnLintResult? _lastLintResult;
  bool _isSimulating = false;
  bool _disposed = false;

  bool get readOnly => _readOnly;
  set readOnly(bool value) {
    if (_readOnly == value) return;
    _readOnly = value;
    interaction.readOnly = value;
    notifyListeners();
  }

  BpmnModeling get modeling => modeler.modeling;
  BpmnDefinitions? get definitions => modeler.definitions;
  bool get hasDocument =>
      modeler.definitions != null && modeler.elementRegistry.length > 0;
  ElementTemplateRegistry get elementTemplates => modeler.elementTemplates;
  bool get canUndo => modeler.canUndo;
  bool get canRedo => modeler.canRedo;
  bool get isSimulating => _isSimulating;
  BpmnLintResult? get lastLintResult => _lastLintResult;
  Stream<BpmnDocumentChangeEvent> get changes => _changesController.stream;
  List<DiagramElement> get selectedElements =>
      modeler.selection.selectedElements;
  DiagramElement? get primarySelection =>
      selectedElements.isEmpty ? null : selectedElements.first;
  List<DiagramRoot> get breadcrumbs =>
      List<DiagramRoot>.unmodifiable(_breadcrumbs);

  // ---- Import / Export ----

  Future<BpmnImportResult> importXml(String xml, {String? diagramId}) async =>
      importXmlSync(xml, diagramId: diagramId);

  Future<BpmnImportResult> importBytes(
    Uint8List bytes, {
    String? diagramId,
  }) async => importXmlSync(utf8.decode(bytes), diagramId: diagramId);

  Future<BpmnImportResult> importFile(File file, {String? diagramId}) async {
    final bytes = await file.readAsBytes();
    return importXmlSync(utf8.decode(bytes), diagramId: diagramId);
  }

  BpmnImportResult importDefinitions(
    BpmnDefinitions definitions, {
    BpmndiBpmnDiagram? diagram,
  }) {
    resetSimulation();
    clearDiff();
    clearAllStatuses();
    clearAllBadges();
    final res = modeler.importDefinitions(definitions, diagram: diagram);
    _breadcrumbs.clear();
    if (modeler.canvas.rootElement != null) {
      _breadcrumbs.add(modeler.canvas.rootElement!);
    }
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  List<BpmndiBpmnDiagram> get diagrams =>
      modeler.definitions?.diagrams ?? const <BpmndiBpmnDiagram>[];

  void openDiagramById(String diagramId) {
    final defs = modeler.definitions;
    if (defs == null) return;
    final target = defs.diagrams.cast<BpmndiBpmnDiagram?>().firstWhere(
      (d) => d?.id == diagramId,
      orElse: () => null,
    );
    if (target == null) return;
    importDefinitions(defs, diagram: target);
  }

  void zoomIn([double factor = 1.25]) => viewport.zoomByFactor(factor);
  void zoomOut([double factor = 1.25]) => viewport.zoomByFactor(1 / factor);
  void zoomToFit() => viewport.zoomToFit();
  void centerOnElement(String elementId) {
    final el = modeler.elementRegistry.get(elementId);
    if (el != null) viewport.scrollToElement(el);
  }

  BpmnImportResult importXmlSync(String xml, {String? diagramId}) {
    resetSimulation();
    clearDiff();
    clearAllStatuses();
    clearAllBadges();
    final res = modeler.importXmlSync(xml, diagramId: diagramId);
    _breadcrumbs.clear();
    if (modeler.canvas.rootElement != null) {
      _breadcrumbs.add(modeler.canvas.rootElement!);
    }
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  BpmnImportResult createDiagram() {
    resetSimulation();
    clearDiff();
    clearAllStatuses();
    clearAllBadges();
    final res = modeler.createDiagram();
    _breadcrumbs.clear();
    if (modeler.canvas.rootElement != null) {
      _breadcrumbs.add(modeler.canvas.rootElement!);
    }
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  /// Creates an empty BPMN 2.0.2 Choreography diagram (`bpmn:Choreography`).
  BpmnImportResult createChoreographyDiagram() {
    resetSimulation();
    clearDiff();
    clearAllStatuses();
    clearAllBadges();
    final res = modeler.createChoreographyDiagram();
    _breadcrumbs.clear();
    if (modeler.canvas.rootElement != null) {
      _breadcrumbs.add(modeler.canvas.rootElement!);
    }
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  /// Creates an empty BPMN 2.0.2 Conversation diagram (`bpmn:Collaboration`).
  BpmnImportResult createConversationDiagram() {
    resetSimulation();
    clearDiff();
    clearAllStatuses();
    clearAllBadges();
    final res = modeler.createConversationDiagram();
    _breadcrumbs.clear();
    if (modeler.canvas.rootElement != null) {
      _breadcrumbs.add(modeler.canvas.rootElement!);
    }
    viewport.zoomToFit();
    notifyListeners();
    return res;
  }

  /// Programmatically creates a Choreography Activity (`ChoreographyTask`,
  /// `SubChoreography`, or `CallChoreography`) with default Participant Bands.
  DiagramShape createChoreographyActivity({
    String type = 'bpmn:ChoreographyTask',
    String? name,
    required Offset position,
    List<String> participantNames = const <String>[
      'Participant A',
      'Participant B',
    ],
    bool isExpanded = false,
  }) => modeling.createChoreographyActivity(
    type: type,
    name: name,
    position: DiagramPoint(position.dx, position.dy),
    participantNames: participantNames,
    isExpanded: isExpanded,
  );

  /// Programmatically creates a Conversation Node (`Conversation`,
  /// `SubConversation`, or `CallConversation`).
  DiagramShape createConversationNode({
    String type = 'bpmn:Conversation',
    String? name,
    required Offset position,
  }) => modeling.createConversationNode(
    type: type,
    name: name,
    position: DiagramPoint(position.dx, position.dy),
  );

  Future<BpmnSerializeResult> saveXml({bool format = true}) =>
      modeler.saveXml(format: format);

  BpmnSerializeResult saveXmlSync({bool format = true}) =>
      modeler.saveXmlSync(format: format);

  String exportSvg({
    BpmnSvgExportOptions options = const BpmnSvgExportOptions(),
  }) {
    return const BpmnSvgExporter().export(modeler, options: options);
  }

  Future<Uint8List> exportPng({BpmnPngExportOptions? options}) {
    final exportTheme = options?.theme ?? theme;
    final registry = identical(exportTheme, theme)
        ? rendererRegistry
        : DiagramRendererRegistry(
            initialRenderers: <DiagramElementRenderer>[
              BpmnElementRenderer(bpmnTheme: exportTheme),
              ...rendererRegistry.renderers.where(
                (r) => !identical(r, _defaultRenderer),
              ),
            ],
          );
    return const BpmnPngExporter().exportScene(
      modeler.diagram,
      rendererRegistry: registry,
      options: options ?? BpmnPngExportOptions(theme: theme),
    );
  }

  // ---- Programmatic Modeling Shortcuts ----

  DiagramShape createTask({
    String? name,
    required Offset position,
    String type = 'bpmn:Task',
  }) {
    return createShape(type: type, position: position, name: name);
  }

  DiagramShape createShape({
    required String type,
    required Offset position,
    String? name,
    bool? isExpanded,
    String? eventDefinitionType,
  }) {
    final shape = modeler.elementFactory.createBpmnShape(
      type: type,
      isExpanded: isExpanded,
      eventDefinitionType: eventDefinitionType,
    );
    final bo = getBusinessObject(shape);
    if (bo != null && name != null) {
      bo.set('name', name);
    }
    final root = modeler.canvas.rootElement;
    final created = modeling.createShape(
      shape,
      DiagramPoint(position.dx, position.dy),
      root,
    );
    modeler.selection.select(created);
    return created;
  }

  DiagramShape appendShape(
    DiagramShape source, {
    required String type,
    String? name,
    String? eventDefinitionType,
  }) {
    final shape = modeler.elementFactory.createBpmnShape(
      type: type,
      eventDefinitionType: eventDefinitionType,
    );
    final bo = getBusinessObject(shape);
    if (bo != null && name != null) {
      bo.set('name', name);
    }
    final appended = modeler.autoPlace.append(source, shape);
    modeler.selection.select(appended);
    return appended;
  }

  DiagramConnection connect(DiagramElement source, DiagramElement target) =>
      modeling.connect(source, target);

  DiagramShape replaceElement(DiagramShape shape, BpmnReplaceTarget target) {
    final replaced = modeling.replaceElement(shape, target);
    modeler.selection.select(replaced);
    return replaced;
  }

  void updateLabel(DiagramElement element, String? label) =>
      modeling.updateLabel(element, label);

  void updateProperties(DiagramElement element, Map<String, Object?> props) =>
      modeling.updateProperties(element, props);

  void setColor(
    List<DiagramElement> elements, {
    String? fill,
    String? stroke,
    bool hasFill = false,
    bool hasStroke = false,
  }) {
    modeling.setColor(
      elements,
      fill: fill,
      stroke: stroke,
      hasFill: hasFill,
      hasStroke: hasStroke,
    );
  }

  void removeSelected() {
    final sel = List<DiagramElement>.of(selectedElements);
    if (sel.isEmpty) return;
    modeling.removeElements(sel);
  }

  /// Duplicates the current selection offset by `(30, 30)` and selects copies.
  List<DiagramElement> duplicateSelected() {
    final sel = selectedElements;
    final root = modeler.canvas.rootElement;
    if (readOnly || sel.isEmpty || root == null) {
      return const <DiagramElement>[];
    }
    modeler.copyPaste.copy(sel);
    final clip = modeler.copyPaste.clipboard;
    var sumX = 0.0;
    var sumY = 0.0;
    var count = 0;
    for (final d in clip) {
      if (d.kind == 'shape') {
        sumX += d.x + d.width / 2;
        sumY += d.y + d.height / 2;
        count++;
      }
    }
    final center = count > 0
        ? DiagramPoint(sumX / count + 30, sumY / count + 30)
        : viewport.visibleDiagramRect.exactMid;
    final pasted = modeler.copyPaste.paste(parent: root, position: center);
    modeler.selection.select(pasted);
    return pasted;
  }

  /// Creates and attaches a `bpmn:BoundaryEvent` onto [host].
  DiagramShape attachBoundaryEvent(
    DiagramShape host, {
    String? eventDefinitionType,
    bool cancelActivity = true,
  }) {
    final shape = modeler.elementFactory.createBpmnShape(
      type: 'bpmn:BoundaryEvent',
      eventDefinitionType: eventDefinitionType,
    );
    final bo = getBusinessObject(shape);
    if (bo != null && !cancelActivity) {
      bo.set('cancelActivity', false);
    }
    final pos = DiagramPoint(host.bounds.right - 20, host.bounds.bottom);
    final p = host.parent;
    final parent = p is DiagramContainer ? p : modeler.canvas.rootElement;
    final attached = modeling.createShape(
      shape,
      pos,
      parent,
      host: host,
      hints: const <String, Object?>{'attach': 'attach'},
    );
    modeler.selection.select(attached);
    return attached;
  }

  /// Registers a custom [ModdlePackageDescriptor] at runtime so dynamic
  /// extension properties and serialization schemas become active immediately.
  void registerModdlePackage(ModdlePackageDescriptor pkg) {
    modeler.moddle.registerPackage(pkg);
    notifyListeners();
  }

  void alignSelected(AlignDirection direction) {
    final shapes = selectedElements
        .whereType<DiagramShape>()
        .where((s) => !s.isRoot && s is! DiagramLabel)
        .toList();
    if (shapes.length >= 2) {
      modeling.alignElements(shapes, direction);
    }
  }

  void distributeSelected(DistributeAxis axis) {
    final shapes = selectedElements
        .whereType<DiagramShape>()
        .where((s) => !s.isRoot && s is! DiagramLabel)
        .toList();
    if (shapes.length >= 3) {
      final groups = createDistributeGroups(shapes, axis);
      modeling.distributeElements(groups, axis);
    }
  }

  void undo() {
    if (canUndo) modeler.undo();
  }

  void redo() {
    if (canRedo) modeler.redo();
  }

  // ---- Status & Diff Visualization ----

  void markElement(String elementId, {required BpmnElementStatus status}) {
    clearElementStatus(elementId);
    _statuses[elementId] = status;
    modeler.canvas.addMarker(elementId, status.name);
    notifyListeners();
  }

  void clearElementStatus(String elementId) {
    final prev = _statuses.remove(elementId);
    if (prev != null) {
      modeler.canvas.removeMarker(elementId, prev.name);
      notifyListeners();
    }
  }

  void clearAllStatuses() {
    if (_statuses.isEmpty) return;
    for (final entry in _statuses.entries) {
      modeler.canvas.removeMarker(entry.key, entry.value.name);
    }
    _statuses.clear();
    notifyListeners();
  }

  BpmnElementStatus? statusOf(String elementId) => _statuses[elementId];

  final Set<String> _badgeIds = <String>{};

  void setBadge(
    String elementId,
    String label, {
    Color? backgroundColor,
    Color? foregroundColor,
    Alignment alignment = Alignment.topRight,
  }) {
    final id = 'badge::$elementId';
    _badgeIds.add(id);
    final bg = backgroundColor ?? theme.diagramTheme.selectionColor;
    final fg = foregroundColor ?? Colors.white;
    overlays.add(
      DiagramOverlayEntry(
        id: id,
        elementId: elementId,
        alignment: alignment,
        builder: (_, _) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  void removeBadge(String elementId) {
    final id = 'badge::$elementId';
    if (_badgeIds.remove(id)) {
      overlays.remove(id);
    }
  }

  void clearAllBadges() {
    if (_badgeIds.isEmpty) return;
    for (final id in List<String>.of(_badgeIds)) {
      overlays.remove(id);
    }
    _badgeIds.clear();
  }

  void applyExecutionState(
    Map<String, BpmnElementStatus> statuses, {
    Map<String, String> badges = const <String, String>{},
    Set<String> activeFlowIds = const <String>{},
    bool clearPrevious = true,
  }) {
    if (clearPrevious) {
      for (final entry in _statuses.entries) {
        modeler.canvas.removeMarker(entry.key, entry.value.name);
      }
      _statuses.clear();
      clearAllBadges();
    }
    for (final entry in statuses.entries) {
      _statuses[entry.key] = entry.value;
      modeler.canvas.addMarker(entry.key, entry.value.name);
    }
    for (final flowId in activeFlowIds) {
      _statuses[flowId] = BpmnElementStatus.active;
      modeler.canvas.addMarker(flowId, BpmnElementStatus.active.name);
    }
    for (final badge in badges.entries) {
      final st = statuses[badge.key];
      final bg = switch (st) {
        BpmnElementStatus.completed => const Color(0xFF16A34A),
        BpmnElementStatus.error => const Color(0xFFDC2626),
        BpmnElementStatus.warning => const Color(0xFFD97706),
        BpmnElementStatus.pending => const Color(0xFF64748B),
        BpmnElementStatus.skipped => const Color(0xFF94A3B8),
        _ => theme.diagramTheme.selectionColor,
      };
      setBadge(badge.key, badge.value, backgroundColor: bg);
    }
    notifyListeners();
  }

  void selectElement(String elementId) {
    final el = modeler.elementRegistry.get(elementId);
    if (el != null) {
      modeler.selection.select(el);
    }
  }

  void clearSelection() => modeler.selection.clear();

  void focusElement(String elementId, {double? zoom}) {
    final el = modeler.elementRegistry.get(elementId);
    if (el == null) return;
    modeler.selection.select(el);
    if (zoom != null) {
      viewport.setTransform(pan: viewport.pan, zoom: zoom);
    }
    viewport.scrollToElement(el);
  }

  BpmnDiffResult showDiff(String baselineXml) {
    clearDiff();
    final defs = modeler.definitions;
    if (defs == null) {
      throw StateError('Import a BPMN diagram before computing diff.');
    }
    final baselineDefs =
        modeler.moddle.fromXmlSync(baselineXml).rootElement as BpmnDefinitions;
    final result = const BpmnDiffer().diff(baselineDefs, defs);

    void addDiffMarker(String id, String marker) {
      if (modeler.elementRegistry.get(id) != null) {
        _diffMarkedIds.add(id);
        modeler.canvas.addMarker(id, marker);
      }
    }

    for (final id in result.added.keys) {
      addDiffMarker(id, 'diff-added');
    }
    for (final id in result.changed.keys) {
      addDiffMarker(id, 'diff-changed');
    }
    for (final id in result.layoutChanged.keys) {
      addDiffMarker(id, 'diff-layout');
    }
    notifyListeners();
    return result;
  }

  void clearDiff() {
    if (_diffMarkedIds.isEmpty) return;
    for (final id in _diffMarkedIds) {
      modeler.canvas.removeMarker(id, 'diff-added');
      modeler.canvas.removeMarker(id, 'diff-changed');
      modeler.canvas.removeMarker(id, 'diff-layout');
    }
    _diffMarkedIds.clear();
    notifyListeners();
  }

  // ---- Validation & Auto-Layout ----

  BpmnLintResult lint() {
    final defs = modeler.definitions;
    if (defs == null) {
      return BpmnLintResult(const <BpmnLintIssue>[]);
    }
    _lastLintResult = _effectiveLinter.lint(defs);
    notifyListeners();
    return _lastLintResult!;
  }

  Future<BpmnAutoLayoutResult> runAutoLayout({
    BpmnAutoLayoutOptions options = const BpmnAutoLayoutOptions(),
  }) async {
    final currentXml = saveXmlSync(format: false).xml;
    final res = const BpmnAutoLayout().layoutXml(
      currentXml,
      moddle: modeler.moddle,
      options: options,
    );
    importXmlSync(res.xml);
    return res;
  }

  // ---- Token Simulation ----

  static const List<Color> _simulationScopePalette = <Color>[
    Color(0xFF0EA5E9), // sky blue
    Color(0xFF8B5CF6), // violet
    Color(0xFFEC4899), // pink
    Color(0xFF14B8A6), // teal
    Color(0xFFF97316), // orange
    Color(0xFF6366F1), // indigo
  ];

  Map<String, int> get activeSimulationTokensByElement =>
      tokenSimulator.snapshot.tokenCountsByElement;

  Set<String> get triggerableSimulationElements =>
      tokenSimulator.snapshot.triggerableElementIds;

  Color simulationScopeColor(int colorIndex) {
    if (colorIndex == 0) return theme.simulationTokenColor;
    return _simulationScopePalette[colorIndex.abs() %
        _simulationScopePalette.length];
  }

  void toggleSimulation() {
    if (_isSimulating) {
      resetSimulation();
    } else {
      _isSimulating = true;
      _onSimulationSnapshot(tokenSimulator.snapshot);
      notifyListeners();
    }
  }

  void triggerSimulationStart(DiagramElement startEvent) {
    _isSimulating = true;
    tokenSimulator.triggerStart(startEvent);
    if (!tokenSimulator.isPaused) {
      tokenSimulator.runUntilIdle();
    }
    notifyListeners();
  }

  void pauseSimulation() {
    _isSimulating = true;
    tokenSimulator.pause();
    notifyListeners();
  }

  void resumeSimulation() {
    _isSimulating = true;
    tokenSimulator.resume();
    tokenSimulator.runUntilIdle();
    notifyListeners();
  }

  void stepSimulation() {
    _isSimulating = true;
    tokenSimulator.step(ignorePause: true);
    notifyListeners();
  }

  void toggleSimulationWaitAt(DiagramElement element) {
    final target = element is DiagramLabel
        ? (element.labelTarget ?? element)
        : element;
    final currentWait = tokenSimulator.getConfig(target)['wait'] == true;
    tokenSimulator.waitAtElement(target, !currentWait);
    notifyListeners();
  }

  void replaySimulationTo(int actionCount) {
    _isSimulating = true;
    tokenSimulator.replayTo(actionCount);
    _onSimulationSnapshot(tokenSimulator.snapshot);
    notifyListeners();
  }

  bool cycleGatewayChoice(DiagramElement gateway) {
    if (gateway is! DiagramShape || gateway.outgoing.length < 2) return false;
    final flows = gateway.outgoing
        .where((c) => isBpmn(c, 'bpmn:SequenceFlow'))
        .toList();
    if (flows.length < 2) return false;
    final nextIdx =
        ((_simGatewayChoiceIdx[gateway.id] ?? -1) + 1) % flows.length;
    _simGatewayChoiceIdx[gateway.id] = nextIdx;
    final chosen = flows[nextIdx];
    tokenSimulator.setGatewayChoice(gateway.id, chosen.id);
    modeler.canvas.addMarker(chosen.id, 'active');
    for (var i = 0; i < flows.length; i++) {
      if (i != nextIdx) {
        modeler.canvas.removeMarker(flows[i].id, 'active');
      }
    }
    notifyListeners();
    return true;
  }

  bool toggleInclusiveGatewayChoice(DiagramElement gateway, String flowId) {
    if (!isBpmn(gateway, 'bpmn:InclusiveGateway') || gateway is! DiagramShape) {
      return false;
    }
    final flows = gateway.outgoing
        .where((c) => isBpmn(c, 'bpmn:SequenceFlow'))
        .toList();
    if (flows.length < 2) return false;
    final raw = tokenSimulator.getConfig(gateway)['activeOutgoing'];
    final activeIds = <String>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is DiagramElement) {
          activeIds.add(item.id);
        } else if (item is String) {
          activeIds.add(item);
        }
      }
    } else {
      activeIds.addAll(flows.map((f) => f.id));
    }

    if (activeIds.contains(flowId)) {
      if (activeIds.length > 1) {
        activeIds.remove(flowId);
      }
    } else {
      activeIds.add(flowId);
    }

    tokenSimulator.setInclusiveGatewayChoices(gateway.id, activeIds);
    for (final f in flows) {
      if (activeIds.contains(f.id)) {
        modeler.canvas.addMarker(f.id, 'active');
      } else {
        modeler.canvas.removeMarker(f.id, 'active');
      }
    }
    notifyListeners();
    return true;
  }

  /// Handles tapping [element] during token simulation (triggering a start
  /// event or implicit start, signaling a paused wait state/boundary/message
  /// flow, or switching Exclusive/Inclusive gateway choices).
  bool handleSimulationTap(DiagramElement element) {
    if (!_isSimulating) return false;
    final target = element is DiagramLabel
        ? (element.labelTarget ?? element)
        : element;
    if ((isBpmn(target, 'bpmn:StartEvent') &&
            !isEventSubProcess(target.parent)) ||
        (simIsImplicitStartEvent(target) &&
            target.parent is DiagramContainer &&
            (target.parent as DiagramContainer).children
                .where(simIsStartEvent)
                .isEmpty)) {
      triggerSimulationStart(target);
      return true;
    }
    if (tokenSimulator.snapshot.activeElementIds.contains(target.id) ||
        tokenSimulator.snapshot.triggerableElementIds.contains(target.id) ||
        simIsMessageFlow(target)) {
      final signaled = tokenSimulator.signal(target);
      if (signaled) {
        if (!tokenSimulator.isPaused) {
          tokenSimulator.runUntilIdle();
        }
        notifyListeners();
        return true;
      }
    }
    if (isBpmn(target, 'bpmn:ExclusiveGateway')) {
      return cycleGatewayChoice(target);
    }
    if (target is DiagramConnection &&
        isBpmn(target, 'bpmn:SequenceFlow') &&
        target.source != null &&
        isBpmn(target.source, 'bpmn:InclusiveGateway')) {
      return toggleInclusiveGatewayChoice(target.source!, target.id);
    }
    return false;
  }

  void resetSimulation() {
    _clearSimulationOverlaysAndMarkers();
    _simGatewayChoiceIdx.clear();
    final sim = _tokenSimulator;
    if (sim == null) {
      if (_isSimulating) {
        _isSimulating = false;
        notifyListeners();
      }
      return;
    }
    for (final conn in modeler.elementRegistry.getAll()) {
      if (conn is DiagramConnection) {
        modeler.canvas.removeMarker(conn.id, 'active');
      }
    }
    sim.clearConfiguration();
    sim.reset();
    if (_isSimulating) {
      _isSimulating = false;
      notifyListeners();
    }
  }

  void _onSimulationSnapshot(BpmnSimulationSnapshot snap) {
    _clearSimulationOverlaysAndMarkers();
    if (!_isSimulating) return;

    for (final entry in snap.tokenCountsByElement.entries) {
      final elId = entry.key;
      final count = entry.value;
      if (count <= 0) continue;
      modeler.canvas.addMarker(elId, 'simulation-token');
      final badgeColor = simulationScopeColor(
        snap.primaryScopeColorByElement[elId] ?? 0,
      );
      final overlayId = 'sim_token_$elId';
      _simOverlayIds.add(overlayId);
      overlays.add(
        DiagramOverlayEntry(
          id: overlayId,
          elementId: elId,
          alignment: Alignment.topRight,
          offset: const Offset(-10, -10),
          builder: (_, _) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFFFFFF), width: 1.5),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Color(0xFFFFFFFF),
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      );
    }

    for (final elId in snap.triggerableElementIds) {
      if (snap.tokenCountsByElement.containsKey(elId)) continue;
      final el = modeler.elementRegistry.get(elId);
      if (el == null || !isBpmn(el, 'bpmn:BoundaryEvent')) continue;
      final overlayId = 'sim_trigger_$elId';
      _simOverlayIds.add(overlayId);
      overlays.add(
        DiagramOverlayEntry(
          id: overlayId,
          elementId: elId,
          alignment: Alignment.bottomLeft,
          offset: const Offset(-6, 6),
          builder: (_, _) => Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: theme.simulationTokenColor,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFFFFF), width: 1.5),
            ),
            child: const Icon(
              Icons.play_arrow,
              size: 9,
              color: Color(0xFFFFFFFF),
            ),
          ),
        ),
      );
    }
    notifyListeners();
  }

  void _clearSimulationOverlaysAndMarkers() {
    for (final overlayId in _simOverlayIds) {
      final elId = overlayId
          .replaceFirst('sim_token_', '')
          .replaceFirst('sim_trigger_', '');
      modeler.canvas.removeMarker(elId, 'simulation-token');
      overlays.remove(overlayId);
    }
    _simOverlayIds.clear();
  }

  // ---- Collapsed SubProcess Drilldown ----

  bool canDrillInto(DiagramElement element) {
    if (element is! DiagramShape) return false;
    final drillable =
        isBpmn(element, 'bpmn:SubProcess') ||
        isBpmn(element, 'bpmn:SubChoreography');
    if (!drillable || isExpanded(element)) {
      return false;
    }
    final targetId = getPlaneIdFromShape(element);
    return modeler.canvas.rootElements.any((r) => r.id == targetId);
  }

  void drillUp() {
    if (_breadcrumbs.length <= 1) return;
    drillToRoot(_breadcrumbs[_breadcrumbs.length - 2]);
  }

  void drillInto(DiagramShape subProcess) {
    final targetId = getPlaneIdFromShape(subProcess);
    final match = modeler.canvas.rootElements.cast<DiagramRoot?>().firstWhere(
      (r) => r?.id == targetId,
      orElse: () => null,
    );
    if (match == null) return;
    _breadcrumbs.add(match);
    modeler.canvas.setRootElement(match);
    modeler.selection.clear();
    viewport.zoomToFit();
    notifyListeners();
  }

  void drillToRoot(DiagramRoot root) {
    final idx = _breadcrumbs.indexOf(root);
    if (idx >= 0 && idx < _breadcrumbs.length - 1) {
      _breadcrumbs.removeRange(idx + 1, _breadcrumbs.length);
    } else if (idx == -1) {
      _breadcrumbs
        ..clear()
        ..add(root);
    }
    modeler.canvas.setRootElement(root);
    modeler.selection.clear();
    viewport.zoomToFit();
    notifyListeners();
  }

  // ---- Providers & Extensibility ----

  List<BpmnPaletteEntry> getPaletteEntries() {
    final entries = <BpmnPaletteEntry>[];
    for (final p in _paletteProviders) {
      entries.addAll(p.getEntries(this));
    }
    return entries;
  }

  List<BpmnContextPadEntry> getContextPadEntries(
    List<DiagramElement> elements,
  ) {
    final entries = <BpmnContextPadEntry>[];
    for (final p in _contextPadProviders) {
      entries.addAll(p.getEntries(this, elements));
    }
    return entries;
  }

  List<BpmnPropertyGroup> getPropertyGroups(DiagramElement element) {
    final groups = <BpmnPropertyGroup>[];
    for (final p in _propertiesProviders) {
      groups.addAll(p.getGroups(this, element));
    }
    return groups;
  }

  List<BpmnPropertyGroup> getMultiSelectionPropertyGroups(
    List<DiagramElement> elements,
  ) {
    final groups = <BpmnPropertyGroup>[];
    for (final p in _propertiesProviders) {
      groups.addAll(p.getMultiSelectionGroups(this, elements));
    }
    return groups;
  }

  void registerRenderer(DiagramElementRenderer renderer) {
    rendererRegistry.register(renderer);
    scene.rebuildScene();
  }

  /// Dynamically updates the active [BpmnThemeData] and refreshes the scene.
  void updateTheme(BpmnThemeData nextTheme, {bool notify = true}) {
    if (theme == nextTheme) return;
    theme = nextTheme;
    final idx = rendererRegistry.renderers.indexWhere(
      (r) => identical(r, _defaultRenderer),
    );
    _defaultRenderer = BpmnElementRenderer(bpmnTheme: nextTheme);
    rendererRegistry.replace(_defaultRenderer, atIndex: idx);
    scene.renderCache.clear();
    scene.rebuildScene();
    if (notify) {
      notifyListeners();
    }
  }

  void registerPaletteProvider(BpmnPaletteProvider provider) {
    _paletteProviders
      ..add(provider)
      ..sort((a, b) => b.priority.compareTo(a.priority));
    notifyListeners();
  }

  void registerContextPadProvider(BpmnContextPadProvider provider) {
    _contextPadProviders
      ..add(provider)
      ..sort((a, b) => b.priority.compareTo(a.priority));
    notifyListeners();
  }

  void registerPropertiesProvider(BpmnPropertiesProvider provider) {
    _propertiesProviders
      ..add(provider)
      ..sort((a, b) => b.priority.compareTo(a.priority));
    notifyListeners();
  }

  void registerLintRule(
    BpmnLintRule rule, {
    BpmnLintSeverity severity = BpmnLintSeverity.warning,
  }) {
    _customLintRules.add(rule);
    lintConfig = lintConfig.withOverrides(<String, BpmnLintSeverity>{
      rule.id: severity,
    });
    _linter = BpmnLinter(config: lintConfig, customRules: _customLintRules);
    notifyListeners();
  }

  // ---- Element Templates ----

  ElementTemplateLoadResult registerElementTemplatesJson(
    String jsonSource, {
    ElementTemplateDialect? defaultDialect,
  }) {
    final res = modeler.elementTemplates.registerJson(
      jsonSource,
      defaultDialect: defaultDialect,
    );
    notifyListeners();
    return res;
  }

  void registerElementTemplate(ElementTemplate template) {
    modeler.elementTemplates.register(template);
    notifyListeners();
  }

  void registerElementTemplateProvider(ElementTemplateProvider provider) {
    modeler.elementTemplates.registerProvider(provider);
    notifyListeners();
  }

  List<ElementTemplate> findApplicableTemplates(
    DiagramElement element, {
    bool includeDeprecated = false,
  }) {
    return modeler.elementTemplates.findApplicable(
      element,
      profile: profile == BpmnModdleProfile.standard ? null : profile,
      includeDeprecated: includeDeprecated,
    );
  }

  ElementTemplate? resolveAppliedTemplate(DiagramElement element) =>
      modeler.elementTemplates.resolveForElement(element);

  ElementTemplate? findTemplateUpgrade(DiagramElement element) =>
      modeler.elementTemplates.getUpgradeFor(element);

  DiagramShape applyElementTemplate(
    DiagramShape element,
    ElementTemplate template,
  ) {
    final applied = modeler.templateApplicator.applyTemplate(element, template);
    modeler.selection.select(applied);
    notifyListeners();
    return applied;
  }

  void updateElementTemplateProperty(
    DiagramElement element,
    ElementTemplate template,
    ElementTemplateProperty property,
    Object? value,
  ) {
    modeler.templateApplicator.updateProperty(
      element,
      template,
      property,
      value,
    );
    notifyListeners();
  }

  void unlinkElementTemplate(DiagramElement element) {
    modeler.templateApplicator.unlinkTemplate(element);
    notifyListeners();
  }

  void removeElementTemplate(
    DiagramElement element, {
    ElementTemplate? template,
  }) {
    modeler.templateApplicator.removeTemplate(element, template: template);
    notifyListeners();
  }

  DiagramShape upgradeElementTemplate(
    DiagramShape element,
    ElementTemplate newTemplate,
  ) {
    final upgraded = modeler.templateApplicator.upgradeTemplate(
      element,
      newTemplate,
    );
    modeler.selection.select(upgraded);
    notifyListeners();
    return upgraded;
  }

  static bool _canResizeShape(DiagramShape shape) {
    final bo = getBusinessObject(shape);
    if (bo == null) return false;
    return bo.instanceOf('bpmn:SubProcess') ||
        bo.instanceOf('bpmn:ChoreographyActivity') ||
        bo.instanceOf('bpmn:Participant') ||
        bo.instanceOf('bpmn:Lane') ||
        bo.instanceOf('bpmn:Group') ||
        bo.instanceOf('bpmn:TextAnnotation') ||
        bo.instanceOf('bpmn:DataStoreReference');
  }

  static bool _canMoveElement(DiagramElement el) => !el.isRoot;

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _tokenSimulator?.removeListener(_onSimulationSnapshot);
    for (final cancel in _subscriptions) {
      cancel();
    }
    _subscriptions.clear();
    _changesController.close();
    interaction.dispose();
    scene.dispose();
    viewport.dispose();
    overlays.dispose();
    modeler.dispose();
    super.dispose();
  }
}
