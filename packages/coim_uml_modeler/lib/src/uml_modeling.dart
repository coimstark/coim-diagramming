import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_uml_core/coim_uml_core.dart';

import 'uml_auto_layout.dart';
import 'uml_rules.dart';

/// Transactional undo/redo modeling API over a shared [UmlModel] and multiple
/// typed [UmlDiagram] views.
final class UmlModeling {
  UmlModeling({
    required this.commandStack,
    required this.diagram,
    required this.rules,
    required this.getModel,
    required this.setModel,
    required String? Function() getActiveDiagramId,
    required void Function(String) setActiveDiagramId,
  }) : _getDiagId = getActiveDiagramId,
       _setDiagId = setActiveDiagramId {
    commandStack.register(
      'uml.model.mutate',
      _UmlMutateHandler(setModel: setModel, rebuild: rebuildScene),
    );
  }

  final CommandStack commandStack;
  final Diagram diagram;
  final UmlRules rules;
  final UmlModel? Function() getModel;
  final void Function(UmlModel) setModel;
  final String? Function() _getDiagId;
  final void Function(String) _setDiagId;
  int _seq = 0;

  String _nextId(String prefix) {
    final existing = getModel()?.allIds ?? const <String>{};
    while (true) {
      final c = '${prefix}_${++_seq}';
      if (!existing.contains(c)) return c;
    }
  }

  void rebuildScene() {
    final m = getModel();
    final id = _getDiagId();
    if (m == null) return;
    final d = id == null ? m.diagrams.firstOrNull : (m.diagramById(id) ?? m.diagrams.firstOrNull);
    if (d == null) {
      diagram.selection.clear();
      diagram.canvas.clear();
      return;
    }
    const UmlSceneBuilder().build(m, d, diagram);
  }

  void mutate(
    String action,
    void Function(UmlModel draft) apply, {
    String? elementId,
    String? diagramId,
  }) {
    final before = getModel();
    if (before == null) throw StateError('No UML model loaded.');
    final after = before.copy();
    apply(after);
    final diagId = diagramId ?? _getDiagId();
    commandStack.execute('uml.model.mutate', <String, Object?>{
      'action': action,
      'elementId': ?elementId,
      'diagramId': ?diagId,
      '__before': before,
      '__after': after,
    });
  }

  void syncBoundsFromScene(DiagramElement el) {
    final m = getModel();
    final id = _getDiagId();
    if (m == null || id == null || el is! DiagramShape) return;
    final d = m.diagramById(id);
    final node = d?.nodeFor(el.id);
    if (node == null) return;
    node
      ..x = el.x
      ..y = el.y
      ..width = el.width
      ..height = el.height;
  }

  UmlDiagram createDiagram({
    String? id,
    required String name,
    required UmlDiagramKind kind,
    bool activate = true,
  }) {
    final diag = UmlDiagram(id: id ?? _nextId('diag'), name: name, kind: kind);
    mutate('createDiagram', (m) => m.diagrams.add(diag.copy()), elementId: diag.id, diagramId: diag.id);
    if (activate) {
      _setDiagId(diag.id);
      rebuildScene();
    }
    return diag;
  }

  void renameDiagram(String diagramId, String name) {
    mutate('renameDiagram', (m) {
      final d = m.diagramById(diagramId);
      if (d != null) d.name = name;
    }, elementId: diagramId, diagramId: diagramId);
  }

  void deleteDiagram(String diagramId) {
    mutate('deleteDiagram', (m) {
      m.diagrams.removeWhere((d) => d.id == diagramId);
    }, elementId: diagramId, diagramId: diagramId);
    final m = getModel();
    if (_getDiagId() == diagramId) {
      _setDiagId(m?.diagrams.firstOrNull?.id ?? '');
    }
    rebuildScene();
  }

  UmlElement createElement({
    String? id,
    required String name,
    required UmlElementKind kind,
    String? diagramId,
    double? x,
    double? y,
    String? stereotype,
    String? fragmentOperator,
    List<UmlTimingInterval>? timingIntervals,
  }) {
    final targetDiagId = diagramId ?? _getDiagId();
    final size = _defaultSize(kind);
    final el = UmlElement(
      id: id ?? _nextId(kind.name),
      name: name,
      kind: kind,
      stereotype: stereotype,
      fragmentOperator: fragmentOperator,
      timingIntervals: timingIntervals,
    );
    mutate('createElement', (m) {
      m.elements.add(el.copy());
      final d = targetDiagId == null ? m.diagrams.firstOrNull : m.diagramById(targetDiagId);
      if (d != null) {
        final idx = d.nodes.length;
        d.nodes.add(
          UmlDiagramNode(
            elementId: el.id,
            x: x ?? (64.0 + (idx % 3) * 240.0),
            y: y ?? (64.0 + (idx ~/ 3) * 164.0),
            width: size.$1,
            height: size.$2,
          ),
        );
      }
    }, elementId: el.id, diagramId: targetDiagId);
    return el;
  }

