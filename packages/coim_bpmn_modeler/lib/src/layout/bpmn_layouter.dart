import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

const double _attachOrientationPadding = -10.0;
const double _boundaryToHostThreshold = 40.0;

final class _LayoutProfile {
  const _LayoutProfile({
    required this.defaultLayouts,
    required this.fromGateway,
    required this.toGateway,
    required this.loopFromTop,
    required this.loopFromRight,
    required this.loopFromLeft,
    required this.loopFromBottom,
    required this.boundaryLoopAlternateHorizontalSide,
    required this.boundaryLoopAlternateVerticalSide,
    required this.boundaryLoopDefault,
    required this.messageFlow,
    required this.subProcess,
    required this.isHorizontal,
  });

  final List<String> defaultLayouts;
  final List<String> fromGateway;
  final List<String> toGateway;
  final List<String> loopFromTop;
  final List<String> loopFromRight;
  final List<String> loopFromLeft;
  final List<String> loopFromBottom;
  final String boundaryLoopAlternateHorizontalSide;
  final String boundaryLoopAlternateVerticalSide;
  final String boundaryLoopDefault;
  final List<String> messageFlow;
  final List<String> subProcess;
  final bool isHorizontal;
}

const _LayoutProfile _preferredLayoutsHorizontal = _LayoutProfile(
  defaultLayouts: <String>['h:h'],
  fromGateway: <String>['v:h'],
  toGateway: <String>['h:v'],
  loopFromTop: <String>['t:r'],
  loopFromRight: <String>['r:b'],
  loopFromLeft: <String>['l:t'],
  loopFromBottom: <String>['b:l'],
  boundaryLoopAlternateHorizontalSide: 'b',
  boundaryLoopAlternateVerticalSide: 'l',
  boundaryLoopDefault: 'v',
  messageFlow: <String>['straight', 'v:v'],
  subProcess: <String>['straight', 'h:h'],
  isHorizontal: true,
);

const _LayoutProfile _preferredLayoutsVertical = _LayoutProfile(
  defaultLayouts: <String>['v:v'],
  fromGateway: <String>['h:v'],
  toGateway: <String>['v:h'],
  loopFromTop: <String>['t:l'],
  loopFromRight: <String>['r:t'],
  loopFromLeft: <String>['l:b'],
  loopFromBottom: <String>['b:r'],
  boundaryLoopAlternateHorizontalSide: 't',
  boundaryLoopAlternateVerticalSide: 'r',
  boundaryLoopDefault: 'h',
  messageFlow: <String>['straight', 'h:h'],
  subProcess: <String>['straight', 'v:v'],
  isHorizontal: false,
);

const Map<String, String> _oppositeOrientationMapping = <String, String>{
  'top': 'bottom',
  'top-right': 'bottom-left',
  'top-left': 'bottom-right',
  'right': 'left',
  'bottom': 'top',
  'bottom-right': 'top-left',
  'bottom-left': 'top-right',
  'left': 'right',
};

const Map<String, String> _orientationDirectionMapping = <String, String>{
  'top': 't',
  'right': 'r',
  'bottom': 'b',
  'left': 'l',
};

/// Determines whether the modeling direction around [element] is horizontal
/// (true for processes and horizontal pools/lanes; false for vertical pools).
bool isDirectionHorizontal(
  DiagramElement element, [
  ElementRegistry? elementRegistry,
]) {
  if (getBpmnParentByType(element, 'bpmn:Process') != null) {
    return true;
  }

  const laneTypes = <String>['bpmn:Participant', 'bpmn:Lane'];
  final firstParent = element.parent;
  DiagramElement? current = firstParent is DiagramShape ? firstParent : null;
  while (current != null) {
    if (isAnyBpmn(current, laneTypes)) {
      return isHorizontal(current);
    }
    final nextParent = current.parent;
    current = nextParent is DiagramShape ? nextParent : null;
  }

  if (isAnyBpmn(element, laneTypes)) {
    return isHorizontal(element);
  }

  if (elementRegistry == null) return true;

  var process = getBusinessObject(element);
  while (process != null) {
    if (process.instanceOf('bpmn:Process')) break;
    process = process.moddleParent;
  }
  if (process == null) return true;

  for (final shape in elementRegistry.getAll()) {
    final bo = getBusinessObject(shape);
    if (bo != null && identical(bo.get('processRef'), process)) {
      return isHorizontal(shape);
    }
  }
  return true;
}

