import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_erd_core/coim_erd_core.dart';

/// Undoable schema-mutation command handler wrapping snapshot-based atomic
/// transitions on [ErdSchemaDocument] so every table, column, index, check,
/// relationship, note, group, and M:N junction edit participates seamlessly in
/// [CommandStack] undo/redo and emits `commandStack.transaction.committed`.
final class _ErdSchemaMutationHandler implements CommandHandler {
  _ErdSchemaMutationHandler({
    required this.applyToDocument,
    required this.restoreDocument,
  });

  final ErdSchemaDocument Function(ErdSchemaDocument current) applyToDocument;
  final void Function(ErdSchemaDocument snapshot) restoreDocument;

  @override
  void preExecute(CommandContext context) {}

  @override
  List<DiagramElement> execute(CommandContext context) {
    final before = context['__before'] as ErdSchemaDocument?;
    if (before == null) {
      context['__before'] = context['__currentDoc'];
    }
    final next =
        context['__after'] as ErdSchemaDocument? ??
        applyToDocument((context['__before']! as ErdSchemaDocument).copy());
    context['__after'] = next;
    restoreDocument(next.copy());
    return const <DiagramElement>[];
  }

  @override
  void postExecute(CommandContext context) {}

  @override
  List<DiagramElement> revert(CommandContext context) {
    final before = context['__before'] as ErdSchemaDocument?;
    if (before != null) {
      restoreDocument(before.copy());
    }
    return const <DiagramElement>[];
  }

  @override
  bool? canExecute(CommandContext context) => true;
}

/// High-level undoable ERD modeling API operating on [ErdSchemaDocument] and
/// synchronized with [Diagram] / [CommandStack].
class ErdModeling {
  ErdModeling({
    required this.diagram,
    required this.getDocument,
    required this.replaceDocumentAndRebuild,
  }) {
    diagram.commandStack.register(
      'erd.schema.mutate',
      _ErdSchemaMutationHandler(
        applyToDocument: (doc) => doc,
        restoreDocument: replaceDocumentAndRebuild,
      ),
    );
  }

  final Diagram diagram;
  final ErdSchemaDocument? Function() getDocument;
  final void Function(ErdSchemaDocument next) replaceDocumentAndRebuild;

