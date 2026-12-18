import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';

import 'di_util.dart';
import 'model_util.dart';

typedef BpmnDimensions = ({double width, double height});

const BpmnDimensions defaultTaskSize = (width: 100, height: 80);
const BpmnDimensions defaultGatewaySize = (width: 50, height: 50);
const BpmnDimensions defaultEventSize = (width: 36, height: 36);
const BpmnDimensions defaultSubProcessSize = (width: 350, height: 200);
const BpmnDimensions defaultCollapsedSubProcessSize = (width: 100, height: 80);
const BpmnDimensions defaultParticipantSize = (width: 600, height: 250);
const BpmnDimensions defaultVerticalParticipantSize = (width: 250, height: 600);
const BpmnDimensions defaultCollapsedParticipantSize = (width: 400, height: 60);
const BpmnDimensions defaultVerticalCollapsedParticipantSize = (
  width: 60,
  height: 400,
);
const BpmnDimensions defaultLaneSize = (width: 400, height: 100);
const BpmnDimensions defaultDataObjectReferenceSize = (width: 36, height: 50);
const BpmnDimensions defaultDataStoreReferenceSize = (width: 50, height: 50);
const BpmnDimensions defaultTextAnnotationSize = (width: 100, height: 40);
const BpmnDimensions defaultGroupSize = (width: 300, height: 300);
const BpmnDimensions defaultChoreographyTaskSize = (width: 150, height: 150);
const BpmnDimensions defaultExpandedSubChoreographySize = (
  width: 320,
  height: 240,
);
const BpmnDimensions defaultConversationNodeSize = (width: 36, height: 32);

/// Returns default BPMN shape dimensions matching
/// `bpmn-js/lib/util/ElementSizeUtil.js`.
BpmnDimensions getDefaultBpmnSize(Object element, [ModdleElement? di]) {
  final bo = getBusinessObject(element);
  if (bo == null) return defaultTaskSize;

  final resolvedDi = di ?? getDi(element);

  if (bo.instanceOf('bpmn:SubChoreography')) {
    return isExpanded(bo, resolvedDi)
        ? defaultExpandedSubChoreographySize
        : defaultChoreographyTaskSize;
  }

  if (bo.instanceOf('bpmn:ChoreographyActivity')) {
    return defaultChoreographyTaskSize;
  }

  if (bo.instanceOf('bpmn:ConversationNode')) {
    return defaultConversationNodeSize;
  }

  if (bo.instanceOf('bpmn:SubProcess')) {
    return isExpanded(bo, resolvedDi)
        ? defaultSubProcessSize
        : defaultCollapsedSubProcessSize;
  }

  if (bo.instanceOf('bpmn:Task')) {
    return defaultTaskSize;
  }

  if (bo.instanceOf('bpmn:Gateway')) {
    return defaultGatewaySize;
  }

  if (bo.instanceOf('bpmn:Event')) {
    return defaultEventSize;
  }

  if (bo.instanceOf('bpmn:Participant')) {
    final horizontal = isHorizontal(bo, resolvedDi);
    if (isExpanded(bo, resolvedDi)) {
      return horizontal
          ? defaultParticipantSize
          : defaultVerticalParticipantSize;
    }
    return horizontal
        ? defaultCollapsedParticipantSize
        : defaultVerticalCollapsedParticipantSize;
  }

  if (bo.instanceOf('bpmn:Lane')) {
    return defaultLaneSize;
  }

  if (bo.instanceOf('bpmn:DataObjectReference') ||
      bo.instanceOf('bpmn:DataInput') ||
      bo.instanceOf('bpmn:DataOutput')) {
    return defaultDataObjectReferenceSize;
  }

  if (bo.instanceOf('bpmn:DataStoreReference')) {
    return defaultDataStoreReferenceSize;
  }

  if (bo.instanceOf('bpmn:TextAnnotation')) {
    return defaultTextAnnotationSize;
  }

  if (bo.instanceOf('bpmn:Group')) {
    return defaultGroupSize;
  }

  return defaultTaskSize;
}
