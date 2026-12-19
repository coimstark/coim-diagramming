import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/cmmn_model.dart';

/// Builds a [DiagramScene] from a OMG CMMN 1.1 [CmmnDefinitions] document.
final class CmmnSceneBuilder {
  const CmmnSceneBuilder();

  static const String casePlanType = 'cmmn:CasePlanModel';
  static const String stageType = 'cmmn:Stage';
  static const String taskType = 'cmmn:Task';
  static const String milestoneType = 'cmmn:Milestone';
  static const String eventListenerType = 'cmmn:EventListener';
  static const String criterionType = 'cmmn:Criterion';
  static const String caseFileItemType = 'cmmn:CaseFileItem';
  static const String textAnnotationType = 'cmmn:TextAnnotation';
  static const String onPartType = 'cmmn:PlanItemOnPart';
  static const String associationType = 'cmmn:Association';

  void build(CmmnDefinitions defs, DiagramScene scene) {
    final prevIds = scene.selection.selectedElements.map((e) => e.id).toList();
    scene.selection.clear();
    scene.canvas.clear();
    final root = scene.elementFactory.createRoot(
      id: defs.diagramId,
      type: 'cmmn:Diagram',
      businessObject: defs,
    );
    scene.canvas.addRootElement(root, activate: true);

    final shapes = <String, DiagramShape>{};
    final c = defs.primaryCase;
    final cp = c.casePlanModel;
    final cpBounds = cp.bounds ?? CmmnBounds(x: 40, y: 40, width: 760, height: 440);
    final cpShape = scene.elementFactory.createShape(
      id: cp.id,
      type: casePlanType,
      x: cpBounds.x,
      y: cpBounds.y,
      width: cpBounds.width,
      height: cpBounds.height,
      isFrame: true,
      businessObject: cp,
      metadata: <String, Object?>{'name': cp.name},
    );
    scene.canvas.addShape(cpShape, root);
    shapes[cp.id] = cpShape;

    // Pass 1: create all plan item shapes without adding them yet so arbitrary
    // multi-level stage nesting can attach parents before children.
    final planById = <String, CmmnPlanItem>{
      for (final p in cp.planItems) p.id: p,
    };
    for (final p in cp.planItems) {
      final defSize = switch (p.kind) {
        CmmnPlanItemKind.stage => (280.0, 170.0),
        CmmnPlanItemKind.task => (140.0, 80.0),
        CmmnPlanItemKind.milestone => (140.0, 48.0),
        CmmnPlanItemKind.eventListener => (44.0, 44.0),
      };
      final b = p.bounds ?? CmmnBounds(x: 90, y: 100, width: defSize.$1, height: defSize.$2);
      final type = switch (p.kind) {
        CmmnPlanItemKind.stage => stageType,
        CmmnPlanItemKind.task => taskType,
        CmmnPlanItemKind.milestone => milestoneType,
        CmmnPlanItemKind.eventListener => eventListenerType,
      };
      final shape = scene.elementFactory.createShape(
        id: p.id,
        type: type,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        collapsed: p.collapsed,
        businessObject: p,
        metadata: <String, Object?>{'name': p.name},
      );
      shape.hidden = _isInsideCollapsedStage(p.parentStageId, planById);
      shapes[p.id] = shape;
    }

    // Pass 2: add plan item shapes parent-first, stages before siblings so
    // nested items always paint above their owning stages.
    final placed = <String>{};
    final visiting = <String>{};
    void placePlanItem(CmmnPlanItem p) {
      if (placed.contains(p.id) || !visiting.add(p.id)) return;
      final parentId = p.parentStageId;
      DiagramContainer parentContainer = root;
      if (parentId != null) {
        final parentItem = planById[parentId];
        if (parentItem != null && parentItem.kind == CmmnPlanItemKind.stage) {
          placePlanItem(parentItem);
          final candidate = shapes[parentId];
          if (candidate != null && !visiting.contains(parentId)) {
            parentContainer = candidate;
          }
        }
      }
      visiting.remove(p.id);
      if (placed.add(p.id)) {
        scene.canvas.addShape(shapes[p.id]!, parentContainer);
      }
    }

    final orderedItems = <CmmnPlanItem>[
      ...cp.planItems.where((p) => p.kind == CmmnPlanItemKind.stage),
      ...cp.planItems.where((p) => p.kind != CmmnPlanItemKind.stage),
    ];
    for (final p in orderedItems) {
      placePlanItem(p);
    }

    for (final f in cp.caseFileItems) {
      final b = f.bounds ?? CmmnBounds(x: 90, y: 310, width: 84, height: 64);
      final parentItem = f.parentStageId != null ? planById[f.parentStageId!] : null;
      final parentShape =
          (parentItem != null && parentItem.kind == CmmnPlanItemKind.stage)
          ? shapes[parentItem.id]
          : null;
      final shape = scene.elementFactory.createShape(
        id: f.id,
        type: caseFileItemType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: f,
        metadata: <String, Object?>{'name': f.name},
      );
      shape.hidden = _isInsideCollapsedStage(f.parentStageId, planById);
      scene.canvas.addShape(shape, parentShape ?? root);
      shapes[f.id] = shape;
    }

    for (final a in cp.textAnnotations) {
      final b = a.bounds ?? CmmnBounds(x: 560, y: 90, width: 140, height: 56);
      final shape = scene.elementFactory.createShape(
        id: a.id,
        type: textAnnotationType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: a,
        metadata: <String, Object?>{'name': a.text},
      );
      scene.canvas.addShape(shape, root);
      shapes[a.id] = shape;
    }

    // Track default criterion index per (owner, kind) so multiple unpositioned
    // criteria attached to the same edge stagger instead of overlapping.
    final criterionSlotCounts = <(String, CmmnCriterionKind), int>{};
    for (final cr in cp.criteria) {
      final owner = shapes[cr.planItemId];
      final slotKey = (cr.planItemId, cr.kind);
      final slotIdx = criterionSlotCounts[slotKey] ?? 0;
      criterionSlotCounts[slotKey] = slotIdx + 1;
      final defaultYOffset = owner == null
          ? 0.0
          : owner.height / 2 - 11 + (slotIdx == 0 ? 0.0 : (slotIdx.isOdd ? -24.0 : 24.0) * ((slotIdx + 1) ~/ 2));
      final b = cr.bounds ??
          (owner == null
              ? CmmnBounds(x: 80, y: 120 + slotIdx * 24.0, width: 16, height: 22)
              : CmmnBounds(
                  x: cr.kind == CmmnCriterionKind.entry
                      ? owner.x - 8
                      : owner.x + owner.width - 8,
                  y: owner.y + defaultYOffset,
                  width: 16,
                  height: 22,
                ));
      final sentry = cp.sentryById(cr.sentryRef);
      final label = (sentry != null && sentry.name.trim().isNotEmpty)
          ? sentry.name
          : cr.kind.name;
      final shape = scene.elementFactory.createShape(
        id: cr.id,
        type: criterionType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: cr,
        metadata: <String, Object?>{'name': label},
      );
      shape.hidden = owner?.hidden ?? false;
      // Add to root so moving a stage never double-moves criteria attached to
      // nested child shapes (MoveShapeHandler recurses children AND attachers).
      scene.canvas.addShape(shape, root);
      if (owner != null) {
        shape.host = owner;
      }
      shapes[cr.id] = shape;
    }

    // Connect sentry onParts directly to criteria shapes referencing that sentry.
    for (final cr in cp.criteria) {
      final sentry = cp.sentryById(cr.sentryRef);
      final targetShape = shapes[cr.id];
      if (sentry == null || targetShape == null) continue;
      for (final op in sentry.onParts) {
        final srcShape = shapes[op.sourceRef];
        if (srcShape == null) continue;
        final wps = op.waypoints.length >= 2
            ? op.waypoints.map((w) => DiagramPoint(w.x, w.y)).toList()
            : _edgeWaypoints(srcShape.bounds, targetShape.bounds);
        final conn = scene.elementFactory.createConnection(
          id: op.id,
          type: onPartType,
          source: srcShape,
          target: targetShape,
          waypoints: wps,
          businessObject: op,
          metadata: <String, Object?>{'name': op.standardEvent.name},
        );
        conn.hidden = srcShape.hidden || targetShape.hidden;
        scene.canvas.addConnection(conn, root);
      }
    }

    for (final assoc in cp.associations) {
      final src = shapes[assoc.sourceRef];
      final tgt = shapes[assoc.targetRef];
      if (src == null || tgt == null) continue;
      final wps = assoc.waypoints.length >= 2
          ? assoc.waypoints.map((w) => DiagramPoint(w.x, w.y)).toList()
          : _edgeWaypoints(src.bounds, tgt.bounds);
      final conn = scene.elementFactory.createConnection(
        id: assoc.id,
        type: associationType,
        source: src,
        target: tgt,
        waypoints: wps,
        businessObject: assoc,
      );
      conn.hidden = src.hidden || tgt.hidden;
      scene.canvas.addConnection(conn, root);
    }

    if (prevIds.isNotEmpty) {
      final surviving = <DiagramElement>[];
      for (final id in prevIds) {
        final el = scene.elementRegistry.get(id);
        if (el != null && !el.hidden) {
          surviving.add(el);
        }
      }
      if (surviving.isNotEmpty) {
        scene.selection.select(surviving);
      }
    }
  }

