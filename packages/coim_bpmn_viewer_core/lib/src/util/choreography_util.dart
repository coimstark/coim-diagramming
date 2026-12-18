import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'model_util.dart';

/// Standard BPMN 2.0 height of a non-multi-instance Choreography Participant band.
const double choreographyBandHeight = 20.0;

/// Standard BPMN 2.0 height of a multi-instance Choreography Participant band
/// (reserves vertical space for the `|||` marker at bottom center).
const double choreographyMultiInstanceBandHeight = 28.0;

/// Resolved visual & semantic data for a Choreography Participant Band rendered
/// at the top or bottom of a `bpmn:ChoreographyActivity`.
final class ChoreographyBandSpec {
  const ChoreographyBandSpec({
    required this.participant,
    required this.name,
    required this.bandKind,
    required this.isInitiating,
    required this.isMessageVisible,
    required this.isMultiInstance,
    required this.bounds,
    this.bandDi,
  });

  final ModdleElement? participant;
  final ModdleElement? bandDi;
  final String name;
  final String bandKind;
  final bool isInitiating;
  final bool isMessageVisible;
  final bool isMultiInstance;
  final DiagramRect bounds;
}

/// Returns `true` if [element] is a BPMN 2.0 `ChoreographyTask`,
/// `SubChoreography`, or `CallChoreography`.
bool isChoreographyActivity(Object? element) =>
    isBpmn(element, 'bpmn:ChoreographyActivity');

/// Returns `true` if [element] is a BPMN 2.0 `Conversation`, `SubConversation`,
/// or `CallConversation`.
bool isConversationNode(Object? element) =>
    isBpmn(element, 'bpmn:ConversationNode');

/// Returns `true` if [di] is a `bpmndi:BPMNShape` representing a Choreography
/// Participant Band rather than a standalone pool shape.
bool isChoreographyBandDi(ModdleElement? di) {
  if (di == null || !di.instanceOf('bpmndi:BPMNShape')) return false;
  return di.get('choreographyActivityShape') != null ||
      di.get('participantBandKind') != null;
}

/// Returns `true` if [kind] denotes an initiating participant band.
bool isInitiatingBandKind(String? kind) =>
    kind == 'top_initiating' ||
    kind == 'middle_initiating' ||
    kind == 'bottom_initiating';

/// Returns `true` if [kind] denotes a top band.
bool isTopBandKind(String? kind) =>
    kind == 'top_initiating' || kind == 'top_non_initiating';

/// Returns `true` if [kind] denotes a bottom band.
bool isBottomBandKind(String? kind) =>
    kind == 'bottom_initiating' || kind == 'bottom_non_initiating';

int _bandOrderWeight(String? kind) {
  if (isTopBandKind(kind)) return 0;
  if (isBottomBandKind(kind)) return 2;
  return 1;
}

/// Returns all `bpmndi:BPMNShape` band shapes belonging to [activityElement]'s
/// `bpmndi:BPMNShape`, sorted top -> middle -> bottom.
List<ModdleElement> getChoreographyBandDis(Object? activityElement) {
  final activityDi = getDi(activityElement);
  if (activityDi == null || !activityDi.instanceOf('bpmndi:BPMNShape')) {
    return const <ModdleElement>[];
  }
  final plane = activityDi.moddleParent;
  if (plane == null) return const <ModdleElement>[];
  final planeElements = plane.get('planeElement') as List<Object?>? ?? const [];
  final activityDiId = activityDi.get('id');

  final bands = <ModdleElement>[];
  for (final item in planeElements) {
    if (item is! ModdleElement || !item.instanceOf('bpmndi:BPMNShape')) {
      continue;
    }
    final ref = item.get('choreographyActivityShape');
    if (ref is ModdleElement &&
        (identical(ref, activityDi) ||
            (activityDiId != null && ref.get('id') == activityDiId))) {
      bands.add(item);
    }
  }

  bands.sort((a, b) {
    final ka = a.get('participantBandKind') as String?;
    final kb = b.get('participantBandKind') as String?;
    final w = _bandOrderWeight(ka).compareTo(_bandOrderWeight(kb));
    if (w != 0) return w;
    final ay = ((a.get('bounds') as ModdleElement?)?.get('y') as num? ?? 0)
        .toDouble();
    final by = ((b.get('bounds') as ModdleElement?)?.get('y') as num? ?? 0)
        .toDouble();
    return ay.compareTo(by);
  });
  return bands;
}

bool _isParticipantMultiInstance(ModdleElement? participant) =>
    participant?.get('participantMultiplicity') != null;

double _bandHeightForParticipant(ModdleElement? participant) =>
    _isParticipantMultiInstance(participant)
    ? choreographyMultiInstanceBandHeight
    : choreographyBandHeight;

