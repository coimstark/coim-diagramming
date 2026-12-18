import 'dart:collection';

import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:diagram_core/diagram_core.dart';

import '../util/choreography_util.dart';
import '../util/model_util.dart';

/// Callback handler invoked by [BpmnTreeWalker] as it visits BPMN semantics
/// paired with DI elements.
abstract interface class BpmnWalkHandler {
  DiagramRoot root(
    ModdleElement semantic,
    ModdleElement di,
    BpmndiBpmnDiagram diagram,
  );

  DiagramElement? element(
    ModdleElement semantic,
    ModdleElement di,
    DiagramElement? parentContext,
  );

  void error(String message, {Object? element, Object? error});
}

/// Walks a [BpmnDefinitions] semantic tree paired with a `bpmndi:BPMNDiagram`
/// in exact topological order (ports `bpmn-js/lib/import/BpmnTreeWalker.js`).
class BpmnTreeWalker {
  BpmnTreeWalker(this.handler);

  final BpmnWalkHandler handler;

  final Map<String, ModdleElement> _handledElements = <String, ModdleElement>{};
  final Queue<void Function()> _deferred = Queue<void Function()>();
  final Map<String, ModdleElement> _diMap = <String, ModdleElement>{};
  final Set<String> _visitedIds = <String>{};

  void _markHandled(ModdleElement el) {
    final id = el.get('id') as String?;
    if (id != null) _handledElements[id] = el;
  }

  bool _isHandled(ModdleElement el) {
    final id = el.get('id') as String?;
    return id != null && _handledElements.containsKey(id);
  }

  void _registerDi(ModdleElement? di) {
    if (di == null) return;
    if (isChoreographyBandDi(di)) return;
    final bpmnElement = di.get('bpmnElement');
    if (bpmnElement is ModdleElement) {
      final id = bpmnElement.get('id') as String?;
      if (id == null) return;
      if (_diMap.containsKey(id)) {
        handler.error(
          'multiple DI elements defined for ${bpmnElementToString(bpmnElement)}',
          element: bpmnElement,
        );
      } else {
        _diMap[id] = di;
      }
    } else {
      handler.error(
        'no bpmnElement referenced in ${bpmnElementToString(di)}',
        element: di,
      );
    }
  }

  BpmnBaseElement? _findDisplayCandidate(BpmnDefinitions definitions) {
    for (final e in definitions.rootElements) {
      if (e.instanceOf('bpmn:Process') ||
          e.instanceOf('bpmn:Collaboration')) {
        return e;
      }
    }
    return null;
  }

  DiagramRoot _visitRoot(
    ModdleElement semantic,
    ModdleElement plane,
    BpmndiBpmnDiagram diagram,
  ) {
    return handler.root(semantic, plane, diagram);
  }

  DiagramElement? _visitIfDi(
    ModdleElement element,
    DiagramElement? ctx,
  ) {
    final id = element.get('id') as String?;
    final di = id != null ? _diMap[id] : null;
    try {
      DiagramElement? drawn;
      if (di != null) {
        if (id != null && !_visitedIds.add(id)) {
          throw StateError('already rendered ${bpmnElementToString(element)}');
        }
        drawn = handler.element(element, di, ctx);
      }
      _markHandled(element);
      return drawn;
    } catch (err) {
      handler.error(
        err.toString(),
        element: element,
        error: err,
      );
      return null;
    }
  }

