import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'model_util.dart';

/// Suffix appended to a SubProcess ID to form its drilldown plane ID
/// (matching `bpmn-js/lib/util/DrilldownUtil.js`).
const String planeSuffix = '_plane';

/// Returns the drilldown plane ID for [id] (`<id>_plane`).
String toPlaneId(String id) => '$id$planeSuffix';

/// Returns the plane ID associated with [element] (`BPMNShape`, `DiagramShape`,
/// or BPMN `ModdleElement`).
String getPlaneIdFromShape(Object element) {
  final bo = getBusinessObject(element);
  final rawId =
      bo?.get('id') as String? ?? (element is DiagramElement ? element.id : '');
  return rawId.endsWith(planeSuffix) ? rawId : toPlaneId(rawId);
}

/// Returns the primary shape ID associated with a drilldown [plane] element.
String getShapeIdFromPlane(Object element) {
  final bo = getBusinessObject(element);
  final rawId =
      bo?.get('id') as String? ?? (element is DiagramElement ? element.id : '');
  return rawId.endsWith(planeSuffix)
      ? rawId.substring(0, rawId.length - planeSuffix.length)
      : rawId;
}

/// Returns `true` if [element] represents a secondary `bpmndi:BPMNPlane` root.
bool isPlane(Object? element) {
  final di = getDi(element);
  if (di != null && di.instanceOf('bpmndi:BPMNPlane')) {
    return true;
  }
  return element is DiagramRoot;
}
