import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import 'copy_paste/bpmn_copy_paste.dart';
import 'layout/bpmn_layouter.dart';
import 'modeling/bpmn_behaviors.dart';
import 'modeling/bpmn_element_factory.dart';
import 'modeling/bpmn_factory.dart';
import 'modeling/bpmn_modeling.dart';
import 'modeling/bpmn_ordering_provider.dart';
import 'modeling/bpmn_updater.dart';
import 'replace/bpmn_replace.dart';
import 'replace/moddle_copy.dart';
import 'rules/bpmn_rules.dart';
import 'templates/element_template_applicator.dart';
import 'templates/element_template_registry.dart';
import 'util/bpmn_outline_resolver.dart';

/// Supported vendor extension profiles are re-exported from `coim_bpmn_viewer_core`.

/// Exports the active diagram plane of [modeler] as SVG.
extension BpmnModelerSvgExport on BpmnSvgExporter {
  String export(
    HeadlessBpmnModeler modeler, {
    BpmnSvgExportOptions options = const BpmnSvgExportOptions(),
  }) => exportCanvas(modeler.canvas, options: options);
}

/// Default empty BPMN 2.0 diagram matching `bpmn-js` `Modeler.createDiagram()`.
const String defaultInitialBpmnXml =
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<bpmn:definitions xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
    'xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" '
    'xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" '
    'xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" '
    'targetNamespace="http://bpmn.io/schema/bpmn" '
    'id="Definitions_1">'
    '<bpmn:process id="Process_1" isExecutable="false">'
    '<bpmn:startEvent id="StartEvent_1"/>'
    '</bpmn:process>'
    '<bpmndi:BPMNDiagram id="BPMNDiagram_1">'
    '<bpmndi:BPMNPlane id="BPMNPlane_1" bpmnElement="Process_1">'
    '<bpmndi:BPMNShape id="_BPMNShape_StartEvent_2" bpmnElement="StartEvent_1">'
    '<dc:Bounds height="36.0" width="36.0" x="173.0" y="102.0"/>'
    '</bpmndi:BPMNShape>'
    '</bpmndi:BPMNPlane>'
    '</bpmndi:BPMNDiagram>'
    '</bpmn:definitions>';

/// Default empty BPMN 2.0.2 Choreography diagram (`bpmn:Choreography` root
/// with an initial `StartEvent` and `ChoreographyTask` with two participant bands).
const String defaultInitialChoreographyXml =
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<bpmn:definitions xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
    'xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" '
    'xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" '
    'xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" '
    'xmlns:di="http://www.omg.org/spec/DD/20100524/DI" '
    'targetNamespace="http://bpmn.io/schema/bpmn" '
    'id="Definitions_Choreography_1">'
    '<bpmn:choreography id="Choreography_1" name="Main Choreography">'
    '<bpmn:participant id="Participant_Initiator" name="Customer"/>'
    '<bpmn:participant id="Participant_Responder" name="Supplier"/>'
    '<bpmn:startEvent id="StartEvent_1"/>'
    '<bpmn:choreographyTask id="ChoreographyTask_1" name="Request Quote" '
    'initiatingParticipantRef="Participant_Initiator">'
    '<bpmn:incoming>Flow_Chor_1</bpmn:incoming>'
    '<bpmn:participantRef>Participant_Initiator</bpmn:participantRef>'
    '<bpmn:participantRef>Participant_Responder</bpmn:participantRef>'
    '</bpmn:choreographyTask>'
    '<bpmn:sequenceFlow id="Flow_Chor_1" sourceRef="StartEvent_1" targetRef="ChoreographyTask_1"/>'
    '</bpmn:choreography>'
    '<bpmndi:BPMNDiagram id="BPMNDiagram_Choreography_1">'
    '<bpmndi:BPMNPlane id="BPMNPlane_Choreography_1" bpmnElement="Choreography_1">'
    '<bpmndi:BPMNShape id="StartEvent_1_di" bpmnElement="StartEvent_1">'
    '<dc:Bounds x="120.0" y="157.0" width="36.0" height="36.0"/>'
    '</bpmndi:BPMNShape>'
    '<bpmndi:BPMNShape id="ChoreographyTask_1_di" bpmnElement="ChoreographyTask_1">'
    '<dc:Bounds x="220.0" y="100.0" width="150.0" height="150.0"/>'
    '</bpmndi:BPMNShape>'
    '<bpmndi:BPMNShape id="Band_Initiator_di" bpmnElement="Participant_Initiator" '
    'isHorizontal="true" isMessageVisible="true" '
    'participantBandKind="top_initiating" choreographyActivityShape="ChoreographyTask_1_di">'
    '<dc:Bounds x="220.0" y="100.0" width="150.0" height="20.0"/>'
    '</bpmndi:BPMNShape>'
    '<bpmndi:BPMNShape id="Band_Responder_di" bpmnElement="Participant_Responder" '
    'isHorizontal="true" isMessageVisible="false" '
    'participantBandKind="bottom_non_initiating" choreographyActivityShape="ChoreographyTask_1_di">'
    '<dc:Bounds x="220.0" y="230.0" width="150.0" height="20.0"/>'
    '</bpmndi:BPMNShape>'
    '<bpmndi:BPMNEdge id="Flow_Chor_1_di" bpmnElement="Flow_Chor_1">'
    '<di:waypoint x="156.0" y="175.0"/>'
    '<di:waypoint x="220.0" y="175.0"/>'
    '</bpmndi:BPMNEdge>'
    '</bpmndi:BPMNPlane>'
    '</bpmndi:BPMNDiagram>'
    '</bpmn:definitions>';