  /// Walks [definitions] for the specified [diagram] (or the first diagram).
  void handleDefinitions(
    BpmnDefinitions definitions, {
    BpmndiBpmnDiagram? diagram,
  }) {
    _handledElements.clear();
    _deferred.clear();
    _diMap.clear();
    _visitedIds.clear();

    final diagrams = definitions.diagrams;
    if (diagram != null && !diagrams.contains(diagram)) {
      throw StateError('diagram not part of <bpmn:Definitions />');
    }

    final targetDiagram =
        diagram ?? (diagrams.isNotEmpty ? diagrams.first : null);
    if (targetDiagram == null) {
      throw StateError('no diagram to display');
    }

    final plane = targetDiagram.plane;
    if (plane == null) {
      throw StateError('no plane for ${bpmnElementToString(targetDiagram)}');
    }

    _registerDi(plane);
    for (final planeEl in plane.planeElement) {
      _registerDi(planeEl);
    }

    var rootElement = plane.bpmnElement;
    if (rootElement == null) {
      rootElement = _findDisplayCandidate(definitions);
      if (rootElement == null) {
        throw StateError('no process or collaboration to display');
      }
      handler.error(
        'correcting missing bpmnElement on ${bpmnElementToString(plane)} '
        'to ${bpmnElementToString(rootElement)}',
      );
      plane.bpmnElement = rootElement;
      _registerDi(plane);
    }

    final rootCtx = _visitRoot(rootElement, plane, targetDiagram);

    if (rootElement.instanceOf('bpmn:Choreography') ||
        rootElement.instanceOf('bpmn:SubChoreography')) {
      _handleChoreography(rootElement, rootCtx);
    } else if (rootElement.instanceOf('bpmn:Process') ||
        rootElement.instanceOf('bpmn:SubProcess')) {
      _handleProcess(rootElement, rootCtx);
    } else if (rootElement.instanceOf('bpmn:Collaboration')) {
      _handleCollaboration(rootElement, rootCtx);
      _handleUnhandledProcesses(definitions.rootElements, rootCtx);
    } else {
      throw StateError(
        'unsupported bpmnElement for ${bpmnElementToString(plane)}: '
        '${bpmnElementToString(rootElement)}',
      );
    }

    while (_deferred.isNotEmpty) {
      _deferred.removeFirst()();
    }
  }

  void _handleCollaboration(ModdleElement collaboration, DiagramElement? ctx) {
    final participants =
        collaboration.get('participants') as List<Object?>? ?? const [];
    for (final p in participants) {
      if (p is ModdleElement) {
        _handleParticipant(p, ctx);
      }
    }

    final conversations =
        collaboration.get('conversations') as List<Object?>? ?? const [];
    for (final c in conversations) {
      if (c is ModdleElement) {
        _handleConversationNode(c, ctx);
      }
    }

    _deferred.addLast(() {
      final msgFlows =
          collaboration.get('messageFlows') as List<Object?>? ?? const [];
      for (final mf in msgFlows) {
        if (mf is ModdleElement) _visitIfDi(mf, ctx);
      }
      final convLinks =
          collaboration.get('conversationLinks') as List<Object?>? ?? const [];
      for (final cl in convLinks) {
        if (cl is ModdleElement) _visitIfDi(cl, ctx);
      }
    });

    final artifacts =
        collaboration.get('artifacts') as List<Object?>? ?? const [];
    _handleArtifacts(artifacts, ctx);
  }

  void _handleConversationNode(ModdleElement node, DiagramElement? ctx) {
    final childCtx = _visitIfDi(node, ctx);
    if (node.instanceOf('bpmn:SubConversation')) {
      final subCtx = childCtx ?? ctx;
      final nested = node.get('conversationNodes') as List<Object?>? ?? const [];
      for (final c in nested) {
        if (c is ModdleElement) _handleConversationNode(c, subCtx);
      }
    }
  }

  void _handleChoreography(ModdleElement choreography, DiagramElement? ctx) {
    _handleFlowElementsContainer(choreography, ctx);
    final artifacts =
        choreography.get('artifacts') as List<Object?>? ?? const [];
    _handleArtifacts(artifacts, ctx);
    _markHandled(choreography);
  }

  void _handleParticipant(ModdleElement participant, DiagramElement? ctx) {
    final newCtx = _visitIfDi(participant, ctx);
    final process = participant.get('processRef');
    if (process is ModdleElement) {
      _handleProcess(process, newCtx ?? ctx);
    }
  }

  void _handleUnhandledProcesses(
    List<ModdleElement> rootElements,
    DiagramElement? ctx,
  ) {
    for (final e in rootElements) {
      if (!_isHandled(e) && e.instanceOf('bpmn:Process')) {
        final laneSets = e.get('laneSets') as List<Object?>?;
        if (laneSets != null && laneSets.isNotEmpty) {
          _handleProcess(e, ctx);
        }
      }
    }
  }

  void _handleProcess(ModdleElement process, DiagramElement? ctx) {
    _handleFlowElementsContainer(process, ctx);
    final ioSpec = process.get('ioSpecification');
    if (ioSpec is ModdleElement) {
      _handleIoSpecification(ioSpec, ctx);
    }
    final artifacts = process.get('artifacts') as List<Object?>? ?? const [];
    _handleArtifacts(artifacts, ctx);
    _markHandled(process);
  }

  void _handleFlowElementsContainer(
    ModdleElement container,
    DiagramElement? ctx,
  ) {
    final flowElements =
        container.get('flowElements') as List<Object?>? ?? const [];
    _handleFlowElements(flowElements, ctx);

    final laneSets = container.get('laneSets') as List<Object?>? ?? const [];
    for (final ls in laneSets) {
      if (ls is ModdleElement) _handleLaneSet(ls, ctx);
    }
  }

