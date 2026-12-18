import 'dart:math' as math;

import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:diagram_core/diagram_core.dart';

import 'model_util.dart';

const double defaultLabelWidth = 90.0;
const double defaultLabelHeight = 20.0;
const double flowLabelIndent = 15.0;

/// Returns `true` if [element] renders its label as a separate external
/// `DiagramLabel` shape (matching `bpmn-js/lib/util/LabelUtil.js`).
bool isLabelExternal(Object? element) {
  return isAnyBpmn(element, const <String>[
    'bpmn:Event',
    'bpmn:Gateway',
    'bpmn:DataStoreReference',
    'bpmn:DataObjectReference',
    'bpmn:DataInput',
    'bpmn:DataOutput',
    'bpmn:SequenceFlow',
    'bpmn:MessageFlow',
    'bpmn:ConversationNode',
    'bpmn:ConversationLink',
    'bpmn:Group',
  ]);
}

/// Returns `true` if [element] currently has an attached [DiagramLabel].
bool hasExternalLabel(DiagramElement element) => element.label != null;

/// Gets the text label of [element] (`TextAnnotation.text`,
/// `Group.categoryValueRef.value`, or `name`).
String getLabel(Object? element) {
  final bo = getBusinessObject(element);
  if (bo == null) return '';

  if (bo.instanceOf('bpmn:TextAnnotation')) {
    return (bo.get('text') as String?) ?? '';
  }

  if (bo.instanceOf('bpmn:Group')) {
    final catRef = bo.get('categoryValueRef');
    if (catRef is ModdleElement) {
      return (catRef.get('value') as String?) ?? '';
    }
    return '';
  }

  return (bo.get('name') as String?) ?? '';
}

/// Sets the semantic label text on [element].
void setLabel(Object? element, String? text) {
  final bo = getBusinessObject(element);
  if (bo == null) return;
  final normalized = (text == null || text.isEmpty) ? null : text;

  if (bo.instanceOf('bpmn:TextAnnotation')) {
    bo.set('text', normalized);
    return;
  }

  if (bo.instanceOf('bpmn:Group')) {
    final catRef = bo.get('categoryValueRef');
    if (catRef is ModdleElement) {
      catRef.set('value', normalized);
    }
    return;
  }

  bo.set('name', normalized);
}

/// Returns the midpoint of a connection's middle segment.
DiagramPoint getWaypointsMid(List<DiagramPoint> waypoints) {
  if (waypoints.isEmpty) return DiagramPoint.zero;
  if (waypoints.length == 1) return waypoints.first;
  final mid = waypoints.length / 2.0 - 1.0;
  final first = waypoints[mid.floor().clamp(0, waypoints.length - 1)];
  final second =
      waypoints[(mid + 0.01).ceil().clamp(0, waypoints.length - 1)];
  return DiagramPoint(
    first.x + (second.x - first.x) / 2.0,
    first.y + (second.y - first.y) / 2.0,
  );
}

/// Default midpoint for a flow label slightly offset from the flow segment.
DiagramPoint getFlowLabelPosition(List<DiagramPoint> waypoints) {
  if (waypoints.length < 2) return getWaypointsMid(waypoints);
  final mid = waypoints.length / 2.0 - 1.0;
  final first = waypoints[mid.floor().clamp(0, waypoints.length - 1)];
  final second =
      waypoints[(mid + 0.01).ceil().clamp(0, waypoints.length - 1)];

  final position = getWaypointsMid(waypoints);
  final dx = second.x - first.x;
  final dy = second.y - first.y;
  final angle = dx == 0 ? math.pi / 2 : math.atan(dy / dx);

  var x = position.x;
  var y = position.y;
  if (angle.abs() < math.pi / 2) {
    y -= flowLabelIndent;
  } else {
    x += flowLabelIndent;
  }
  return DiagramPoint(x, y);
}

/// Default external label center for [element] when DI label bounds are absent.
DiagramPoint getExternalLabelMid(DiagramElement element) {
  if (element is DiagramConnection) {
    return getFlowLabelPosition(element.waypoints);
  }
  final b = element.bounds;
  if (isBpmn(element, 'bpmn:Group')) {
    return DiagramPoint(
      b.left + b.width / 2,
      b.top + defaultLabelHeight / 2,
    );
  }
  return DiagramPoint(
    b.left + b.width / 2,
    b.bottom + defaultLabelHeight / 2,
  );
}

/// Computes external label [DiagramRect] from DI `label.bounds` or default
/// placement below/alongside [element].
DiagramRect getExternalLabelBounds(ModdleElement? di, DiagramElement element) {
  final diLabel = di?.get('label');
  if (diLabel is ModdleElement) {
    final bounds = diLabel.get('bounds');
    if (bounds is ModdleElement) {
      final bx = (bounds.get('x') as num?)?.toDouble();
      final by = (bounds.get('y') as num?)?.toDouble();
      final bw = (bounds.get('width') as num?)?.toDouble();
      final bh = (bounds.get('height') as num?)?.toDouble();
      if (bx != null && by != null && bw != null && bh != null && bw > 0) {
        return DiagramRect(bx, by, bw, bh);
      }
    }
  }

  final mid = getExternalLabelMid(element);
  return DiagramRect(
    (mid.x - defaultLabelWidth / 2).roundToDouble(),
    (mid.y - defaultLabelHeight / 2).roundToDouble(),
    defaultLabelWidth,
    defaultLabelHeight,
  );
}
