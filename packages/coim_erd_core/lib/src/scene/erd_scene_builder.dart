import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/erd_model.dart';
import 'erd_layout_metrics.dart';

/// Builds a [DiagramScene] graph from an [ErdSchemaDocument] with zero editing
/// or modeling dependencies.
class ErdSceneBuilder {
  const ErdSceneBuilder();

  static const String rootType = 'erd:Schema';
  static const String groupType = 'erd:Group';
  static const String tableType = 'erd:Table';
  static const String noteType = 'erd:Note';
  static const String relationshipType = 'erd:Relationship';

  void buildInto(ErdSchemaDocument doc, DiagramScene scene) {
    // Clear selection and canvas directly without firing 'diagram.clear',
    // which would wipe CommandStack history when called from a command handler.
    scene.selection.clear();
    scene.canvas.clear();
    final root = scene.elementFactory.createRoot(
      id: doc.id,
      type: rootType,
      businessObject: doc,
    );
    scene.canvas.addRootElement(root, activate: true);
    _populateRoot(doc, scene, root);
  }

  /// Reconciles [doc] into [scene] in place when the active root matches
  /// `doc.id`, preserving [DiagramShape] and [DiagramConnection] object
  /// identities across undo/redo, active selection, and mixed move/schema
  /// command stacks. Falls back to [buildInto] when the root ID differs.
  void syncInto(ErdSchemaDocument doc, DiagramScene scene) {
    final existingRoot = scene.canvas.rootElement;
    if (existingRoot == null || existingRoot.id != doc.id) {
      buildInto(doc, scene);
      return;
    }
    existingRoot.businessObject = doc;

    final liveConnIds = doc.relationships.map((r) => r.id).toSet();
    final liveShapeIds = <String>{
      for (final g in doc.groups) g.id,
      for (final t in doc.tables) t.id,
      for (final n in doc.notes) n.id,
    };

    // Remove deleted connections first, then deleted shapes.
    for (final el in List<DiagramElement>.of(existingRoot.children)) {
      if (el is DiagramConnection && !liveConnIds.contains(el.id)) {
        el.source = null;
        el.target = null;
        scene.canvas.removeConnection(el);
      }
    }
    for (final el in List<DiagramElement>.of(existingRoot.children)) {
      if (el is DiagramShape && !liveShapeIds.contains(el.id)) {
        scene.canvas.removeShape(el);
      }
    }

    // Reconcile groups (keep at back of z-order).
    for (var i = 0; i < doc.groups.length; i++) {
      final group = doc.groups[i];
      final existing = scene.elementRegistry.get(group.id);
      if (existing is DiagramShape) {
        existing
          ..x = group.x
          ..y = group.y
          ..width = group.width
          ..height = group.height
          ..isFrame = true
          ..businessObject = group
          ..metadata['name'] = group.name;
        scene.elementRegistry.updateBounds(existing);
      } else {
        final shape = scene.elementFactory.createShape(
          id: group.id,
          type: groupType,
          x: group.x,
          y: group.y,
          width: group.width,
          height: group.height,
          isFrame: true,
          businessObject: group,
          metadata: <String, Object?>{'name': group.name},
        );
        scene.canvas.addShape(shape, existingRoot, i);
      }
    }

    // Reconcile tables.
    final tableShapes = <String, DiagramShape>{};
    for (final table in doc.tables) {
      final width = table.width < ErdLayoutMetrics.minTableWidth
          ? ErdLayoutMetrics.minTableWidth
          : table.width;
      final height = ErdLayoutMetrics.tableHeight(table);
      final displayName = table.displayName(doc.modelingMode);
      final existing = scene.elementRegistry.get(table.id);
      if (existing is DiagramShape) {
        existing
          ..x = table.x
          ..y = table.y
          ..width = width
          ..height = height
          ..collapsed = table.collapsed
          ..businessObject = table
          ..metadata['name'] = displayName
          ..metadata['qualifiedName'] = table.qualifiedName;
        scene.elementRegistry.updateBounds(existing);
        tableShapes[table.id] = existing;
      } else {
        final shape = scene.elementFactory.createShape(
          id: table.id,
          type: tableType,
          x: table.x,
          y: table.y,
          width: width,
          height: height,
          collapsed: table.collapsed,
          businessObject: table,
          metadata: <String, Object?>{
            'name': displayName,
            'qualifiedName': table.qualifiedName,
          },
        );
        tableShapes[table.id] = shape;
        scene.canvas.addShape(shape, existingRoot);
      }
    }

    // Reconcile notes.
    for (final note in doc.notes) {
      final existing = scene.elementRegistry.get(note.id);
      if (existing is DiagramShape) {
        existing
          ..x = note.x
          ..y = note.y
          ..width = note.width
          ..height = note.height
          ..businessObject = note
          ..metadata['name'] = note.text;
        scene.elementRegistry.updateBounds(existing);
      } else {
        final shape = scene.elementFactory.createShape(
          id: note.id,
          type: noteType,
          x: note.x,
          y: note.y,
          width: note.width,
          height: note.height,
          businessObject: note,
          metadata: <String, Object?>{'name': note.text},
        );
        scene.canvas.addShape(shape, existingRoot);
      }
    }

    // Reconcile relationships.
    for (final rel in doc.relationships) {
      final src = tableShapes[rel.sourceTableId];
      final tgt = tableShapes[rel.targetTableId];
      if (src == null || tgt == null) {
        final existing = scene.elementRegistry.get(rel.id);
        if (existing is DiagramConnection) {
          existing.source = null;
          existing.target = null;
          scene.canvas.removeConnection(existing);
        }
        continue;
      }
      final waypoints = rel.waypoints.length >= 2
          ? rel.waypoints.map((p) => DiagramPoint(p.x, p.y)).toList()
          : ErdLayoutMetrics.computeRelationshipWaypoints(
              srcShape: src,
              tgtShape: tgt,
              rel: rel,
            );
      final existing = scene.elementRegistry.get(rel.id);
      if (existing is DiagramConnection) {
        existing
          ..source = src
          ..target = tgt
          ..waypoints = waypoints
          ..businessObject = rel
          ..metadata['name'] = rel.name ?? '';
        scene.elementRegistry.updateBounds(existing);
      } else {
        final conn = scene.elementFactory.createConnection(
          id: rel.id,
          type: relationshipType,
          source: src,
          target: tgt,
          waypoints: waypoints,
          businessObject: rel,
          metadata: <String, Object?>{'name': rel.name ?? ''},
        );
        scene.canvas.addConnection(conn, existingRoot);
      }
    }
  }