/// BPMN-specific Manhattan connection layouter matching
/// `bpmn-js/lib/features/modeling/BpmnLayouter.js`.
class BpmnLayouter extends BaseLayouter {
  BpmnLayouter(this.elementRegistry);

  final ElementRegistry elementRegistry;

  @override
  List<DiagramPoint> layoutConnection(
    DiagramConnection connection, {
    DiagramElement? source,
    DiagramElement? target,
    DiagramPoint? connectionStart,
    DiagramPoint? connectionEnd,
    List<DiagramPoint>? waypoints,
    List<String> preferredLayouts = const <String>[],
    String? preserveDocking,
  }) {
    final src = source ?? connection.source;
    final tgt = target ?? connection.target;
    if (src == null || tgt == null) {
      return List<DiagramPoint>.of(waypoints ?? connection.waypoints);
    }

    final existingWaypoints = waypoints ?? connection.waypoints;
    final start =
        connectionStart ??
        _getConnectionDocking(
          existingWaypoints.isNotEmpty ? existingWaypoints.first : null,
          src,
        );
    final end =
        connectionEnd ??
        _getConnectionDocking(
          existingWaypoints.isNotEmpty ? existingWaypoints.last : null,
          tgt,
        );

    if (isBpmn(connection, 'bpmn:Association') ||
        isBpmn(connection, 'bpmn:DataAssociation')) {
      if (existingWaypoints.isNotEmpty &&
          !_isCompensationAssociation(src, tgt)) {
        final middle = existingWaypoints.length > 2
            ? existingWaypoints.sublist(1, existingWaypoints.length - 1)
            : const <DiagramPoint>[];
        return <DiagramPoint>[start, ...middle, end];
      }
      if (!_isCompensationAssociation(src, tgt)) {
        return <DiagramPoint>[start, end];
      }
    }

    final profile = isDirectionHorizontal(src, elementRegistry)
        ? _preferredLayoutsHorizontal
        : _preferredLayoutsVertical;

    List<String>? resolvedLayouts = preferredLayouts.isNotEmpty
        ? preferredLayouts
        : null;
    String? resolvedPreserveDocking = preserveDocking;

    if (resolvedLayouts == null) {
      if (isBpmn(connection, 'bpmn:MessageFlow')) {
        resolvedLayouts = profile.messageFlow;
        resolvedPreserveDocking ??= _getMessageFlowPreserveDocking(src, tgt);
      } else if (isBpmn(connection, 'bpmn:SequenceFlow') ||
          _isCompensationAssociation(src, tgt)) {
        if (identical(src, tgt)) {
          resolvedLayouts = _getLoopPreferredLayout(src, connection, profile);
        } else if (isBpmn(src, 'bpmn:BoundaryEvent')) {
          resolvedLayouts = _getBoundaryEventPreferredLayouts(
            src,
            tgt,
            end,
            profile,
          );
        } else if (_isExpandedSubProcess(src) || _isExpandedSubProcess(tgt)) {
          resolvedLayouts = profile.subProcess;
          resolvedPreserveDocking ??= _getSubProcessPreserveDocking(src);
        } else if (isBpmn(src, 'bpmn:Gateway')) {
          resolvedLayouts = profile.fromGateway;
        } else if (isBpmn(tgt, 'bpmn:Gateway')) {
          resolvedLayouts = profile.toGateway;
        } else {
          resolvedLayouts = profile.defaultLayouts;
        }
      }
    }

    if (resolvedLayouts != null) {
      final repaired = repairConnection(
        src.bounds,
        tgt.bounds,
        start: start,
        end: end,
        waypoints: existingWaypoints,
        preferredLayouts: resolvedLayouts,
        preserveDocking: resolvedPreserveDocking,
        connectionStart: connectionStart != null,
        connectionEnd: connectionEnd != null,
      );
      return withoutRedundantPoints(repaired);
    }

    return <DiagramPoint>[start, end];
  }

  static DiagramPoint _getConnectionDocking(
    DiagramPoint? point,
    DiagramElement shape,
  ) => point != null ? (point.original ?? point) : shape.mid;