/// Default empty BPMN 2.0.2 Conversation diagram (`bpmn:GlobalConversation` root
/// with two Participants connected to a central `bpmn:Conversation`).
const String defaultInitialConversationXml =
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<bpmn:definitions xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
    'xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" '
    'xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" '
    'xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" '
    'xmlns:di="http://www.omg.org/spec/DD/20100524/DI" '
    'targetNamespace="http://bpmn.io/schema/bpmn" '
    'id="Definitions_Conversation_1">'
    '<bpmn:globalConversation id="GlobalConversation_1" name="Main Conversation">'
    '<bpmn:participant id="Participant_Conv_1" name="Buyer"/>'
    '<bpmn:participant id="Participant_Conv_2" name="Seller"/>'
    '<bpmn:conversation id="Conversation_1" name="Order Negotiation"/>'
    '<bpmn:conversationLink id="ConversationLink_1" sourceRef="Participant_Conv_1" targetRef="Conversation_1"/>'
    '<bpmn:conversationLink id="ConversationLink_2" sourceRef="Conversation_1" targetRef="Participant_Conv_2"/>'
    '</bpmn:globalConversation>'
    '<bpmndi:BPMNDiagram id="BPMNDiagram_Conversation_1">'
    '<bpmndi:BPMNPlane id="BPMNPlane_Conversation_1" bpmnElement="GlobalConversation_1">'
    '<bpmndi:BPMNShape id="Participant_Conv_1_di" bpmnElement="Participant_Conv_1" isHorizontal="true">'
    '<dc:Bounds x="100.0" y="80.0" width="420.0" height="60.0"/>'
    '</bpmndi:BPMNShape>'
    '<bpmndi:BPMNShape id="Conversation_1_di" bpmnElement="Conversation_1">'
    '<dc:Bounds x="292.0" y="200.0" width="36.0" height="32.0"/>'
    '</bpmndi:BPMNShape>'
    '<bpmndi:BPMNShape id="Participant_Conv_2_di" bpmnElement="Participant_Conv_2" isHorizontal="true">'
    '<dc:Bounds x="100.0" y="290.0" width="420.0" height="60.0"/>'
    '</bpmndi:BPMNShape>'
    '<bpmndi:BPMNEdge id="ConversationLink_1_di" bpmnElement="ConversationLink_1">'
    '<di:waypoint x="310.0" y="140.0"/>'
    '<di:waypoint x="310.0" y="200.0"/>'
    '</bpmndi:BPMNEdge>'
    '<bpmndi:BPMNEdge id="ConversationLink_2_di" bpmnElement="ConversationLink_2">'
    '<di:waypoint x="310.0" y="232.0"/>'
    '<di:waypoint x="310.0" y="290.0"/>'
    '</bpmndi:BPMNEdge>'
    '</bpmndi:BPMNPlane>'
    '</bpmndi:BPMNDiagram>'
    '</bpmn:definitions>';