  void _populateRoot(
    ErdSchemaDocument doc,
    DiagramScene scene,
    DiagramRoot root,
  ) {
    // Groups first (rendered behind tables)
    for (final group in doc.groups) {
      final shape = scene.elementFactory.createShape(
        id: group.id,
        type: groupType,
        x: group.x,
        y: group.y,
        width: group.width,
        height: group.height,
        isFrame: true,
        businessObject: group,
        metadata: <String, Object?>{'name': group.name},
      );
      scene.canvas.addShape(shape, root);
    }

    // Tables
    final tableShapes = <String, DiagramShape>{};
    for (final table in doc.tables) {
      final shape = scene.elementFactory.createShape(
        id: table.id,
        type: tableType,
        x: table.x,
        y: table.y,
        width: table.width < ErdLayoutMetrics.minTableWidth
            ? ErdLayoutMetrics.minTableWidth
            : table.width,
        height: ErdLayoutMetrics.tableHeight(table),
        collapsed: table.collapsed,
        businessObject: table,
        metadata: <String, Object?>{
          'name': table.displayName(doc.modelingMode),
          'qualifiedName': table.qualifiedName,
        },
      );
      tableShapes[table.id] = shape;
      scene.canvas.addShape(shape, root);
    }

    // Notes
    for (final note in doc.notes) {
      final shape = scene.elementFactory.createShape(
        id: note.id,
        type: noteType,
        x: note.x,
        y: note.y,
        width: note.width,
        height: note.height,
        businessObject: note,
        metadata: <String, Object?>{'name': note.text},
      );
      scene.canvas.addShape(shape, root);
    }

    // Relationships (column-anchored Crow's Foot edges)
    for (final rel in doc.relationships) {
      final src = tableShapes[rel.sourceTableId];
      final tgt = tableShapes[rel.targetTableId];
      if (src == null || tgt == null) continue;
      final waypoints = rel.waypoints.length >= 2
          ? rel.waypoints.map((p) => DiagramPoint(p.x, p.y)).toList()
          : ErdLayoutMetrics.computeRelationshipWaypoints(
              srcShape: src,
              tgtShape: tgt,
              rel: rel,
            );
      final conn = scene.elementFactory.createConnection(
        id: rel.id,
        type: relationshipType,
        source: src,
        target: tgt,
        waypoints: waypoints,
        businessObject: rel,
        metadata: <String, Object?>{'name': rel.name ?? ''},
      );
      scene.canvas.addConnection(conn, root);
    }
  }
}