  /// Places an existing shared [UmlElement] onto another [UmlDiagram] so edits
  /// propagate everywhere it is referenced.
  void placeExistingElement(String elementId, String diagramId, {double x = 80, double y = 80}) {
    mutate('placeExistingElement', (m) {
      final el = m.elementById(elementId);
      final d = m.diagramById(diagramId);
      if (el == null || d == null || d.nodeFor(elementId) != null) return;
      final size = _defaultSize(el.kind);
      d.nodes.add(UmlDiagramNode(elementId: elementId, x: x, y: y, width: size.$1, height: size.$2));
    }, elementId: elementId, diagramId: diagramId);
  }

  /// Removes [elementId] from a single [UmlDiagram] view while keeping the
  /// shared semantic element intact in [UmlModel.elements] and other diagrams.
  void removeFromDiagram(String elementId, String diagramId) {
    mutate('removeFromDiagram', (m) {
      final d = m.diagramById(diagramId);
      if (d == null) return;
      d.nodes.removeWhere((n) => n.elementId == elementId);
      final touchedRels = m.relationships
          .where((r) => r.sourceId == elementId || r.targetId == elementId)
          .map((r) => r.id)
          .toSet();
      d.edges.removeWhere((e) => touchedRels.contains(e.relationshipId));
    }, elementId: elementId, diagramId: diagramId);
  }

  void renameElement(String elementId, String newName) {
    mutate('renameElement', (m) {
      final el = m.elementById(elementId);
      if (el != null) el.name = newName;
    }, elementId: elementId);
  }

  /// Updates semantic metadata on an [UmlElement]. Passing an empty string for
  /// an optional field clears it to `null`; omitting (`null`) leaves it unchanged.
  void updateElement(
    String id, {
    String? name,
    String? stereotype,
    String? fragmentOperator,
    String? entryAction,
    String? doActivity,
    String? exitAction,
  }) {
    mutate('updateElement', (m) {
      final el = m.elementById(id);
      if (el == null) return;
      if (name != null) el.name = name;
      if (stereotype != null) el.stereotype = stereotype.isEmpty ? null : stereotype;
      if (fragmentOperator != null) {
        el.fragmentOperator = fragmentOperator.isEmpty ? null : fragmentOperator;
      }
      if (entryAction != null) el.entryAction = entryAction.isEmpty ? null : entryAction;
      if (doActivity != null) el.doActivity = doActivity.isEmpty ? null : doActivity;
      if (exitAction != null) el.exitAction = exitAction.isEmpty ? null : exitAction;
    }, elementId: id);
  }

  void addAttribute(String elementId, UmlAttribute attr) {
    mutate('addAttribute', (m) {
      m.elementById(elementId)?.attributes.add(attr.copy());
    }, elementId: elementId);
  }

  void updateAttribute(String elementId, int index, UmlAttribute attr) {
    mutate('updateAttribute', (m) {
      final list = m.elementById(elementId)?.attributes;
      if (list == null || index < 0 || index >= list.length) return;
      list[index] = attr.copy();
    }, elementId: elementId);
  }

  void removeAttribute(String elementId, int index) {
    mutate('removeAttribute', (m) {
      final list = m.elementById(elementId)?.attributes;
      if (list == null || index < 0 || index >= list.length) return;
      list.removeAt(index);
    }, elementId: elementId);
  }

  void addOperation(String elementId, UmlOperation op) {
    mutate('addOperation', (m) {
      m.elementById(elementId)?.operations.add(op.copy());
    }, elementId: elementId);
  }

  void updateOperation(String elementId, int index, UmlOperation op) {
    mutate('updateOperation', (m) {
      final list = m.elementById(elementId)?.operations;
      if (list == null || index < 0 || index >= list.length) return;
      list[index] = op.copy();
    }, elementId: elementId);
  }

  void removeOperation(String elementId, int index) {
    mutate('removeOperation', (m) {
      final list = m.elementById(elementId)?.operations;
      if (list == null || index < 0 || index >= list.length) return;
      list.removeAt(index);
    }, elementId: elementId);
  }