  int _uid = 1;
  String _nextId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_uid++}';

  /// Executes an atomic undoable mutation against the active [ErdSchemaDocument].
  void mutate(
    String actionName,
    void Function(ErdSchemaDocument draft) mutator, {
    Map<String, Object?> extraContext = const <String, Object?>{},
  }) {
    final current = getDocument();
    if (current == null) {
      throw StateError('No active ErdSchemaDocument to mutate.');
    }
    final before = current.copy();
    final after = current.copy();
    mutator(after);
    after.recomputeForeignKeyFlags();

    diagram.commandStack.execute('erd.schema.mutate', <String, Object?>{
      'action': actionName,
      ...extraContext,
      '__before': before,
      '__after': after,
    });
  }

  ErdTable createTable({
    String? id,
    required String name,
    String? logicalName,
    String? schema,
    required double x,
    required double y,
    List<ErdColumn>? columns,
  }) {
    final tableId = id ?? _nextId('tbl');
    final initialCols =
        columns ??
        <ErdColumn>[
          ErdColumn(
            id: _nextId('col'),
            name: 'id',
            dataType: 'BIGINT',
            isPrimaryKey: true,
            isNullable: false,
            isAutoIncrement: true,
          ),
        ];
    mutate('table.create', (doc) {
      doc.tables.add(
        ErdTable(
          id: tableId,
          name: name,
          logicalName: logicalName,
          schema: schema,
          x: x,
          y: y,
          columns: initialCols,
        ),
      );
    }, extraContext: <String, Object?>{'tableId': tableId, 'name': name});
    return getDocument()!.tableById(tableId)!;
  }

  void deleteTable(String tableId) {
    mutate('table.delete', (doc) {
      doc.tables.removeWhere((t) => t.id == tableId);
      doc.relationships.removeWhere(
        (r) => r.sourceTableId == tableId || r.targetTableId == tableId,
      );
      for (final g in doc.groups) {
        g.tableIds.remove(tableId);
      }
    }, extraContext: <String, Object?>{'tableId': tableId});
  }

  void updateTable(
    String tableId, {
    String? name,
    String? logicalName,
    String? schema,
    String? comment,
    String? colorHex,
    bool? collapsed,
    double? width,
  }) {
    mutate('table.update', (doc) {
      final t = doc.tableById(tableId);
      if (t == null) return;
      if (name != null) t.name = name;
      if (logicalName != null) t.logicalName = logicalName;
      if (schema != null) t.schema = schema.isEmpty ? null : schema;
      if (comment != null) t.comment = comment.isEmpty ? null : comment;
      if (colorHex != null) t.colorHex = colorHex.isEmpty ? null : colorHex;
      if (collapsed != null) t.collapsed = collapsed;
      if (width != null) {
        t.width = width < ErdLayoutMetrics.minTableWidth
            ? ErdLayoutMetrics.minTableWidth
            : width;
      }
      for (final r in doc.relationships) {
        if (r.sourceTableId == tableId || r.targetTableId == tableId) {
          r.waypoints.clear();
        }
      }
    }, extraContext: <String, Object?>{'tableId': tableId});
  }

  ErdColumn addColumn(
    String tableId, {
    String? id,
    required String name,
    String? logicalName,
    String dataType = 'VARCHAR(255)',
    bool isPrimaryKey = false,
    bool isUnique = false,
    bool isNullable = true,
    bool isAutoIncrement = false,
    String? defaultValue,
  }) {
    final colId = id ?? _nextId('col');
    mutate('column.add', (doc) {
      final t = doc.tableById(tableId);
      if (t == null) return;
      t.columns.add(
        ErdColumn(
          id: colId,
          name: name,
          logicalName: logicalName,
          dataType: dataType,
          isPrimaryKey: isPrimaryKey,
          isUnique: isUnique,
          isNullable: isPrimaryKey ? false : isNullable,
          isAutoIncrement: isAutoIncrement,
          defaultValue: defaultValue,
        ),
      );
      for (final r in doc.relationships) {
        if (r.sourceTableId == tableId || r.targetTableId == tableId) {
          r.waypoints.clear();
        }
      }
    }, extraContext: <String, Object?>{'tableId': tableId, 'columnId': colId});
    return getDocument()!.tableById(tableId)!.columnById(colId)!;
  }

  void updateColumn(
    String tableId,
    String columnId, {
    String? name,
    String? logicalName,
    String? dataType,
    bool? isPrimaryKey,
    bool? isUnique,
    bool? isNullable,
    bool? isAutoIncrement,
    String? defaultValue,
    String? comment,
  }) {
    mutate(
      'column.update',
      (doc) {
        final c = doc.tableById(tableId)?.columnById(columnId);
        if (c == null) return;
        if (name != null) c.name = name;
        if (logicalName != null) c.logicalName = logicalName;
        if (dataType != null) c.dataType = dataType;
        if (isPrimaryKey != null) {
          c.isPrimaryKey = isPrimaryKey;
          if (isPrimaryKey) c.isNullable = false;
        }
        if (isUnique != null) c.isUnique = isUnique;
        if (isNullable != null) c.isNullable = isNullable;
        if (isAutoIncrement != null) c.isAutoIncrement = isAutoIncrement;
        if (defaultValue != null) {
          c.defaultValue = defaultValue.isEmpty ? null : defaultValue;
        }
        if (comment != null) c.comment = comment.isEmpty ? null : comment;
      },
      extraContext: <String, Object?>{'tableId': tableId, 'columnId': columnId},
    );
  }

  void removeColumn(String tableId, String columnId) {
    mutate(
      'column.remove',
      (doc) {
        final t = doc.tableById(tableId);
        if (t == null) return;
        t.columns.removeWhere((c) => c.id == columnId);
        for (final idx in t.indexes) {
          idx.columnIds.remove(columnId);
        }
        t.indexes.removeWhere((idx) => idx.columnIds.isEmpty);
        for (final r in doc.relationships) {
          if (r.sourceTableId == tableId) {
            r.sourceColumnIds.remove(columnId);
          }
          if (r.targetTableId == tableId) {
            r.targetColumnIds.remove(columnId);
          }
          r.waypoints.clear();
        }
        doc.relationships.removeWhere(
          (r) => r.sourceColumnIds.isEmpty || r.targetColumnIds.isEmpty,
        );
      },
      extraContext: <String, Object?>{'tableId': tableId, 'columnId': columnId},
    );
  }

  void reorderColumn(String tableId, int oldIndex, int newIndex) {
    mutate('column.reorder', (doc) {
      final t = doc.tableById(tableId);
      if (t == null) return;
      if (oldIndex < 0 || oldIndex >= t.columns.length) return;
      final adjusted = newIndex > oldIndex ? newIndex - 1 : newIndex;
      final item = t.columns.removeAt(oldIndex);
      t.columns.insert(adjusted.clamp(0, t.columns.length), item);
      for (final r in doc.relationships) {
        if (r.sourceTableId == tableId || r.targetTableId == tableId) {
          r.waypoints.clear();
        }
      }
    }, extraContext: <String, Object?>{'tableId': tableId});
  }

  ErdRelationship createRelationship({
    String? id,
    String? name,
    required String sourceTableId,
    List<String>? sourceColumnIds,
    required String targetTableId,
    List<String>? targetColumnIds,
    ErdCardinality sourceCardinality = ErdCardinality.zeroOrMany,
    ErdCardinality targetCardinality = ErdCardinality.exactlyOne,
    bool identifying = false,
    ErdReferentialAction onDelete = ErdReferentialAction.noAction,
    ErdReferentialAction onUpdate = ErdReferentialAction.noAction,
  }) {
    final docNow = getDocument();
    if (docNow == null) throw StateError('No active ErdSchemaDocument.');
    final src = docNow.tableById(sourceTableId);
    final tgt = docNow.tableById(targetTableId);
    if (src == null || tgt == null) {
      throw ArgumentError('Both source and target tables must exist.');
    }
    final relId = id ?? _nextId('rel');
    mutate(
      'relationship.create',
      (doc) {
        final dSrc = doc.tableById(sourceTableId)!;
        final dTgt = doc.tableById(targetTableId)!;
        final tgtCols =
            targetColumnIds ?? dTgt.primaryKeyColumns.map((c) => c.id).toList();
        final srcCols = sourceColumnIds != null
            ? List<String>.of(sourceColumnIds)
            : <String>[];
        if (srcCols.isEmpty) {
          // Auto-create FK column(s) referencing target PK when omitted
          for (final tColId in tgtCols) {
            final tCol = dTgt.columnById(tColId);
            if (tCol == null) continue;
            final fkColName = '${dTgt.name}_${tCol.name}';
            final existing = dSrc.columnByName(fkColName);
            if (existing != null) {
              srcCols.add(existing.id);
            } else {
              final fkCol = ErdColumn(
                id: _nextId('col'),
                name: fkColName,
                dataType: tCol.dataType.replaceAll(
                  RegExp(r'SERIAL', caseSensitive: false),
                  'INT',
                ),
                isForeignKey: true,
                isNullable: !identifying,
              );
              dSrc.columns.add(fkCol);
              srcCols.add(fkCol.id);
            }
          }
        }
        doc.relationships.add(
          ErdRelationship(
            id: relId,
            name: name ?? 'fk_${dSrc.name}_${dTgt.name}',
            sourceTableId: sourceTableId,
            sourceColumnIds: srcCols,
            targetTableId: targetTableId,
            targetColumnIds: tgtCols,
            sourceCardinality: sourceCardinality,
            targetCardinality: targetCardinality,
            identifying: identifying,
            onDelete: onDelete,
            onUpdate: onUpdate,
          ),
        );
      },
      extraContext: <String, Object?>{
        'relationshipId': relId,
        'sourceTableId': sourceTableId,
        'targetTableId': targetTableId,
      },
    );
    return getDocument()!.relationshipById(relId)!;
  }

  /// Atomically converts an M:N link between [tableAId] and [tableBId] into an
  /// associative junction table with a composite primary key and two identifying
  /// 1:N foreign keys.
  ErdTable materializeManyToMany({
    required String tableAId,
    required String tableBId,
    String? junctionTableName,
  }) {
    final docNow = getDocument();
    if (docNow == null) throw StateError('No active ErdSchemaDocument.');
    final a = docNow.tableById(tableAId);
    final b = docNow.tableById(tableBId);
    if (a == null || b == null) {
      throw ArgumentError(
        'Both tables must exist to materialize M:N junction.',
      );
    }
    final jId = _nextId('tbl');
    mutate('relationship.materializeManyToMany', (doc) {
      final ta = doc.tableById(tableAId)!;
      final tb = doc.tableById(tableBId)!;
      final aPks = ta.primaryKeyColumns;
      final bPks = tb.primaryKeyColumns;
      final jName = junctionTableName ?? '${ta.name}_${tb.name}';
      final jCols = <ErdColumn>[];
      final fkACols = <String>[];
      final fkBCols = <String>[];

      for (final pk in aPks) {
        final col = ErdColumn(
          id: _nextId('col'),
          name: '${ta.name}_${pk.name}',
          dataType: pk.dataType.replaceAll(
            RegExp(r'SERIAL', caseSensitive: false),
            'INT',
          ),
          isPrimaryKey: true,
          isForeignKey: true,
          isNullable: false,
        );
        jCols.add(col);
        fkACols.add(col.id);
      }
      for (final pk in bPks) {
        final col = ErdColumn(
          id: _nextId('col'),
          name: '${tb.name}_${pk.name}',
          dataType: pk.dataType.replaceAll(
            RegExp(r'SERIAL', caseSensitive: false),
            'INT',
          ),
          isPrimaryKey: true,
          isForeignKey: true,
          isNullable: false,
        );
        jCols.add(col);
        fkBCols.add(col.id);
      }

      final jTable = ErdTable(
        id: jId,
        name: jName,
        schema: ta.schema,
        x: (ta.x + tb.x) / 2,
        y: (ta.y + tb.y) / 2 + 120,
        columns: jCols,
      );
      doc.tables.add(jTable);

      if (fkACols.isNotEmpty) {
        doc.relationships.add(
          ErdRelationship(
            id: _nextId('rel'),
            name: 'fk_${jName}_${ta.name}',
            sourceTableId: jId,
            sourceColumnIds: fkACols,
            targetTableId: ta.id,
            targetColumnIds: aPks.map((c) => c.id).toList(),
            sourceCardinality: ErdCardinality.zeroOrMany,
            targetCardinality: ErdCardinality.exactlyOne,
            identifying: true,
            onDelete: ErdReferentialAction.cascade,
          ),
        );
      }
      if (fkBCols.isNotEmpty) {
        doc.relationships.add(
          ErdRelationship(
            id: _nextId('rel'),
            name: 'fk_${jName}_${tb.name}',
            sourceTableId: jId,
            sourceColumnIds: fkBCols,
            targetTableId: tb.id,
            targetColumnIds: bPks.map((c) => c.id).toList(),
            sourceCardinality: ErdCardinality.zeroOrMany,
            targetCardinality: ErdCardinality.exactlyOne,
            identifying: true,
            onDelete: ErdReferentialAction.cascade,
          ),
        );
      }
    }, extraContext: <String, Object?>{'junctionTableId': jId});
    return getDocument()!.tableById(jId)!;
  }

  void updateRelationship(
    String relationshipId, {
    String? name,
    ErdCardinality? sourceCardinality,
    ErdCardinality? targetCardinality,
    bool? identifying,
    ErdReferentialAction? onDelete,
    ErdReferentialAction? onUpdate,
  }) {
    mutate('relationship.update', (doc) {
      final r = doc.relationshipById(relationshipId);
      if (r == null) return;
      if (name != null) r.name = name.isEmpty ? null : name;
      if (sourceCardinality != null) r.sourceCardinality = sourceCardinality;
      if (targetCardinality != null) r.targetCardinality = targetCardinality;
      if (identifying != null) r.identifying = identifying;
      if (onDelete != null) r.onDelete = onDelete;
      if (onUpdate != null) r.onUpdate = onUpdate;
    }, extraContext: <String, Object?>{'relationshipId': relationshipId});
  }

  void deleteRelationship(String relationshipId) {
    mutate(
      'relationship.delete',
      (doc) => doc.relationships.removeWhere((r) => r.id == relationshipId),
      extraContext: <String, Object?>{'relationshipId': relationshipId},
    );
  }

  ErdIndex addIndex(
    String tableId, {
    required String name,
    required List<String> columnIds,
    bool isUnique = false,
    String? method,
    String? whereClause,
  }) {
    final idxId = _nextId('idx');
    mutate('index.add', (doc) {
      final t = doc.tableById(tableId);
      if (t == null) return;
      t.indexes.add(
        ErdIndex(
          id: idxId,
          name: name,
          columnIds: columnIds,
          isUnique: isUnique,
          method: method,
          whereClause: whereClause,
        ),
      );
    });
    return getDocument()!
        .tableById(tableId)!
        .indexes
        .firstWhere((i) => i.id == idxId);
  }

  void removeIndex(String tableId, String indexId) {
    mutate('index.remove', (doc) {
      doc.tableById(tableId)?.indexes.removeWhere((i) => i.id == indexId);
    });
  }

  ErdCheckConstraint addCheckConstraint(
    String tableId, {
    required String name,
    required String expression,
  }) {
    final chkId = _nextId('chk');
    mutate('check.add', (doc) {
      doc
          .tableById(tableId)
          ?.checks
          .add(
            ErdCheckConstraint(id: chkId, name: name, expression: expression),
          );
    });
    return getDocument()!
        .tableById(tableId)!
        .checks
        .firstWhere((c) => c.id == chkId);
  }

  void removeCheckConstraint(String tableId, String checkId) {
    mutate('check.remove', (doc) {
      doc.tableById(tableId)?.checks.removeWhere((c) => c.id == checkId);
    });
  }

  ErdNote createNote({
    String? id,
    required String text,
    required double x,
    required double y,
  }) {
    final noteId = id ?? _nextId('note');
    mutate('note.create', (doc) {
      doc.notes.add(ErdNote(id: noteId, text: text, x: x, y: y));
    });
    return getDocument()!.noteById(noteId)!;
  }

  void updateNote(String noteId, {String? text, String? colorHex}) {
    mutate('note.update', (doc) {
      final n = doc.noteById(noteId);
      if (n == null) return;
      if (text != null) n.text = text;
      if (colorHex != null) n.colorHex = colorHex.isEmpty ? null : colorHex;
    });
  }

  void deleteNote(String noteId) {
    mutate(
      'note.delete',
      (doc) => doc.notes.removeWhere((n) => n.id == noteId),
    );
  }

  ErdGroup createGroup({
    String? id,
    required String name,
    required double x,
    required double y,
    double width = 460,
    double height = 340,
  }) {
    final groupId = id ?? _nextId('grp');
    mutate('group.create', (doc) {
      doc.groups.add(
        ErdGroup(
          id: groupId,
          name: name,
          x: x,
          y: y,
          width: width,
          height: height,
        ),
      );
    });
    return getDocument()!.groupById(groupId)!;
  }

  void deleteGroup(String groupId) {
    mutate(
      'group.delete',
      (doc) => doc.groups.removeWhere((g) => g.id == groupId),
    );
  }

  void setModelingMode(ErdModelingMode mode) {
    mutate('mode.set', (doc) => doc.modelingMode = mode);
  }
}