/// Pure-Dart headless BPMN 2.0.2 modeling engine (zero Flutter/DOM dependencies).
///
/// Mirrors `bpmn-js-headless` with synchronized semantic (`bpmn_moddle`),
/// diagram graph (`diagram_core`), layout (`BpmnLayouter`), rules (`BpmnRules`),
/// ordering, copy/paste, behaviors, element replacement (`BpmnReplace`), SVG
/// export, multi-plane navigation, and undo/redo (`CommandStack`).
class HeadlessBpmnModeler {
  HeadlessBpmnModeler({
    BpmnModdleProfile profile = BpmnModdleProfile.standard,
    List<ModdlePackageDescriptor> additionalPackages =
        const <ModdlePackageDescriptor>[],
    List<DiagramModule> modules = const <DiagramModule>[],
    int maxHistoryLength = 500,
    BpmnModdle? moddleInstance,
  }) {
    moddle =
        moddleInstance ??
        switch (profile) {
          BpmnModdleProfile.standard => BpmnModdle(
            additionalPackages: additionalPackages,
          ),
          BpmnModdleProfile.camunda7 => BpmnModdle.withCamunda(
            additionalPackages: additionalPackages,
          ),
          BpmnModdleProfile.zeebe => BpmnModdle.withZeebe(
            additionalPackages: additionalPackages,
          ),
        };

    bpmnFactory = BpmnFactory(moddle);
    elementFactory = BpmnElementFactory(bpmnFactory);
    final connectionDocking = GeometricConnectionDocking(
      outlineResolver: resolveBpmnShapeOutline,
    );

    diagram = Diagram(
      maxHistoryLength: maxHistoryLength,
      elementFactory: elementFactory,
      layouterFactory: BpmnLayouter.new,
      connectionDocking: connectionDocking,
      modelingFactory:
          ({
            required eventBus,
            required elementFactory,
            required commandStack,
            required canvas,
            required elementRegistry,
            required rules,
            required layouter,
          }) {
            bpmnRules = BpmnRules(eventBus);
            bpmnUpdater = BpmnUpdater(
              eventBus: eventBus,
              bpmnFactory: bpmnFactory,
              connectionDocking: connectionDocking,
            );
            return BpmnModeling(
              eventBus: eventBus,
              elementFactory: elementFactory as BpmnElementFactory,
              commandStack: commandStack,
              canvas: canvas,
              elementRegistry: elementRegistry,
              rules: rules,
              layouter: layouter,
              bpmnFactory: bpmnFactory,
              moddle: moddle,
              bpmnRules: bpmnRules,
              bpmnUpdater: bpmnUpdater,
            );
          },
      modules: <DiagramModule>[_BpmnCoreModule(this), ...modules],
    );

    importer = BpmnImporter(
      eventBus: diagram.eventBus,
      canvas: diagram.canvas,
      elementFactory: elementFactory,
      elementRegistry: diagram.elementRegistry,
      moddle: moddle,
    );
    elementTemplates = ElementTemplateRegistry();
    templateApplicator = ElementTemplateApplicator(this, elementTemplates);
    diagram.services
      ..register<ElementTemplateRegistry>(elementTemplates)
      ..register<ElementTemplateApplicator>(templateApplicator);
  }

  late final BpmnModdle moddle;
  late final BpmnFactory bpmnFactory;
  late final BpmnElementFactory elementFactory;
  late final Diagram diagram;
  late final BpmnRules bpmnRules;
  late final BpmnUpdater bpmnUpdater;
  late final ModdleCopy moddleCopy;
  late final BpmnReplace bpmnReplace;
  late final BpmnCopyPaste bpmnCopyPaste;
  late final BpmnOrderingProvider orderingProvider;
  late final BpmnImporter importer;
  late final ElementTemplateRegistry elementTemplates;
  late final ElementTemplateApplicator templateApplicator;

  BpmnDefinitions? _definitions;

  /// Currently loaded BPMN 2.0 `bpmn:Definitions` root, or `null` before import.
  BpmnDefinitions? get definitions => _definitions;