  void addEnumLiteral(String elementId, String literal) {
    mutate('addEnumLiteral', (m) {
      m.elementById(elementId)?.literals.add(literal);
    }, elementId: elementId);
  }

  void removeEnumLiteral(String elementId, int index) {
    mutate('removeEnumLiteral', (m) {
      final list = m.elementById(elementId)?.literals;
      if (list == null || index < 0 || index >= list.length) return;
      list.removeAt(index);
    }, elementId: elementId);
  }

  void addTimingInterval(String elementId, UmlTimingInterval interval) {
    mutate('addTimingInterval', (m) {
      m.elementById(elementId)?.timingIntervals.add(interval.copy());
    }, elementId: elementId);
  }

  void updateTimingInterval(String elementId, int index, UmlTimingInterval interval) {
    mutate('updateTimingInterval', (m) {
      final list = m.elementById(elementId)?.timingIntervals;
      if (list == null || index < 0 || index >= list.length) return;
      list[index] = interval.copy();
    }, elementId: elementId);
  }

  void removeTimingInterval(String elementId, int index) {
    mutate('removeTimingInterval', (m) {
      final list = m.elementById(elementId)?.timingIntervals;
      if (list == null || index < 0 || index >= list.length) return;
      list.removeAt(index);
    }, elementId: elementId);
  }

  UmlRelationship? connect({
    String? id,
    required UmlRelationshipKind kind,
    required String sourceId,
    required String targetId,
    String label = '',
    String? sourceMultiplicity,
    String? targetMultiplicity,
    String? sourceRole,
    String? targetRole,
    String? guard,
    String? trigger,
    String? effect,
    String? sequenceNumber,
    String? stereotype,
    double? messageY,
    String? diagramId,
  }) {
    final model = getModel();
    final dId = diagramId ?? _getDiagId();
    final diag = model == null || dId == null ? null : model.diagramById(dId);
    final src = model?.elementById(sourceId);
    final tgt = model?.elementById(targetId);
    if (diag == null || src == null || tgt == null) return null;
    if (!rules.canConnect(diag.kind, kind, src, tgt)) return null;

    double? resolvedMessageY = messageY;
    final isSeq = diag.kind == UmlDiagramKind.sequenceDiagram ||
        kind == UmlRelationshipKind.syncMessage ||
        kind == UmlRelationshipKind.asyncMessage ||
        kind == UmlRelationshipKind.replyMessage ||
        kind == UmlRelationshipKind.createMessage ||
        kind == UmlRelationshipKind.destroyMessage;
    if (isSeq && resolvedMessageY == null) {
      var maxY = 78.0;
      for (final e in diag.edges) {
        final ey = e.messageY;
        if (ey != null && ey > maxY) maxY = ey;
      }
      if (diag.edges.isNotEmpty && maxY == 78.0) {
        maxY = 78.0 + diag.edges.length * 52.0;
      }
      resolvedMessageY = maxY + 52.0;
    }

    final rel = UmlRelationship(
      id: id ?? _nextId('rel'),
      kind: kind,
      sourceId: sourceId,
      targetId: targetId,
      label: label,
      sourceMultiplicity: sourceMultiplicity,
      targetMultiplicity: targetMultiplicity,
      sourceRole: sourceRole,
      targetRole: targetRole,
      guard: guard,
      trigger: trigger,
      effect: effect,
      sequenceNumber: sequenceNumber,
      stereotype: stereotype,
    );
    mutate('connect', (m) {
      m.relationships.add(rel.copy());
      m.diagramById(dId!)?.edges.add(
        UmlDiagramEdge(relationshipId: rel.id, messageY: resolvedMessageY),
      );
    }, elementId: rel.id, diagramId: dId);
    return rel;
  }