/// Resolves ordered top & bottom [ChoreographyBandSpec]s for [activity].
/// Uses explicit BPMNDI participant band shapes when present, or synthesizes
/// default top/bottom bands from `participantRef` & `initiatingParticipantRef`.
({List<ChoreographyBandSpec> topBands, List<ChoreographyBandSpec> bottomBands})
resolveChoreographyBands(DiagramShape activity) {
  final bo = getBusinessObject(activity);
  if (bo == null) {
    return (
      topBands: const <ChoreographyBandSpec>[],
      bottomBands: const <ChoreographyBandSpec>[],
    );
  }

  final initiating = bo.get('initiatingParticipantRef') as ModdleElement?;
  final bandDis = getChoreographyBandDis(activity);

  if (bandDis.isNotEmpty) {
    final rawEntries =
        <
          ({
            ModdleElement bandDi,
            ModdleElement? participant,
            String bandKind,
            bool isInitiating,
            bool isMessageVisible,
            bool isMultiInstance,
          })
        >[];

    for (var i = 0; i < bandDis.length; i++) {
      final bDi = bandDis[i];
      final participant = bDi.get('bpmnElement') as ModdleElement?;
      final kind =
          (bDi.get('participantBandKind') as String?) ??
          (i == 0
              ? 'top_initiating'
              : (i == bandDis.length - 1
                    ? 'bottom_non_initiating'
                    : 'middle_non_initiating'));
      final isInit = initiating != null && participant != null
          ? identical(participant, initiating) ||
                participant.get('id') == initiating.get('id')
          : isInitiatingBandKind(kind);
      rawEntries.add((
        bandDi: bDi,
        participant: participant,
        bandKind: kind,
        isInitiating: isInit,
        isMessageVisible: bDi.get('isMessageVisible') == true,
        isMultiInstance: _isParticipantMultiInstance(participant),
      ));
    }

    // Place top band and any middle bands until half-split at top; remaining at bottom.
    final splitIdx = rawEntries.length <= 2
        ? 1
        : (rawEntries.length / 2).ceil();
    final topEntries = <int>[];
    final bottomEntries = <int>[];
    for (var i = 0; i < rawEntries.length; i++) {
      final kind = rawEntries[i].bandKind;
      if (isTopBandKind(kind)) {
        topEntries.add(i);
      } else if (isBottomBandKind(kind)) {
        bottomEntries.add(i);
      } else if (i < splitIdx) {
        topEntries.add(i);
      } else {
        bottomEntries.add(i);
      }
    }

    final topBands = <ChoreographyBandSpec>[];
    var y = activity.y;
    for (final idx in topEntries) {
      final e = rawEntries[idx];
      final h = _bandHeightForParticipant(e.participant);
      topBands.add(
        ChoreographyBandSpec(
          participant: e.participant,
          bandDi: e.bandDi,
          name: (e.participant?.get('name') as String?) ?? '',
          bandKind: e.bandKind,
          isInitiating: e.isInitiating,
          isMessageVisible: e.isMessageVisible,
          isMultiInstance: e.isMultiInstance,
          bounds: DiagramRect(activity.x, y, activity.width, h),
        ),
      );
      y += h;
    }

    final bottomBands = <ChoreographyBandSpec>[];
    var bottomCursor = activity.bounds.bottom;
    for (var bi = bottomEntries.length - 1; bi >= 0; bi--) {
      final e = rawEntries[bottomEntries[bi]];
      final h = _bandHeightForParticipant(e.participant);
      final topY = bottomCursor - h;
      bottomBands.insert(
        0,
        ChoreographyBandSpec(
          participant: e.participant,
          bandDi: e.bandDi,
          name: (e.participant?.get('name') as String?) ?? '',
          bandKind: e.bandKind,
          isInitiating: e.isInitiating,
          isMessageVisible: e.isMessageVisible,
          isMultiInstance: e.isMultiInstance,
          bounds: DiagramRect(activity.x, topY, activity.width, h),
        ),
      );
      bottomCursor = topY;
    }

    return (topBands: topBands, bottomBands: bottomBands);
  }

  // Fallback synthesis when semantic `participantRef` exists without explicit band DI.
  final participants = (bo.get('participantRef') as List<Object?>? ?? const [])
      .whereType<ModdleElement>()
      .toList();
  if (participants.isEmpty) {
    return (
      topBands: const <ChoreographyBandSpec>[],
      bottomBands: const <ChoreographyBandSpec>[],
    );
  }

  final topBands = <ChoreographyBandSpec>[];
  final bottomBands = <ChoreographyBandSpec>[];
  final topCount = participants.length == 1
      ? 1
      : (participants.length / 2).ceil();
  var topY = activity.y;
  for (var i = 0; i < topCount; i++) {
    final p = participants[i];
    final isInit = initiating != null
        ? identical(p, initiating) || p.get('id') == initiating.get('id')
        : i == 0;
    final h = _bandHeightForParticipant(p);
    topBands.add(
      ChoreographyBandSpec(
        participant: p,
        name: (p.get('name') as String?) ?? '',
        bandKind: i == 0
            ? (isInit ? 'top_initiating' : 'top_non_initiating')
            : (isInit ? 'middle_initiating' : 'middle_non_initiating'),
        isInitiating: isInit,
        isMessageVisible: false,
        isMultiInstance: _isParticipantMultiInstance(p),
        bounds: DiagramRect(activity.x, topY, activity.width, h),
      ),
    );
    topY += h;
  }

  var bottomCursor = activity.bounds.bottom;
  for (var i = participants.length - 1; i >= topCount; i--) {
    final p = participants[i];
    final isInit =
        initiating != null &&
        (identical(p, initiating) || p.get('id') == initiating.get('id'));
    final h = _bandHeightForParticipant(p);
    final bandTop = bottomCursor - h;
    bottomBands.insert(
      0,
      ChoreographyBandSpec(
        participant: p,
        name: (p.get('name') as String?) ?? '',
        bandKind: i == participants.length - 1
            ? (isInit ? 'bottom_initiating' : 'bottom_non_initiating')
            : (isInit ? 'middle_initiating' : 'middle_non_initiating'),
        isInitiating: isInit,
        isMessageVisible: false,
        isMultiInstance: _isParticipantMultiInstance(p),
        bounds: DiagramRect(activity.x, bandTop, activity.width, h),
      ),
    );
    bottomCursor = bandTop;
  }

  return (topBands: topBands, bottomBands: bottomBands);
}