  /// All `bpmndi:BPMNDiagram` instances declared in the loaded document.
  List<BpmndiBpmnDiagram> get diagrams =>
      _definitions?.diagrams ?? const <BpmndiBpmnDiagram>[];

  /// Currently active diagram plane (`DiagramRoot`) on the canvas.
  DiagramRoot? get activePlane => canvas.rootElement;

  EventBus get eventBus => diagram.eventBus;
  DiagramCanvas get canvas => diagram.canvas;
  ElementRegistry get elementRegistry => diagram.elementRegistry;
  CommandStack get commandStack => diagram.commandStack;
  Rules get rules => diagram.rules;
  Selection get selection => diagram.selection;
  BpmnModeling get modeling => diagram.modeling as BpmnModeling;
  AutoPlace get autoPlace => diagram.autoPlace;
  AutoResize get autoResize => diagram.autoResize;
  CopyPaste get copyPaste => diagram.copyPaste;
  DiagramSearch get search => diagram.search;
  DiagramServices get services => diagram.services;

  bool get canUndo => commandStack.canUndo;
  bool get canRedo => commandStack.canRedo;
  bool get isDisposed => diagram.isDisposed;

  void _ensureNotDisposed() {
    if (isDisposed) {
      throw StateError('HeadlessBpmnModeler has been disposed');
    }
  }

  /// Creates a fresh empty BPMN 2.0 diagram with an initial `StartEvent`.
  BpmnImportResult createDiagram() {
    _ensureNotDisposed();
    return importXmlSync(defaultInitialBpmnXml);
  }

  /// Creates a fresh BPMN 2.0.2 Choreography diagram (`bpmn:Choreography`).
  BpmnImportResult createChoreographyDiagram() {
    _ensureNotDisposed();
    return importXmlSync(defaultInitialChoreographyXml);
  }

  /// Creates a fresh BPMN 2.0.2 Conversation diagram (`bpmn:GlobalConversation`).
  BpmnImportResult createConversationDiagram() {
    _ensureNotDisposed();
    return importXmlSync(defaultInitialConversationXml);
  }

  /// Imports [xml] asynchronously and builds all semantic and DI diagram elements.
  Future<BpmnImportResult> importXml(
    String xml, {
    String? diagramId,
    bool lax = true,
    XmlSecurityOptions security = const XmlSecurityOptions(),
  }) async {
    return importXmlSync(
      xml,
      diagramId: diagramId,
      lax: lax,
      security: security,
    );
  }

  /// Imports [xml] synchronously and builds all semantic and DI diagram elements.
  BpmnImportResult importXmlSync(
    String xml, {
    String? diagramId,
    bool lax = true,
    XmlSecurityOptions security = const XmlSecurityOptions(),
  }) {
    _ensureNotDisposed();
    eventBus.fire('import.parse.start', <String, Object?>{'xml': xml});
    final parseResult = moddle.fromXmlSync(xml, lax: lax, security: security);
    final defs = parseResult.rootElement;
    if (defs is! BpmnDefinitions) {
      throw StateError(
        'Expected bpmn:Definitions root element, got ${defs.moddleType}',
      );
    }

    eventBus.fire('import.parse.complete', <String, Object?>{
      'definitions': defs,
      'warnings': parseResult.warnings,
    });

    BpmndiBpmnDiagram? targetDiagram;
    if (diagramId != null) {
      targetDiagram = defs.diagrams.cast<BpmndiBpmnDiagram?>().firstWhere(
        (d) => d?.id == diagramId,
        orElse: () => null,
      );
    }

    return importDefinitions(
      defs,
      diagram: targetDiagram,
      parseWarnings: parseResult.warnings,
    );
  }

  /// Imports an already-parsed [BpmnDefinitions] document.
  BpmnImportResult importDefinitions(
    BpmnDefinitions defs, {
    BpmndiBpmnDiagram? diagram,
    List<BpmnXmlDiagnostic> parseWarnings = const <BpmnXmlDiagnostic>[],
  }) {
    _ensureNotDisposed();
    commandStack.clear();
    _definitions = defs;
    return importer.importDefinitions(
      defs,
      diagram: diagram,
      parseWarnings: parseWarnings,
    );
  }