  /// Updates semantic fields on a [UmlRelationship]. Passing an empty string for
  /// an optional field clears it to `null`; omitting (`null`) leaves it unchanged.
  void updateRelationship(
    String relationshipId, {
    String? label,
    UmlRelationshipKind? kind,
    String? sourceMultiplicity,
    String? targetMultiplicity,
    String? sourceRole,
    String? targetRole,
    String? guard,
    String? trigger,
    String? effect,
    String? sequenceNumber,
    String? stereotype,
    double? messageY,
    String? diagramId,
  }) {
    mutate('updateRelationship', (m) {
      final rel = m.relationshipById(relationshipId);
      if (rel == null) return;
      if (label != null) rel.label = label;
      if (kind != null) rel.kind = kind;
      if (sourceMultiplicity != null) {
        rel.sourceMultiplicity = sourceMultiplicity.isEmpty ? null : sourceMultiplicity;
      }
      if (targetMultiplicity != null) {
        rel.targetMultiplicity = targetMultiplicity.isEmpty ? null : targetMultiplicity;
      }
      if (sourceRole != null) rel.sourceRole = sourceRole.isEmpty ? null : sourceRole;
      if (targetRole != null) rel.targetRole = targetRole.isEmpty ? null : targetRole;
      if (guard != null) rel.guard = guard.isEmpty ? null : guard;
      if (trigger != null) rel.trigger = trigger.isEmpty ? null : trigger;
      if (effect != null) rel.effect = effect.isEmpty ? null : effect;
      if (sequenceNumber != null) {
        rel.sequenceNumber = sequenceNumber.isEmpty ? null : sequenceNumber;
      }
      if (stereotype != null) rel.stereotype = stereotype.isEmpty ? null : stereotype;
      if (messageY != null) {
        final dId = diagramId ?? _getDiagId();
        final d = dId == null ? null : m.diagramById(dId);
        if (d != null) {
          for (final e in d.edges) {
            if (e.relationshipId == relationshipId) {
              e.messageY = messageY;
            }
          }
        }
      }
    }, elementId: relationshipId, diagramId: diagramId);
  }

  void deleteRelationship(String relationshipId) {
    mutate('deleteRelationship', (m) {
      m.relationships.removeWhere((r) => r.id == relationshipId);
      for (final d in m.diagrams) {
        d.edges.removeWhere((e) => e.relationshipId == relationshipId);
      }
    }, elementId: relationshipId);
  }

  void deleteElement(String elementId) {
    mutate('deleteElement', (m) {
      m.elements.removeWhere((e) => e.id == elementId);
      final removedRels = m.relationships
          .where((r) => r.id == elementId || r.sourceId == elementId || r.targetId == elementId)
          .map((r) => r.id)
          .toSet();
      m.relationships.removeWhere((r) => removedRels.contains(r.id));
      for (final d in m.diagrams) {
        d.nodes.removeWhere((n) => n.elementId == elementId);
        d.edges.removeWhere((e) => removedRels.contains(e.relationshipId));
      }
    }, elementId: elementId);
  }

  void runAutoLayout({String? diagramId}) {
    final dId = diagramId ?? _getDiagId();
    if (dId == null) return;
    mutate('autoLayout', (m) {
      final d = m.diagramById(dId);
      if (d != null) const UmlAutoLayout().layout(m, d);
    });
  }

  (double, double) _defaultSize(UmlElementKind k) => switch (k) {
    UmlElementKind.activityInitial ||
    UmlElementKind.activityFinal ||
    UmlElementKind.flowFinal ||
    UmlElementKind.stateInitial ||
    UmlElementKind.stateFinal ||
    UmlElementKind.stateJunction => (28, 28),
    UmlElementKind.decisionNode ||
    UmlElementKind.mergeNode ||
    UmlElementKind.stateChoice => (44, 44),
    UmlElementKind.forkNode || UmlElementKind.joinNode => (110, 10),
    UmlElementKind.actor => (54, 88),
    UmlElementKind.useCase => (156, 62),
    UmlElementKind.lifeline => (128, 340),
    UmlElementKind.timingTimeline => (620, 126),
    UmlElementKind.umlPackage ||
    UmlElementKind.systemBoundary ||
    UmlElementKind.profile ||
    UmlElementKind.combinedFragment => (300, 190),
    UmlElementKind.umlInterface => (148, 86),
    _ => (180, 108),
  };
}

final class _UmlMutateHandler implements CommandHandler {
  _UmlMutateHandler({required this.setModel, required this.rebuild});
  final void Function(UmlModel) setModel;
  final void Function() rebuild;

  @override
  void preExecute(CommandContext context) {}

  @override
  List<DiagramElement> execute(CommandContext context) {
    setModel(context['__after']! as UmlModel);
    rebuild();
    return const <DiagramElement>[];
  }

  @override
  void postExecute(CommandContext context) {}

  @override
  List<DiagramElement> revert(CommandContext context) {
    setModel(context['__before']! as UmlModel);
    rebuild();
    return const <DiagramElement>[];
  }

  @override
  bool? canExecute(CommandContext context) => true;
}