  static bool _isCompensationAssociation(
    DiagramElement source,
    DiagramElement target,
  ) =>
      isBpmn(target, 'bpmn:Activity') &&
      isBpmn(source, 'bpmn:BoundaryEvent') &&
      getBusinessObject(target)?.get('isForCompensation') == true;

  static bool _isExpandedSubProcess(DiagramElement element) =>
      isBpmn(element, 'bpmn:SubProcess') && isExpanded(element);

  static String? _getMessageFlowPreserveDocking(
    DiagramElement source,
    DiagramElement target,
  ) {
    if (isBpmn(target, 'bpmn:Participant')) return 'source';
    if (isBpmn(source, 'bpmn:Participant')) return 'target';
    if (_isExpandedSubProcess(target)) return 'source';
    if (_isExpandedSubProcess(source)) return 'target';
    if (isBpmn(target, 'bpmn:Event')) return 'target';
    if (isBpmn(source, 'bpmn:Event')) return 'source';
    return null;
  }

  static String _getSubProcessPreserveDocking(DiagramElement source) =>
      _isExpandedSubProcess(source) ? 'target' : 'source';

  static List<String> _getLoopPreferredLayout(
    DiagramElement source,
    DiagramConnection connection,
    _LayoutProfile profile,
  ) {
    final waypoints = connection.waypoints;
    if (waypoints.isEmpty) return profile.loopFromBottom;
    final first = waypoints.first;
    final orientation = getOrientation(
      DiagramRect(first.x, first.y, 0, 0),
      source.bounds,
    );
    return switch (orientation) {
      RelativeOrientation.top => profile.loopFromTop,
      RelativeOrientation.right => profile.loopFromRight,
      RelativeOrientation.left => profile.loopFromLeft,
      _ => profile.loopFromBottom,
    };
  }

  static List<String> _getBoundaryEventPreferredLayouts(
    DiagramElement source,
    DiagramElement target,
    DiagramPoint end,
    _LayoutProfile profile,
  ) {
    final sourceMid = source.mid;
    final targetMid = target.mid;
    final host = source is DiagramShape ? source.host : null;
    final attachOrientation = host != null
        ? getOrientation(
            sourceMidRect(sourceMid),
            host.bounds,
            paddingX: _attachOrientationPadding,
            paddingY: _attachOrientationPadding,
          ).label
        : RelativeOrientation.intersect.label;

    final isLoop = identical(host, target);
    final attachedToSide =
        attachOrientation == 'top' ||
        attachOrientation == 'right' ||
        attachOrientation == 'bottom' ||
        attachOrientation == 'left';

    final targetOrientation = getOrientation(
      sourceMidRect(targetMid),
      sourceMidRect(sourceMid),
      paddingX: source.bounds.width / 2 + target.bounds.width / 2,
      paddingY: source.bounds.height / 2 + target.bounds.height / 2,
    ).label;

    if (isLoop) {
      return _getBoundaryEventLoopLayout(
        attachOrientation,
        attachedToSide,
        source,
        target,
        end,
        profile,
      );
    }

    final sourceLayout = _getBoundaryEventSourceLayout(
      attachOrientation,
      targetOrientation,
      attachedToSide,
      profile.isHorizontal,
    );
    final targetLayout = _getBoundaryEventTargetLayout(
      attachOrientation,
      targetOrientation,
      attachedToSide,
      profile.isHorizontal,
    );
    return <String>['$sourceLayout:$targetLayout'];
  }

  static DiagramRect sourceMidRect(DiagramPoint p) =>
      DiagramRect(p.x, p.y, 0, 0);

  static List<String> _getBoundaryEventLoopLayout(
    String attachOrientation,
    bool attachedToSide,
    DiagramElement source,
    DiagramElement target,
    DiagramPoint end,
    _LayoutProfile profile,
  ) {
    final orientation = attachedToSide
        ? attachOrientation
        : (profile.isHorizontal
                  ? _getVerticalOrientation(attachOrientation)
                  : _getHorizontalOrientation(attachOrientation)) ??
              attachOrientation;
    final sourceLayout = _orientationDirectionMapping[orientation] ?? 'b';
    final String targetLayout;

    if (attachedToSide) {
      if (orientation == 'right' || orientation == 'left') {
        targetLayout = _shouldConnectToSameSide('y', source, target, end)
            ? 'h'
            : profile.boundaryLoopAlternateHorizontalSide;
      } else {
        targetLayout = _shouldConnectToSameSide('x', source, target, end)
            ? 'v'
            : profile.boundaryLoopAlternateVerticalSide;
      }
    } else {
      targetLayout = profile.boundaryLoopDefault;
    }

    return <String>['$sourceLayout:$targetLayout'];
  }