  /// Activates [diagram]'s plane on the canvas if already imported, or re-imports
  /// it from the active [definitions].
  void openDiagram(BpmndiBpmnDiagram diagram) {
    _ensureNotDisposed();
    final planeDi = diagram.plane;
    if (planeDi != null) {
      for (final root in canvas.rootElements) {
        if (identical(root.di, planeDi)) {
          selection.clear();
          canvas.setRootElement(root);
          return;
        }
      }
    }
    final defs = _definitions;
    if (defs == null) {
      throw StateError('No definitions imported in HeadlessBpmnModeler');
    }
    importDefinitions(defs, diagram: diagram);
  }

  /// Opens the diagram matching [diagramId] from the active [definitions].
  void openDiagramById(String diagramId) {
    _ensureNotDisposed();
    final match = diagrams.cast<BpmndiBpmnDiagram?>().firstWhere(
      (d) => d?.id == diagramId,
      orElse: () => null,
    );
    if (match == null) {
      throw ArgumentError.value(
        diagramId,
        'diagramId',
        'No diagram with ID "$diagramId" found',
      );
    }
    openDiagram(match);
  }

  /// Switches the active canvas plane to a root matching [planeOrShapeId] or
  /// `<planeOrShapeId>_plane` (for collapsed SubProcess drilldown).
  bool switchToPlane(String planeOrShapeId) {
    _ensureNotDisposed();
    final planeId = toPlaneId(planeOrShapeId);
    for (final root in canvas.rootElements) {
      if (root.id == planeOrShapeId || root.id == planeId) {
        selection.clear();
        canvas.setRootElement(root);
        return true;
      }
    }
    return false;
  }

  /// Drills up from a SubProcess plane root back to its parent diagram root.
  bool drillUp() {
    _ensureNotDisposed();
    final current = canvas.rootElement;
    if (current == null || !current.id.endsWith(planeSuffix)) {
      return false;
    }
    final shapeId = getShapeIdFromPlane(current);
    final shape = elementRegistry.get(shapeId);
    final parentRoot = shape != null ? canvas.findRoot(shape) : null;
    if (parentRoot != null) {
      selection.clear();
      canvas.setRootElement(parentRoot);
      return true;
    }
    if (canvas.rootElements.isNotEmpty &&
        !identical(canvas.rootElements.first, current)) {
      selection.clear();
      canvas.setRootElement(canvas.rootElements.first);
      return true;
    }
    return false;
  }

  /// Serializes the active [definitions] tree back to BPMN 2.0.2 XML.
  Future<BpmnSerializeResult> saveXml({bool format = false}) async =>
      saveXmlSync(format: format);

  /// Synchronously serializes the active [definitions] tree to BPMN 2.0.2 XML.
  BpmnSerializeResult saveXmlSync({bool format = false}) {
    _ensureNotDisposed();
    final defs = _definitions;
    if (defs == null) {
      throw StateError('No definitions imported in HeadlessBpmnModeler');
    }
    eventBus.fire('saveXML.start', <String, Object?>{'definitions': defs});
    final result = moddle.toXmlSync(defs, format: format);
    eventBus.fire('saveXML.serialized', <String, Object?>{
      'xml': result.xml,
      'definitions': defs,
    });
    return result;
  }

  /// Exports the currently active diagram plane as a standalone SVG document.
  String saveSvg({
    BpmnSvgExportOptions options = const BpmnSvgExportOptions(),
  }) {
    _ensureNotDisposed();
    return const BpmnSvgExporter().exportCanvas(canvas, options: options);
  }

  /// Copies the currently selected elements onto [copyPaste].
  List<CopyDescriptor> copySelected() {
    _ensureNotDisposed();
    return copyPaste.copy(selection.selectedElements);
  }

  /// Copies and deletes the currently selected elements.
  List<CopyDescriptor> cutSelected() {
    _ensureNotDisposed();
    return copyPaste.cut(selection.selectedElements);
  }

  /// Pastes clipboard contents centered at [position] inside [parent].
  List<DiagramElement> paste({
    DiagramContainer? parent,
    DiagramPoint? position,
  }) {
    _ensureNotDisposed();
    final targetParent = parent ?? canvas.rootElement;
    if (targetParent == null) return const <DiagramElement>[];
    final targetPos = position ?? canvas.viewbox().visibleRect.mid;
    return copyPaste.paste(parent: targetParent, position: targetPos);
  }