  void _handleFlowElements(List<Object?> flowElements, DiagramElement? ctx) {
    for (final item in flowElements) {
      if (item is! ModdleElement) continue;
      if (item.instanceOf('bpmn:SequenceFlow')) {
        _deferred.addLast(() => _visitIfDi(item, ctx));
      } else if (item.instanceOf('bpmn:BoundaryEvent')) {
        _deferred.addFirst(() => _handleFlowNode(item, ctx));
      } else if (item.instanceOf('bpmn:FlowNode')) {
        _handleFlowNode(item, ctx);
      } else if (item.instanceOf('bpmn:DataObject')) {
        // DataObject is non-visual; drawn via DataObjectReference.
      } else if (item.instanceOf('bpmn:DataStoreReference') ||
          item.instanceOf('bpmn:DataObjectReference')) {
        _visitIfDi(item, ctx);
      } else {
        handler.error(
          'unrecognized flowElement ${bpmnElementToString(item)} '
          'in context ${bpmnElementToString(ctx)}',
          element: item,
        );
      }
    }
  }

  void _handleFlowNode(ModdleElement flowNode, DiagramElement? ctx) {
    final childCtx = _visitIfDi(flowNode, ctx);

    if (flowNode.instanceOf('bpmn:SubProcess') ||
        flowNode.instanceOf('bpmn:SubChoreography')) {
      final subCtx = childCtx ?? ctx;
      _handleFlowElementsContainer(flowNode, subCtx);
      final subArtifacts =
          flowNode.get('artifacts') as List<Object?>? ?? const [];
      _handleArtifacts(subArtifacts, subCtx);
    }

    if (flowNode.instanceOf('bpmn:Activity')) {
      final ioSpec = flowNode.get('ioSpecification');
      if (ioSpec is ModdleElement) {
        _handleIoSpecification(ioSpec, ctx);
      }
    }

    _deferred.addLast(() {
      final inputs =
          flowNode.get('dataInputAssociations') as List<Object?>? ?? const [];
      for (final assoc in inputs) {
        if (assoc is ModdleElement) _visitIfDi(assoc, ctx);
      }
      final outputs =
          flowNode.get('dataOutputAssociations') as List<Object?>? ?? const [];
      for (final assoc in outputs) {
        if (assoc is ModdleElement) _visitIfDi(assoc, ctx);
      }
    });
  }

  void _handleIoSpecification(ModdleElement ioSpec, DiagramElement? ctx) {
    final inputs = ioSpec.get('dataInputs') as List<Object?>? ?? const [];
    for (final di in inputs) {
      if (di is ModdleElement) _visitIfDi(di, ctx);
    }
    final outputs = ioSpec.get('dataOutputs') as List<Object?>? ?? const [];
    for (final doEl in outputs) {
      if (doEl is ModdleElement) _visitIfDi(doEl, ctx);
    }
  }

  void _handleLaneSet(ModdleElement laneSet, DiagramElement? ctx) {
    final lanes = laneSet.get('lanes') as List<Object?>? ?? const [];
    for (final lane in lanes) {
      if (lane is ModdleElement) _handleLane(lane, ctx);
    }
  }

  void _handleLane(ModdleElement lane, DiagramElement? ctx) {
    _deferred.addLast(() {
      final newCtx = _visitIfDi(lane, ctx);
      final childLaneSet = lane.get('childLaneSet');
      if (childLaneSet is ModdleElement) {
        _handleLaneSet(childLaneSet, newCtx ?? ctx);
      }
      _wireFlowNodeRefs(lane);
    });
  }

  void _wireFlowNodeRefs(ModdleElement lane) {
    final refs = lane.get('flowNodeRef') as List<Object?>? ?? const [];
    for (final flowNode in refs) {
      if (flowNode is ModdleElement) {
        final lanes = flowNode.get('lanes');
        if (lanes is List<Object?> && !lanes.contains(lane)) {
          lanes.add(lane);
        }
      }
    }
  }

  void _handleArtifacts(List<Object?> artifacts, DiagramElement? ctx) {
    for (final e in artifacts) {
      if (e is! ModdleElement) continue;
      if (e.instanceOf('bpmn:Association')) {
        _deferred.addLast(() => _visitIfDi(e, ctx));
      } else {
        _visitIfDi(e, ctx);
      }
    }
  }
}