/// Synchronizes `dc:Bounds` of [bandDis] stacked cleanly at the top and bottom
/// edges of [activityBounds].
void layoutChoreographyBandDis(
  DiagramRect activityBounds,
  List<ModdleElement> bandDis,
  ModdleElement Function(DiagramRect rect) createDiBounds,
) {
  if (bandDis.isEmpty) return;

  final topIndices = <int>[];
  final bottomIndices = <int>[];
  final splitIdx = bandDis.length <= 2 ? 1 : (bandDis.length / 2).ceil();
  for (var i = 0; i < bandDis.length; i++) {
    final kind = bandDis[i].get('participantBandKind') as String?;
    if (isTopBandKind(kind)) {
      topIndices.add(i);
    } else if (isBottomBandKind(kind)) {
      bottomIndices.add(i);
    } else if (i < splitIdx) {
      topIndices.add(i);
    } else {
      bottomIndices.add(i);
    }
  }

  void writeBounds(ModdleElement di, DiagramRect r) {
    var b = di.get('bounds') as ModdleElement?;
    if (b == null) {
      b = createDiBounds(r);
      di.set('bounds', b);
    } else {
      b
        ..set('x', r.x)
        ..set('y', r.y)
        ..set('width', r.width)
        ..set('height', r.height);
    }
  }

  var topY = activityBounds.top;
  for (final idx in topIndices) {
    final di = bandDis[idx];
    final h = _bandHeightForParticipant(
      di.get('bpmnElement') as ModdleElement?,
    );
    writeBounds(
      di,
      DiagramRect(activityBounds.left, topY, activityBounds.width, h),
    );
    topY += h;
  }

  var bottomY = activityBounds.bottom;
  for (var j = bottomIndices.length - 1; j >= 0; j--) {
    final di = bandDis[bottomIndices[j]];
    final h = _bandHeightForParticipant(
      di.get('bpmnElement') as ModdleElement?,
    );
    final bandTop = bottomY - h;
    writeBounds(
      di,
      DiagramRect(activityBounds.left, bandTop, activityBounds.width, h),
    );
    bottomY = bandTop;
  }
}

/// Normalizes `participantBandKind` on [bandDis] (`top_*`, `middle_*`, `bottom_*`)
/// matching [activityBo]'s `initiatingParticipantRef`.
void reassignBandKinds(ModdleElement activityBo, List<ModdleElement> bandDis) {
  final initiating =
      activityBo.get('initiatingParticipantRef') as ModdleElement?;
  final initId = initiating?.get('id');
  for (var i = 0; i < bandDis.length; i++) {
    final di = bandDis[i];
    final participant = di.get('bpmnElement') as ModdleElement?;
    final isInit =
        initiating != null &&
        participant != null &&
        (identical(participant, initiating) ||
            (initId != null && participant.get('id') == initId));
    final String pos;
    if (i == 0) {
      pos = 'top';
    } else if (i == bandDis.length - 1) {
      pos = 'bottom';
    } else {
      pos = 'middle';
    }
    di.set(
      'participantBandKind',
      '${pos}_${isInit ? 'initiating' : 'non_initiating'}',
    );
  }
}