  static bool _shouldConnectToSameSide(
    String axis,
    DiagramElement source,
    DiagramElement target,
    DiagramPoint end,
  ) {
    final targetBounds = target.bounds;
    final sourceMid = source.mid;
    final endVal = axis == 'x' ? end.x : end.y;
    final targetStart = axis == 'x' ? targetBounds.x : targetBounds.y;
    final targetEnd = axis == 'x' ? targetBounds.right : targetBounds.bottom;
    final sourceVal = axis == 'x' ? sourceMid.x : sourceMid.y;

    return !((endVal - targetStart).abs() < _boundaryToHostThreshold ||
        (endVal - targetEnd).abs() < _boundaryToHostThreshold ||
        (endVal - sourceVal).abs() < _boundaryToHostThreshold);
  }

  static String? _getHorizontalOrientation(String orientation) {
    if (orientation.contains('right')) return 'right';
    if (orientation.contains('left')) return 'left';
    return null;
  }

  static String? _getVerticalOrientation(String orientation) {
    if (orientation.contains('top')) return 'top';
    if (orientation.contains('bottom')) return 'bottom';
    return null;
  }

  static bool _isOppositeHorizontal(String a, String b) {
    final h = _getHorizontalOrientation(a);
    final opp = _oppositeOrientationMapping[h];
    return opp != null && b.contains(opp);
  }

  static bool _isOppositeVertical(String a, String b) {
    final v = _getVerticalOrientation(a);
    final opp = _oppositeOrientationMapping[v];
    return opp != null && b.contains(opp);
  }

  static String _getBoundaryEventSourceLayout(
    String attachOrientation,
    String targetOrientation,
    bool attachedToSide,
    bool isHorizontal,
  ) {
    if (attachedToSide) {
      return _orientationDirectionMapping[attachOrientation] ?? 'b';
    }

    final vAttach = _getVerticalOrientation(attachOrientation);
    final hAttach = _getHorizontalOrientation(attachOrientation);
    final vTarget = _getVerticalOrientation(targetOrientation);
    final hTarget = _getHorizontalOrientation(targetOrientation);

    if (isHorizontal) {
      if (vAttach == vTarget ||
          (hAttach != null &&
              _oppositeOrientationMapping[hAttach] == hTarget)) {
        return _orientationDirectionMapping[vAttach] ?? 'b';
      }
    } else {
      if (hAttach == hTarget ||
          (vAttach != null &&
              _oppositeOrientationMapping[vAttach] == vTarget)) {
        return _orientationDirectionMapping[hAttach] ?? 'r';
      }
    }

    return _orientationDirectionMapping[isHorizontal ? hAttach : vAttach] ??
        'r';
  }

  static String _getBoundaryEventTargetLayout(
    String attachOrientation,
    String targetOrientation,
    bool attachedToSide,
    bool isHorizontal,
  ) {
    if (attachedToSide) {
      if (attachOrientation == 'right' || attachOrientation == 'left') {
        if (_isOppositeHorizontal(attachOrientation, targetOrientation) ||
            attachOrientation == targetOrientation) {
          return 'h';
        }
        return 'v';
      } else {
        if (_isOppositeVertical(attachOrientation, targetOrientation) ||
            attachOrientation == targetOrientation) {
          return 'v';
        }
        return 'h';
      }
    }

    final vAttach = _getVerticalOrientation(attachOrientation);
    final hAttach = _getHorizontalOrientation(attachOrientation);
    final vTarget = _getVerticalOrientation(targetOrientation);
    final hTarget = _getHorizontalOrientation(targetOrientation);

    if (vTarget != null && hTarget == null) return 'v';
    if (hTarget != null && vTarget == null) return 'h';

    if (isHorizontal) {
      return vAttach == vTarget ? 'h' : 'v';
    }
    return hAttach == hTarget ? 'v' : 'h';
  }
}
