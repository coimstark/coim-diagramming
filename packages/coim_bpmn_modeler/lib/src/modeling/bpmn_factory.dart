import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

/// Factory for BPMN semantic and DI [ModdleElement]s with automatic prefixed
/// ID assignment (matching `bpmn-js/lib/features/modeling/BpmnFactory.js`).
class BpmnFactory {
  BpmnFactory(this.moddle);

  final BpmnModdle moddle;

  bool _needsId(ModdleElement element) {
    return isAnyBpmn(element, const <String>[
      'bpmn:RootElement',
      'bpmn:FlowElement',
      'bpmn:MessageFlow',
      'bpmn:DataAssociation',
      'bpmn:Artifact',
      'bpmn:Participant',
      'bpmn:Lane',
      'bpmn:LaneSet',
      'bpmn:Process',
      'bpmn:Collaboration',
      'bpmn:ChoreographyActivity',
      'bpmn:ConversationNode',
      'bpmn:ConversationLink',
      'bpmndi:BPMNShape',
      'bpmndi:BPMNEdge',
      'bpmndi:BPMNDiagram',
      'bpmndi:BPMNPlane',
      'bpmn:Property',
      'bpmn:CategoryValue',
    ]);
  }

  void ensureId(ModdleElement element) {
    final existingId = element.get('id');
    if (existingId is String && existingId.isNotEmpty) {
      moddle.ids.claim(existingId, element);
      return;
    }

    if (!_needsId(element)) return;

    final String prefix;
    if (element.instanceOf('bpmn:Activity')) {
      prefix = 'Activity_';
    } else if (element.instanceOf('bpmn:Event')) {
      prefix = 'Event_';
    } else if (element.instanceOf('bpmn:Gateway')) {
      prefix = 'Gateway_';
    } else if (isAnyBpmn(element, const <String>[
      'bpmn:SequenceFlow',
      'bpmn:MessageFlow',
    ])) {
      prefix = 'Flow_';
    } else {
      final colonIdx = element.moddleType.indexOf(':');
      final local = colonIdx == -1
          ? element.moddleType
          : element.moddleType.substring(colonIdx + 1);
      prefix = '${local}_';
    }

    element.set('id', moddle.ids.nextPrefixed(prefix, element));
  }

  T create<T extends ModdleElement>(
    String type, [
    Map<String, Object?>? attrs,
  ]) {
    final element = moddle.create<T>(type, attrs);
    ensureId(element);
    return element;
  }

  BpmndiBpmnLabel createDiLabel([Map<String, Object?>? attrs]) {
    return create<BpmndiBpmnLabel>('bpmndi:BPMNLabel', <String, Object?>{
      'bounds': createDiBounds(),
      ...?attrs,
    });
  }

  BpmndiBpmnShape createDiShape(
    ModdleElement semantic, [
    Map<String, Object?>? attrs,
  ]) {
    return create<BpmndiBpmnShape>('bpmndi:BPMNShape', <String, Object?>{
      'bpmnElement': semantic,
      'bounds': createDiBounds(),
      ...?attrs,
    });
  }

  DcBounds createDiBounds([DiagramRect? bounds]) {
    return create<DcBounds>(
      'dc:Bounds',
      bounds == null
          ? null
          : <String, Object?>{
              'x': bounds.x,
              'y': bounds.y,
              'width': bounds.width,
              'height': bounds.height,
            },
    );
  }

  DcPoint createDiWaypoint(DiagramPoint point) {
    return create<DcPoint>('dc:Point', <String, Object?>{
      'x': point.x,
      'y': point.y,
    });
  }

  List<DcPoint> createDiWaypoints(Iterable<DiagramPoint> waypoints) {
    return waypoints.map(createDiWaypoint).toList();
  }

  BpmndiBpmnEdge createDiEdge(
    ModdleElement semantic, [
    Map<String, Object?>? attrs,
  ]) {
    return create<BpmndiBpmnEdge>('bpmndi:BPMNEdge', <String, Object?>{
      'bpmnElement': semantic,
      'waypoint': <Object?>[],
      ...?attrs,
    });
  }

  BpmndiBpmnPlane createDiPlane(
    ModdleElement semantic, [
    Map<String, Object?>? attrs,
  ]) {
    return create<BpmndiBpmnPlane>('bpmndi:BPMNPlane', <String, Object?>{
      'bpmnElement': semantic,
      ...?attrs,
    });
  }
}