  static bool _isInsideCollapsedStage(
    String? parentStageId,
    Map<String, CmmnPlanItem> planById,
  ) {
    final visited = <String>{};
    var cur = parentStageId;
    while (cur != null && visited.add(cur)) {
      final stage = planById[cur];
      if (stage == null) return false;
      if (stage.kind == CmmnPlanItemKind.stage && stage.collapsed) return true;
      cur = stage.parentStageId;
    }
    return false;
  }

  static List<DiagramPoint> _edgeWaypoints(DiagramRect a, DiagramRect b) {
    final ac = a.exactMid;
    final bc = b.exactMid;
    return <DiagramPoint>[_clip(a, bc), _clip(b, ac)];
  }

  static DiagramPoint _clip(DiagramRect r, DiagramPoint to) {
    final cx = r.x + r.width / 2;
    final cy = r.y + r.height / 2;
    final dx = to.x - cx;
    final dy = to.y - cy;
    if (dx == 0 && dy == 0) return DiagramPoint(cx, cy);
    final sx = (r.width / 2) / (dx.abs() < 1e-6 ? 1e-6 : dx.abs());
    final sy = (r.height / 2) / (dy.abs() < 1e-6 ? 1e-6 : dy.abs());
    final s = sx < sy ? sx : sy;
    return DiagramPoint(cx + dx * s, cy + dy * s);
  }
}