  /// Duplicates the currently selected elements with [offset].
  List<DiagramElement> duplicateSelected({
    DiagramPoint offset = const DiagramPoint(30, 30),
  }) {
    _ensureNotDisposed();
    final targetParent = canvas.rootElement;
    if (targetParent == null) return const <DiagramElement>[];
    return copyPaste.duplicate(
      selection.selectedElements,
      parent: targetParent,
      offset: offset,
    );
  }

  /// Undoes the last executed command.
  void undo() {
    _ensureNotDisposed();
    commandStack.undo();
  }

  /// Redoes the last undone command.
  void redo() {
    _ensureNotDisposed();
    commandStack.redo();
  }

  /// Clears diagram elements and command stack while keeping the modeler alive.
  void clear() {
    if (isDisposed) return;
    _definitions = null;
    moddle.ids.clear();
    selection.clear();
    diagram.clear();
  }

  /// Disposes the underlying [Diagram] and unclaims tracked IDs (idempotent).
  void dispose() {
    if (isDisposed) return;
    _definitions = null;
    moddle.ids.clear();
    diagram.dispose();
  }
}

final class _BpmnCoreModule implements DiagramModule {
  _BpmnCoreModule(this.modeler);

  final HeadlessBpmnModeler modeler;

  @override
  void register(DiagramServices services) {
    final diagram = services.get<Diagram>();
    modeler.moddleCopy = ModdleCopy(
      eventBus: diagram.eventBus,
      bpmnFactory: modeler.bpmnFactory,
      moddle: modeler.moddle,
    );
    modeler.bpmnReplace = BpmnReplace(
      eventBus: diagram.eventBus,
      bpmnFactory: modeler.bpmnFactory,
      elementFactory: modeler.elementFactory,
      moddleCopy: modeler.moddleCopy,
      modeling: diagram.modeling,
      rules: modeler.bpmnRules,
    );
    modeler.orderingProvider = BpmnOrderingProvider(
      eventBus: diagram.eventBus,
      canvas: diagram.canvas,
    );
    modeler.bpmnCopyPaste = BpmnCopyPaste(
      eventBus: diagram.eventBus,
      bpmnFactory: modeler.bpmnFactory,
      moddleCopy: modeler.moddleCopy,
      moddle: modeler.moddle,
      elementRegistry: diagram.elementRegistry,
      getDefinitions: () => modeler.definitions,
    );
    diagram.copyPaste.businessObjectSnapshotter =
        modeler.bpmnCopyPaste.snapshot;
    diagram.copyPaste.businessObjectCloner = modeler.bpmnCopyPaste.clone;
    (diagram.modeling as BpmnModeling).bpmnReplace = modeler.bpmnReplace;

    services
      ..register<HeadlessBpmnModeler>(modeler)
      ..register<BpmnModdle>(modeler.moddle)
      ..register<BpmnFactory>(modeler.bpmnFactory)
      ..register<BpmnElementFactory>(modeler.elementFactory)
      ..register<BpmnRules>(modeler.bpmnRules)
      ..register<BpmnUpdater>(modeler.bpmnUpdater)
      ..register<BpmnModeling>(diagram.modeling as BpmnModeling)
      ..register<ModdleCopy>(modeler.moddleCopy)
      ..register<BpmnReplace>(modeler.bpmnReplace)
      ..register<BpmnCopyPaste>(modeler.bpmnCopyPaste)
      ..register<BpmnOrderingProvider>(modeler.orderingProvider);
  }

  @override
  void initialize(DiagramServices services) {
    final diagram = services.get<Diagram>();
    diagram.autoResize.provider = BpmnAutoResizeProvider();
    registerBpmnBehaviors(
      eventBus: diagram.eventBus,
      canvas: diagram.canvas,
      elementRegistry: diagram.elementRegistry,
      bpmnFactory: modeler.bpmnFactory,
      elementFactory: modeler.elementFactory,
      rules: modeler.bpmnRules,
      modeling: diagram.modeling as BpmnModeling,
      bpmnReplace: modeler.bpmnReplace,
      moddle: modeler.moddle,
      getDefinitions: () => modeler.definitions,
    );
  }
}
