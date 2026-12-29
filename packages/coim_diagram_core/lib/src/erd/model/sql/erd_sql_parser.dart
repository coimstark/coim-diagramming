import '../model/erd_model.dart';

/// Severity level for SQL DDL parsing diagnostics.
enum ErdDiagnosticSeverity { info, warning, error }

/// Structured diagnostic emitted during SQL DDL import.
final class ErdParseDiagnostic {
  const ErdParseDiagnostic({
    required this.severity,
    required this.message,
    this.statementPreview,
  });

  final ErdDiagnosticSeverity severity;
  final String message;
  final String? statementPreview;

  @override
  String toString() => '[${severity.name}] $message';
}

/// Result returned by [ErdSqlParser.parse].
final class ErdSqlParseResult {
  const ErdSqlParseResult({required this.document, required this.diagnostics});

  final ErdSchemaDocument document;
  final List<ErdParseDiagnostic> diagnostics;
}

final class _SqlToken {
  const _SqlToken(this.value, {this.isQuoted = false, this.isString = false});
  final String value;
  final bool isQuoted;
  final bool isString;

  String get upper => isQuoted || isString ? '' : value.toUpperCase();
}

/// Dialect-aware pure-Dart SQL DDL parser supporting PostgreSQL, MySQL, SQLite,
/// and SQL Server (`CREATE SCHEMA`, `CREATE TABLE`, inline & table-level
/// `PRIMARY KEY` / composite keys / `FOREIGN KEY` / `UNIQUE` / `CHECK` /
/// `DEFAULT` / `AUTO_INCREMENT` / `SERIAL` / `IDENTITY` / `AUTOINCREMENT`,
/// `ALTER TABLE ... ADD CONSTRAINT`, `CREATE [UNIQUE] INDEX`, `COMMENT ON`).
///
/// Unrecognized dialect clauses are preserved in `vendorExtensions` with
/// structured [ErdParseDiagnostic] warnings.
class ErdSqlParser {
  const ErdSqlParser();

  ErdSqlParseResult parse(
    String sql, {
    ErdDialect dialect = ErdDialect.postgresql,
    String documentId = 'erd_doc_1',
    String documentName = 'Imported Schema',
  }) {
    final diagnostics = <ErdParseDiagnostic>[];
    final doc = ErdSchemaDocument(
      id: documentId,
      name: documentName,
      dialect: dialect,
    );
    var nextId = 1;
    String genId(String prefix) => '${prefix}_${nextId++}';

    final statements = _splitStatements(sql);
    final pendingFks = <_PendingFk>[];
    final pendingPk = <({String? schema, String table, List<String> cols})>[];

    for (final rawStmt in statements) {
      final tokens = _tokenize(rawStmt);
      if (tokens.isEmpty) continue;
      final preview = rawStmt.length > 96
          ? '${rawStmt.substring(0, 96).replaceAll('\n', ' ')}...'
          : rawStmt.replaceAll('\n', ' ');

      try {
        final kw0 = tokens[0].upper;
        if (kw0 == 'CREATE') {
          var idx = 1;
          var isUniqueIndex = false;
          if (idx < tokens.length && tokens[idx].upper == 'UNIQUE') {
            isUniqueIndex = true;
            idx++;
          }
          if (idx >= tokens.length) continue;
          final kind = tokens[idx].upper;
          if (kind == 'SCHEMA') {
            _parseCreateSchema(tokens, idx + 1, doc);
          } else if (kind == 'TABLE' ||
              (kind == 'TEMPORARY' &&
                  idx + 1 < tokens.length &&
                  tokens[idx + 1].upper == 'TABLE') ||
              (kind == 'TEMP' &&
                  idx + 1 < tokens.length &&
                  tokens[idx + 1].upper == 'TABLE')) {
            final startIdx = kind == 'TABLE' ? idx + 1 : idx + 2;
            _parseCreateTable(
              tokens,
              startIdx,
              doc,
              genId,
              pendingFks,
              diagnostics,
            );
          } else if (kind == 'INDEX' ||
              (kind == 'CLUSTERED' &&
                  idx + 1 < tokens.length &&
                  tokens[idx + 1].upper == 'INDEX') ||
              (kind == 'NONCLUSTERED' &&
                  idx + 1 < tokens.length &&
                  tokens[idx + 1].upper == 'INDEX')) {
            final startIdx = kind == 'INDEX' ? idx + 1 : idx + 2;
            _parseCreateIndex(
              tokens,
              startIdx,
              isUniqueIndex,
              doc,
              genId,
              diagnostics,
            );
          } else {
            diagnostics.add(
              ErdParseDiagnostic(
                severity: ErdDiagnosticSeverity.info,
                message: 'Preserved unsupported CREATE $kind statement.',
                statementPreview: preview,
              ),
            );
            _appendRawVendor(doc.vendorExtensions, rawStmt);
          }
        } else if (kw0 == 'ALTER' &&
            tokens.length > 2 &&
            tokens[1].upper == 'TABLE') {
          _parseAlterTable(
            tokens,
            2,
            doc,
            genId,
            pendingFks,
            pendingPk,
            diagnostics,
            rawStmt,
          );
        } else if (kw0 == 'COMMENT' &&
            tokens.length > 3 &&
            tokens[1].upper == 'ON') {
          _parseCommentOn(tokens, 2, doc);
        } else {
          if (kw0 == 'SET' ||
              kw0 == 'USE' ||
              kw0 == 'GO' ||
              kw0 == 'BEGIN' ||
              kw0 == 'COMMIT') {
            _appendRawVendor(doc.vendorExtensions, rawStmt);
          } else {
            diagnostics.add(
              ErdParseDiagnostic(
                severity: ErdDiagnosticSeverity.info,
                message: 'Preserved statement starting with "$kw0".',
                statementPreview: preview,
              ),
            );
            _appendRawVendor(doc.vendorExtensions, rawStmt);
          }
        }
      } catch (err) {
        diagnostics.add(
          ErdParseDiagnostic(
            severity: ErdDiagnosticSeverity.warning,
            message: 'Could not fully parse statement: $err',
            statementPreview: preview,
          ),
        );
        _appendRawVendor(doc.vendorExtensions, rawStmt);
      }
    }

    // Apply deferred ALTER TABLE PRIMARY KEY statements
    for (final pk in pendingPk) {
      final table = doc.tableByName(pk.table, schema: pk.schema);
      if (table == null) continue;
      for (final colName in pk.cols) {
        final col = table.columnByName(colName);
        if (col != null) {
          col.isPrimaryKey = true;
          col.isNullable = false;
        }
      }
    }

    // Resolve foreign keys after all tables exist (supports forward refs!)
    for (final fk in pendingFks) {
      final srcTable = doc.tableByName(fk.sourceTable, schema: fk.sourceSchema);
      final tgtTable = doc.tableByName(fk.targetTable, schema: fk.targetSchema);
      if (srcTable == null || tgtTable == null) {
        diagnostics.add(
          ErdParseDiagnostic(
            severity: ErdDiagnosticSeverity.warning,
            message:
                'Unresolved foreign key ${fk.name ?? ''} from ${fk.sourceTable} to ${fk.targetTable}.',
          ),
        );
        continue;
      }
      final srcColIds = <String>[];
      for (final colName in fk.sourceColumns) {
        final col = srcTable.columnByName(colName);
        if (col != null) srcColIds.add(col.id);
      }
      final tgtColIds = <String>[];
      if (fk.targetColumns.isEmpty) {
        final pkCols = tgtTable.primaryKeyColumns;
        for (final pkCol in pkCols.take(srcColIds.length)) {
          tgtColIds.add(pkCol.id);
        }
      } else {
        for (final colName in fk.targetColumns) {
          final col = tgtTable.columnByName(colName);
          if (col != null) tgtColIds.add(col.id);
        }
      }
      if (srcColIds.isEmpty || tgtColIds.isEmpty) {
        diagnostics.add(
          ErdParseDiagnostic(
            severity: ErdDiagnosticSeverity.warning,
            message:
                'Foreign key ${fk.name ?? ''} on ${srcTable.name} references unknown columns.',
          ),
        );
        continue;
      }
      final srcCols = srcColIds
          .map(srcTable.columnById)
          .whereType<ErdColumn>()
          .toList();
      final allSrcPk =
          srcCols.isNotEmpty && srcCols.every((c) => c.isPrimaryKey);
      final allSrcNotNull =
          srcCols.isNotEmpty && srcCols.every((c) => !c.isNullable);
      final isOneToOne =
          srcCols.length == 1 && (srcCols.first.isUnique || allSrcPk);

      doc.relationships.add(
        ErdRelationship(
          id: genId('rel'),
          name: fk.name ?? 'fk_${srcTable.name}_${tgtTable.name}',
          sourceTableId: srcTable.id,
          sourceColumnIds: srcColIds,
          targetTableId: tgtTable.id,
          targetColumnIds: tgtColIds,
          sourceCardinality: isOneToOne
              ? (allSrcNotNull
                    ? ErdCardinality.exactlyOne
                    : ErdCardinality.zeroOrOne)
              : ErdCardinality.zeroOrMany,
          targetCardinality: allSrcNotNull
              ? ErdCardinality.exactlyOne
              : ErdCardinality.zeroOrOne,
          identifying: allSrcPk,
          onDelete: fk.onDelete,
          onUpdate: fk.onUpdate,
        ),
      );
    }

    doc.recomputeForeignKeyFlags();

    // Assign clean default grid coordinates before explicit layout
    for (var i = 0; i < doc.tables.length; i++) {
      final col = i % 4;
      final row = i ~/ 4;
      doc.tables[i]
        ..x = 60.0 + col * 320.0
        ..y = 60.0 + row * 280.0;
    }

    return ErdSqlParseResult(document: doc, diagnostics: diagnostics);
  }

  void _parseCreateSchema(
    List<_SqlToken> tokens,
    int idx,
    ErdSchemaDocument doc,
  ) {
    if (idx + 2 < tokens.length &&
        tokens[idx].upper == 'IF' &&
        tokens[idx + 1].upper == 'NOT' &&
        tokens[idx + 2].upper == 'EXISTS') {
      idx += 3;
    }
    if (idx >= tokens.length) return;
    final name = tokens[idx].value;
    if (!doc.schemas.any((s) => s.name.toLowerCase() == name.toLowerCase())) {
      doc.schemas.add(ErdSchemaNamespace(name: name));
    }
  }

  void _parseCreateTable(
    List<_SqlToken> tokens,
    int idx,
    ErdSchemaDocument doc,
    String Function(String prefix) genId,
    List<_PendingFk> pendingFks,
    List<ErdParseDiagnostic> diagnostics,
  ) {
    if (idx + 2 < tokens.length &&
        tokens[idx].upper == 'IF' &&
        tokens[idx + 1].upper == 'NOT' &&
        tokens[idx + 2].upper == 'EXISTS') {
      idx += 3;
    }
    final (schema, tableName, afterName) = _readQualifiedName(tokens, idx);
    final openParen = _findToken(tokens, '(', start: afterName);
    if (openParen == -1) return;
    final closeParen = _findMatchingParen(tokens, openParen);
    if (closeParen == -1) {
      throw const FormatException('Unclosed parenthesis in CREATE TABLE');
    }

    final table = ErdTable(id: genId('tbl'), name: tableName, schema: schema);
    if (schema != null &&
        !doc.schemas.any((s) => s.name.toLowerCase() == schema.toLowerCase())) {
      doc.schemas.add(ErdSchemaNamespace(name: schema));
    }

    final bodyTokens = tokens.sublist(openParen + 1, closeParen);
    final items = _splitTopLevelCommas(bodyTokens);
    for (final item in items) {
      if (item.isEmpty) continue;
      final head = item[0].upper;
      if (head == 'CONSTRAINT' ||
          head == 'PRIMARY' ||
          head == 'FOREIGN' ||
          head == 'UNIQUE' ||
          head == 'CHECK' ||
          head == 'KEY' ||
          head == 'INDEX' ||
          head == 'FULLTEXT') {
        _parseTableConstraint(item, table, genId, pendingFks, diagnostics);
      } else {
        _parseColumnDefinition(item, table, genId, pendingFks);
      }
    }

    // Preserve trailing table options (e.g. ENGINE=InnoDB DEFAULT CHARSET=utf8mb4)
    if (closeParen + 1 < tokens.length) {
      final trailing = tokens.sublist(closeParen + 1);
      final trailingStr = _joinTokens(trailing);
      if (trailingStr.isNotEmpty) {
        table.vendorExtensions['tableOptions'] = trailingStr;
        final commentIdx = trailing.indexWhere((t) => t.upper == 'COMMENT');
        if (commentIdx != -1 && commentIdx + 1 < trailing.length) {
          final next = trailing[commentIdx + 1];
          if (next.value == '=' && commentIdx + 2 < trailing.length) {
            table.comment = trailing[commentIdx + 2].value;
          } else {
            table.comment = next.value;
          }
        }
      }
    }

    doc.tables.add(table);
  }

  void _parseTableConstraint(
    List<_SqlToken> tokens,
    ErdTable table,
    String Function(String prefix) genId,
    List<_PendingFk> pendingFks,
    List<ErdParseDiagnostic> diagnostics,
  ) {
    var idx = 0;
    String? constraintName;
    if (tokens[idx].upper == 'CONSTRAINT') {
      idx++;
      if (idx < tokens.length) {
        constraintName = tokens[idx].value;
        idx++;
      }
    }
    if (idx >= tokens.length) return;
    final kind = tokens[idx].upper;

    if (kind == 'PRIMARY' &&
        idx + 1 < tokens.length &&
        tokens[idx + 1].upper == 'KEY') {
      idx += 2;
      if (idx < tokens.length &&
          (tokens[idx].upper == 'CLUSTERED' ||
              tokens[idx].upper == 'NONCLUSTERED')) {
        idx++;
      }
      final pOpen = _findToken(tokens, '(', start: idx);
      if (pOpen != -1) {
        final pClose = _findMatchingParen(tokens, pOpen);
        final cols = _extractColumnList(tokens.sublist(pOpen + 1, pClose));
        for (final name in cols) {
          final col = table.columnByName(name);
          if (col != null) {
            col.isPrimaryKey = true;
            col.isNullable = false;
          }
        }
      }
    } else if (kind == 'FOREIGN' &&
        idx + 1 < tokens.length &&
        tokens[idx + 1].upper == 'KEY') {
      idx += 2;
      final srcOpen = _findToken(tokens, '(', start: idx);
      if (srcOpen == -1) return;
      final srcClose = _findMatchingParen(tokens, srcOpen);
      final srcCols = _extractColumnList(tokens.sublist(srcOpen + 1, srcClose));
      final refIdx = _findKeyword(tokens, 'REFERENCES', start: srcClose + 1);
      if (refIdx == -1) return;
      final (tgtSchema, tgtTable, afterTgt) = _readQualifiedName(
        tokens,
        refIdx + 1,
      );
      final tgtCols = <String>[];
      var actionsStart = afterTgt;
      if (afterTgt < tokens.length && tokens[afterTgt].value == '(') {
        final tClose = _findMatchingParen(tokens, afterTgt);
        tgtCols.addAll(
          _extractColumnList(tokens.sublist(afterTgt + 1, tClose)),
        );
        actionsStart = tClose + 1;
      }
      final (onDelete, onUpdate) = _parseRefActions(
        tokens.sublist(actionsStart),
      );
      pendingFks.add(
        _PendingFk(
          name: constraintName,
          sourceSchema: table.schema,
          sourceTable: table.name,
          sourceColumns: srcCols,
          targetSchema: tgtSchema,
          targetTable: tgtTable,
          targetColumns: tgtCols,
          onDelete: onDelete,
          onUpdate: onUpdate,
        ),
      );
    } else if (kind == 'UNIQUE') {
      idx++;
      if (idx < tokens.length &&
          (tokens[idx].upper == 'KEY' ||
              tokens[idx].upper == 'INDEX' ||
              tokens[idx].upper == 'CLUSTERED' ||
              tokens[idx].upper == 'NONCLUSTERED')) {
        idx++;
      }
      final pOpen = _findToken(tokens, '(', start: idx);
      if (pOpen != -1) {
        final pClose = _findMatchingParen(tokens, pOpen);
        final cols = _extractColumnList(tokens.sublist(pOpen + 1, pClose));
        if (cols.length == 1) {
          table.columnByName(cols.first)?.isUnique = true;
        } else if (cols.length > 1) {
          final colIds = cols
              .map((name) => table.columnByName(name)?.id)
              .whereType<String>()
              .toList();
          if (colIds.isNotEmpty) {
            table.uniqueConstraints.add(colIds);
          }
        }
      }
    } else if (kind == 'CHECK') {
      final pOpen = _findToken(tokens, '(', start: idx + 1);
      if (pOpen != -1) {
        final pClose = _findMatchingParen(tokens, pOpen);
        final expr = _joinTokens(tokens.sublist(pOpen + 1, pClose));
        table.checks.add(
          ErdCheckConstraint(
            id: genId('chk'),
            name:
                constraintName ??
                'chk_${table.name}_${table.checks.length + 1}',
            expression: expr,
          ),
        );
      }
    } else if (kind == 'KEY' || kind == 'INDEX' || kind == 'FULLTEXT') {
      idx++;
      String? idxName;
      if (idx < tokens.length && tokens[idx].value != '(') {
        idxName = tokens[idx].value;
        idx++;
      }
      final pOpen = _findToken(tokens, '(', start: idx);
      if (pOpen != -1) {
        final pClose = _findMatchingParen(tokens, pOpen);
        final cols = _extractColumnList(tokens.sublist(pOpen + 1, pClose));
        final colIds = cols
            .map((name) => table.columnByName(name)?.id)
            .whereType<String>()
            .toList();
        if (colIds.isNotEmpty) {
          table.indexes.add(
            ErdIndex(
              id: genId('idx'),
              name: idxName ?? 'idx_${table.name}_${table.indexes.length + 1}',
              columnIds: colIds,
            ),
          );
        }
      }
    } else {
      diagnostics.add(
        ErdParseDiagnostic(
          severity: ErdDiagnosticSeverity.info,
          message: 'Preserved unknown constraint "$kind" on ${table.name}.',
        ),
      );
      table.vendorExtensions['unknownConstraint_${table.vendorExtensions.length}'] =
          _joinTokens(tokens);
    }
  }

  void _parseColumnDefinition(
    List<_SqlToken> tokens,
    ErdTable table,
    String Function(String prefix) genId,
    List<_PendingFk> pendingFks,
  ) {
    final name = tokens[0].value;
    if (tokens.length < 2) {
      table.columns.add(
        ErdColumn(id: genId('col'), name: name, dataType: 'TEXT'),
      );
      return;
    }

    // Read type until a column-constraint keyword is encountered
    const stopKeywords = <String>{
      'NOT',
      'NULL',
      'PRIMARY',
      'UNIQUE',
      'DEFAULT',
      'REFERENCES',
      'CHECK',
      'AUTO_INCREMENT',
      'AUTOINCREMENT',
      'IDENTITY',
      'CONSTRAINT',
      'COLLATE',
      'COMMENT',
      'GENERATED',
      'UNSIGNED',
      'ON',
    };
    var idx = 1;
    final typeParts = <String>[];
    var isUnsigned = false;
    while (idx < tokens.length) {
      final t = tokens[idx];
      if (!t.isQuoted && !t.isString && stopKeywords.contains(t.upper)) {
        if (t.upper == 'UNSIGNED') {
          isUnsigned = true;
          idx++;
          continue;
        }
        break;
      }
      if (t.value == '(') {
        final close = _findMatchingParen(tokens, idx);
        if (close != -1) {
          final inner = tokens
              .sublist(idx + 1, close)
              .map((tk) => tk.isString ? "'${tk.value}'" : tk.value)
              .join('');
          typeParts.add('($inner)');
          idx = close + 1;
          continue;
        }
      }
      if (t.value == '[') {
        typeParts.add('[]');
        idx++;
        if (idx < tokens.length && tokens[idx].value == ']') idx++;
        continue;
      }
      typeParts.add(t.value);
      idx++;
    }
    var dataType = typeParts
        .join(' ')
        .replaceAll(' (', '(')
        .replaceAll(' []', '[]');
    if (isUnsigned) dataType = '$dataType UNSIGNED';
    if (dataType.isEmpty) dataType = 'TEXT';

    final upperType = dataType.toUpperCase();
    final col = ErdColumn(
      id: genId('col'),
      name: name,
      dataType: dataType,
      isAutoIncrement:
          upperType == 'SERIAL' ||
          upperType == 'BIGSERIAL' ||
          upperType == 'SMALLSERIAL',
    );

    // Parse remaining inline column constraints
    while (idx < tokens.length) {
      final kw = tokens[idx].upper;
      if (kw == 'CONSTRAINT') {
        idx += 2;
        continue;
      }
      if (kw == 'NOT' &&
          idx + 1 < tokens.length &&
          tokens[idx + 1].upper == 'NULL') {
        col.isNullable = false;
        idx += 2;
      } else if (kw == 'NULL') {
        col.isNullable = true;
        idx++;
      } else if (kw == 'PRIMARY' &&
          idx + 1 < tokens.length &&
          tokens[idx + 1].upper == 'KEY') {
        col.isPrimaryKey = true;
        col.isNullable = false;
        idx += 2;
      } else if (kw == 'UNIQUE') {
        col.isUnique = true;
        idx++;
        if (idx < tokens.length && tokens[idx].upper == 'KEY') idx++;
      } else if (kw == 'AUTO_INCREMENT' || kw == 'AUTOINCREMENT') {
        col.isAutoIncrement = true;
        idx++;
      } else if (kw == 'IDENTITY') {
        col.isAutoIncrement = true;
        idx++;
        if (idx < tokens.length && tokens[idx].value == '(') {
          final close = _findMatchingParen(tokens, idx);
          if (close != -1) {
            col.vendorExtensions['identity'] = _joinTokens(
              tokens.sublist(idx, close + 1),
            );
            idx = close + 1;
          }
        }
      } else if (kw == 'GENERATED') {
        col.isAutoIncrement = true;
        final start = idx;
        while (idx < tokens.length &&
            !const <String>{
              'NOT',
              'NULL',
              'PRIMARY',
              'UNIQUE',
              'DEFAULT',
              'REFERENCES',
              'CHECK',
            }.contains(tokens[idx].upper)) {
          idx++;
        }
        col.vendorExtensions['generated'] = _joinTokens(
          tokens.sublist(start, idx),
        );
      } else if (kw == 'DEFAULT') {
        idx++;
        if (idx < tokens.length) {
          if (tokens[idx].value == '(') {
            final close = _findMatchingParen(tokens, idx);
            col.defaultValue = _joinTokens(tokens.sublist(idx, close + 1));
            idx = close + 1;
          } else if (idx + 1 < tokens.length && tokens[idx + 1].value == '(') {
            final close = _findMatchingParen(tokens, idx + 1);
            col.defaultValue = _joinTokens(tokens.sublist(idx, close + 1));
            idx = close + 1;
          } else {
            final tok = tokens[idx++];
            col.defaultValue = tok.isString ? "'${tok.value}'" : tok.value;
          }
        }
      } else if (kw == 'REFERENCES') {
        final (tgtSchema, tgtTable, afterTgt) = _readQualifiedName(
          tokens,
          idx + 1,
        );
        final tgtCols = <String>[];
        idx = afterTgt;
        if (idx < tokens.length && tokens[idx].value == '(') {
          final close = _findMatchingParen(tokens, idx);
          tgtCols.addAll(_extractColumnList(tokens.sublist(idx + 1, close)));
          idx = close + 1;
        }
        final actionStart = idx;
        while (idx < tokens.length) {
          final tk = tokens[idx].upper;
          if (tk == 'NULL' &&
              idx > actionStart &&
              tokens[idx - 1].upper == 'SET') {
            idx++;
            continue;
          }
          if (const <String>{
            'NOT',
            'NULL',
            'PRIMARY',
            'UNIQUE',
            'DEFAULT',
            'CHECK',
            'COMMENT',
            'COLLATE',
          }.contains(tk)) {
            break;
          }
          idx++;
        }
        final (onDelete, onUpdate) = _parseRefActions(
          tokens.sublist(actionStart, idx),
        );
        pendingFks.add(
          _PendingFk(
            sourceSchema: table.schema,
            sourceTable: table.name,
            sourceColumns: <String>[col.name],
            targetSchema: tgtSchema,
            targetTable: tgtTable,
            targetColumns: tgtCols,
            onDelete: onDelete,
            onUpdate: onUpdate,
          ),
        );
      } else if (kw == 'CHECK') {
        idx++;
        if (idx < tokens.length && tokens[idx].value == '(') {
          final close = _findMatchingParen(tokens, idx);
          table.checks.add(
            ErdCheckConstraint(
              id: genId('chk'),
              name: 'chk_${table.name}_${col.name}',
              expression: _joinTokens(tokens.sublist(idx + 1, close)),
            ),
          );
          idx = close + 1;
        }
      } else if (kw == 'COMMENT') {
        idx++;
        if (idx < tokens.length) {
          col.comment = tokens[idx++].value;
        }
      } else {
        idx++;
      }
    }

    table.columns.add(col);
  }

  void _parseCreateIndex(
    List<_SqlToken> tokens,
    int idx,
    bool isUnique,
    ErdSchemaDocument doc,
    String Function(String prefix) genId,
    List<ErdParseDiagnostic> diagnostics,
  ) {
    if (idx + 2 < tokens.length &&
        tokens[idx].upper == 'IF' &&
        tokens[idx + 1].upper == 'NOT' &&
        tokens[idx + 2].upper == 'EXISTS') {
      idx += 3;
    }
    if (idx >= tokens.length) return;
    final idxName = tokens[idx++].value;
    final onPos = _findKeyword(tokens, 'ON', start: idx);
    if (onPos == -1) return;
    final (schema, tableName, afterTable) = _readQualifiedName(
      tokens,
      onPos + 1,
    );
    final table = doc.tableByName(tableName, schema: schema);
    if (table == null) {
      diagnostics.add(
        ErdParseDiagnostic(
          severity: ErdDiagnosticSeverity.warning,
          message: 'CREATE INDEX $idxName references unknown table $tableName.',
        ),
      );
      return;
    }

    String? method;
    var scan = afterTable;
    if (scan + 1 < tokens.length && tokens[scan].upper == 'USING') {
      method = tokens[scan + 1].value.toUpperCase();
      scan += 2;
    }
    final pOpen = _findToken(tokens, '(', start: scan);
    if (pOpen == -1) return;
    final pClose = _findMatchingParen(tokens, pOpen);
    final cols = _extractColumnList(tokens.sublist(pOpen + 1, pClose));
    final colIds = cols
        .map((c) => table.columnByName(c)?.id)
        .whereType<String>()
        .toList();
    String? whereClause;
    final whereIdx = _findKeyword(tokens, 'WHERE', start: pClose + 1);
    if (whereIdx != -1) {
      whereClause = _joinTokens(tokens.sublist(whereIdx + 1));
    }

    table.indexes.add(
      ErdIndex(
        id: genId('idx'),
        name: idxName,
        columnIds: colIds,
        isUnique: isUnique,
        method: method,
        whereClause: whereClause,
      ),
    );
  }

  void _parseAlterTable(
    List<_SqlToken> tokens,
    int idx,
    ErdSchemaDocument doc,
    String Function(String prefix) genId,
    List<_PendingFk> pendingFks,
    List<({String? schema, String table, List<String> cols})> pendingPk,
    List<ErdParseDiagnostic> diagnostics,
    String rawStmt,
  ) {
    final (schema, tableName, afterTable) = _readQualifiedName(tokens, idx);
    final addIdx = _findKeyword(tokens, 'ADD', start: afterTable);
    if (addIdx == -1) {
      _appendRawVendor(doc.vendorExtensions, rawStmt);
      return;
    }
    var cur = addIdx + 1;
    String? constraintName;
    if (cur < tokens.length && tokens[cur].upper == 'CONSTRAINT') {
      cur++;
      if (cur < tokens.length) {
        constraintName = tokens[cur++].value;
      }
    }
    if (cur >= tokens.length) return;
    final kind = tokens[cur].upper;
    if (kind == 'FOREIGN' &&
        cur + 1 < tokens.length &&
        tokens[cur + 1].upper == 'KEY') {
      final srcOpen = _findToken(tokens, '(', start: cur + 2);
      if (srcOpen == -1) return;
      final srcClose = _findMatchingParen(tokens, srcOpen);
      final srcCols = _extractColumnList(tokens.sublist(srcOpen + 1, srcClose));
      final refIdx = _findKeyword(tokens, 'REFERENCES', start: srcClose + 1);
      if (refIdx == -1) return;
      final (tgtSchema, tgtTable, afterTgt) = _readQualifiedName(
        tokens,
        refIdx + 1,
      );
      final tgtCols = <String>[];
      var actionsStart = afterTgt;
      if (afterTgt < tokens.length && tokens[afterTgt].value == '(') {
        final tClose = _findMatchingParen(tokens, afterTgt);
        tgtCols.addAll(
          _extractColumnList(tokens.sublist(afterTgt + 1, tClose)),
        );
        actionsStart = tClose + 1;
      }
      final (onDelete, onUpdate) = _parseRefActions(
        tokens.sublist(actionsStart),
      );
      pendingFks.add(
        _PendingFk(
          name: constraintName,
          sourceSchema: schema,
          sourceTable: tableName,
          sourceColumns: srcCols,
          targetSchema: tgtSchema,
          targetTable: tgtTable,
          targetColumns: tgtCols,
          onDelete: onDelete,
          onUpdate: onUpdate,
        ),
      );
    } else if (kind == 'PRIMARY' &&
        cur + 1 < tokens.length &&
        tokens[cur + 1].upper == 'KEY') {
      final pOpen = _findToken(tokens, '(', start: cur + 2);
      if (pOpen != -1) {
        final pClose = _findMatchingParen(tokens, pOpen);
        pendingPk.add((
          schema: schema,
          table: tableName,
          cols: _extractColumnList(tokens.sublist(pOpen + 1, pClose)),
        ));
      }
    } else if (kind == 'UNIQUE') {
      final pOpen = _findToken(tokens, '(', start: cur + 1);
      final table = doc.tableByName(tableName, schema: schema);
      if (pOpen != -1 && table != null) {
        final pClose = _findMatchingParen(tokens, pOpen);
        final cols = _extractColumnList(tokens.sublist(pOpen + 1, pClose));
        if (cols.length == 1) {
          table.columnByName(cols.first)?.isUnique = true;
        } else if (cols.length > 1) {
          final colIds = cols
              .map((n) => table.columnByName(n)?.id)
              .whereType<String>()
              .toList();
          if (colIds.isNotEmpty) table.uniqueConstraints.add(colIds);
        }
      }
    } else if (kind == 'CHECK') {
      final pOpen = _findToken(tokens, '(', start: cur + 1);
      final table = doc.tableByName(tableName, schema: schema);
      if (pOpen != -1 && table != null) {
        final pClose = _findMatchingParen(tokens, pOpen);
        table.checks.add(
          ErdCheckConstraint(
            id: genId('chk'),
            name:
                constraintName ??
                'chk_${table.name}_${table.checks.length + 1}',
            expression: _joinTokens(tokens.sublist(pOpen + 1, pClose)),
          ),
        );
      }
    } else {
      diagnostics.add(
        ErdParseDiagnostic(
          severity: ErdDiagnosticSeverity.info,
          message: 'Preserved ALTER TABLE $tableName clause.',
        ),
      );
      _appendRawVendor(doc.vendorExtensions, rawStmt);
    }
  }

  void _parseCommentOn(List<_SqlToken> tokens, int idx, ErdSchemaDocument doc) {
    final target = tokens[idx].upper;
    final isPos = _findKeyword(tokens, 'IS', start: idx + 1);
    if (isPos == -1 || isPos + 1 >= tokens.length) return;
    final commentText = tokens[isPos + 1].value;
    if (target == 'TABLE') {
      final (schema, tableName, _) = _readQualifiedName(tokens, idx + 1);
      doc.tableByName(tableName, schema: schema)?.comment = commentText;
    } else if (target == 'COLUMN') {
      final parts = <String>[];
      var i = idx + 1;
      while (i < isPos) {
        if (tokens[i].value != '.') parts.add(tokens[i].value);
        i++;
      }
      if (parts.length == 2) {
        doc.tableByName(parts[0])?.columnByName(parts[1])?.comment =
            commentText;
      } else if (parts.length >= 3) {
        doc
                .tableByName(parts[1], schema: parts[0])
                ?.columnByName(parts[2])
                ?.comment =
            commentText;
      }
    }
  }

  (ErdReferentialAction, ErdReferentialAction) _parseRefActions(
    List<_SqlToken> tokens,
  ) {
    var onDelete = ErdReferentialAction.noAction;
    var onUpdate = ErdReferentialAction.noAction;
    for (var i = 0; i < tokens.length - 2; i++) {
      if (tokens[i].upper == 'ON') {
        final which = tokens[i + 1].upper;
        final action = _readAction(tokens, i + 2);
        if (which == 'DELETE') onDelete = action;
        if (which == 'UPDATE') onUpdate = action;
      }
    }
    return (onDelete, onUpdate);
  }

  ErdReferentialAction _readAction(List<_SqlToken> tokens, int idx) {
    final a = tokens[idx].upper;
    if (a == 'CASCADE') return ErdReferentialAction.cascade;
    if (a == 'RESTRICT') return ErdReferentialAction.restrict;
    if (a == 'SET' && idx + 1 < tokens.length) {
      final b = tokens[idx + 1].upper;
      if (b == 'NULL') return ErdReferentialAction.setNull;
      if (b == 'DEFAULT') return ErdReferentialAction.setDefault;
    }
    return ErdReferentialAction.noAction;
  }

  (String?, String, int) _readQualifiedName(List<_SqlToken> tokens, int idx) {
    final first = tokens[idx].value;
    if (idx + 2 < tokens.length && tokens[idx + 1].value == '.') {
      return (first, tokens[idx + 2].value, idx + 3);
    }
    return (null, first, idx + 1);
  }

  List<String> _extractColumnList(List<_SqlToken> tokens) {
    final items = _splitTopLevelCommas(tokens);
    final names = <String>[];
    for (final item in items) {
      if (item.isEmpty) continue;
      // Strip optional ASC/DESC or length prefix like col(100)
      names.add(item.first.value);
    }
    return names;
  }

  List<String> _splitStatements(String sql) {
    final out = <String>[];
    final buf = StringBuffer();
    var inSingle = false;
    var inDouble = false;
    var inBacktick = false;
    var inBracket = false;
    var inLineComment = false;
    var inBlockComment = false;

    for (var i = 0; i < sql.length; i++) {
      final ch = sql[i];
      final next = i + 1 < sql.length ? sql[i + 1] : '';

      if (inLineComment) {
        if (ch == '\n') {
          inLineComment = false;
          buf.write(ch);
        }
        continue;
      }
      if (inBlockComment) {
        if (ch == '*' && next == '/') {
          inBlockComment = false;
          i++;
        }
        continue;
      }
      if (inSingle) {
        buf.write(ch);
        if (ch == "'" && next == "'") {
          buf.write(next);
          i++;
        } else if (ch == "'") {
          inSingle = false;
        }
        continue;
      }
      if (inDouble) {
        buf.write(ch);
        if (ch == '"') inDouble = false;
        continue;
      }
      if (inBacktick) {
        buf.write(ch);
        if (ch == '`') inBacktick = false;
        continue;
      }
      if (inBracket) {
        buf.write(ch);
        if (ch == ']') inBracket = false;
        continue;
      }

      if (ch == '-' && next == '-') {
        inLineComment = true;
        i++;
        continue;
      }
      if (ch == '/' && next == '*') {
        inBlockComment = true;
        i++;
        continue;
      }
      if (ch == "'") {
        inSingle = true;
        buf.write(ch);
      } else if (ch == '"') {
        inDouble = true;
        buf.write(ch);
      } else if (ch == '`') {
        inBacktick = true;
        buf.write(ch);
      } else if (ch == '[') {
        inBracket = true;
        buf.write(ch);
      } else if (ch == ';') {
        final stmt = buf.toString().trim();
        if (stmt.isNotEmpty) out.add(stmt);
        buf.clear();
      } else {
        buf.write(ch);
      }
    }
    final tail = buf.toString().trim();
    if (tail.isNotEmpty) out.add(tail);
    return out;
  }

  List<_SqlToken> _tokenize(String stmt) {
    final tokens = <_SqlToken>[];
    var i = 0;
    while (i < stmt.length) {
      final ch = stmt[i];
      if (ch.trim().isEmpty) {
        i++;
        continue;
      }
      if (ch == '"' || ch == '`') {
        final quote = ch;
        i++;
        final sb = StringBuffer();
        while (i < stmt.length) {
          if (stmt[i] == quote) {
            if (i + 1 < stmt.length && stmt[i + 1] == quote) {
              sb.write(quote);
              i += 2;
              continue;
            }
            i++;
            break;
          }
          sb.write(stmt[i++]);
        }
        tokens.add(_SqlToken(sb.toString(), isQuoted: true));
      } else if (ch == '[') {
        i++;
        final sb = StringBuffer();
        while (i < stmt.length && stmt[i] != ']') {
          sb.write(stmt[i++]);
        }
        if (i < stmt.length) i++;
        tokens.add(_SqlToken(sb.toString(), isQuoted: true));
      } else if (ch == "'") {
        i++;
        final sb = StringBuffer();
        while (i < stmt.length) {
          if (stmt[i] == "'") {
            if (i + 1 < stmt.length && stmt[i + 1] == "'") {
              sb.write("'");
              i += 2;
              continue;
            }
            i++;
            break;
          }
          sb.write(stmt[i++]);
        }
        tokens.add(_SqlToken(sb.toString(), isString: true));
      } else if ('(),.=<>!+-*/'.contains(ch)) {
        if ((ch == '<' || ch == '>' || ch == '!' || ch == ':') &&
            i + 1 < stmt.length &&
            (stmt[i + 1] == '=' || stmt[i + 1] == '>' || stmt[i + 1] == ':')) {
          tokens.add(_SqlToken(stmt.substring(i, i + 2)));
          i += 2;
        } else {
          tokens.add(_SqlToken(ch));
          i++;
        }
      } else {
        final start = i;
        while (i < stmt.length &&
            stmt[i].trim().isNotEmpty &&
            !'(),.=<>!+-*/"\'`[]'.contains(stmt[i])) {
          i++;
        }
        tokens.add(_SqlToken(stmt.substring(start, i)));
      }
    }
    return tokens;
  }

  int _findToken(List<_SqlToken> tokens, String value, {int start = 0}) {
    for (var i = start; i < tokens.length; i++) {
      if (!tokens[i].isQuoted &&
          !tokens[i].isString &&
          tokens[i].value == value) {
        return i;
      }
    }
    return -1;
  }

  int _findKeyword(List<_SqlToken> tokens, String upperKw, {int start = 0}) {
    for (var i = start; i < tokens.length; i++) {
      if (tokens[i].upper == upperKw) return i;
    }
    return -1;
  }

  int _findMatchingParen(List<_SqlToken> tokens, int openIdx) {
    var depth = 0;
    for (var i = openIdx; i < tokens.length; i++) {
      if (tokens[i].isQuoted || tokens[i].isString) continue;
      if (tokens[i].value == '(') depth++;
      if (tokens[i].value == ')') {
        depth--;
        if (depth == 0) return i;
      }
    }
    return -1;
  }

  List<List<_SqlToken>> _splitTopLevelCommas(List<_SqlToken> tokens) {
    final result = <List<_SqlToken>>[];
    var current = <_SqlToken>[];
    var depth = 0;
    for (final tk in tokens) {
      if (!tk.isQuoted && !tk.isString) {
        if (tk.value == '(') depth++;
        if (tk.value == ')') depth = depth > 0 ? depth - 1 : 0;
        if (tk.value == ',' && depth == 0) {
          result.add(current);
          current = <_SqlToken>[];
          continue;
        }
      }
      current.add(tk);
    }
    if (current.isNotEmpty) result.add(current);
    return result;
  }

  String _joinTokens(List<_SqlToken> tokens) {
    final buf = StringBuffer();
    for (var i = 0; i < tokens.length; i++) {
      final tk = tokens[i];
      final prev = i > 0 ? tokens[i - 1] : null;
      final repr = tk.isString
          ? "'${tk.value.replaceAll("'", "''")}'"
          : tk.value;
      final noSpace =
          prev == null ||
          tk.value == ',' ||
          tk.value == ')' ||
          tk.value == '.' ||
          tk.value == '=' ||
          prev.value == '(' ||
          prev.value == '.' ||
          prev.value == '=' ||
          prev.value == ',';
      if (!noSpace) {
        buf.write(' ');
      }
      buf.write(repr);
    }
    return buf.toString();
  }

  void _appendRawVendor(Map<String, Object?> ext, String stmt) {
    final list =
        (ext['preservedStatements'] as List<Object?>?)
            ?.cast<String>()
            .toList() ??
        <String>[];
    list.add(stmt);
    ext['preservedStatements'] = list;
  }
}

final class _PendingFk {
  const _PendingFk({
    this.name,
    this.sourceSchema,
    required this.sourceTable,
    required this.sourceColumns,
    this.targetSchema,
    required this.targetTable,
    required this.targetColumns,
    required this.onDelete,
    required this.onUpdate,
  });

  final String? name;
  final String? sourceSchema;
  final String sourceTable;
  final List<String> sourceColumns;
  final String? targetSchema;
  final String targetTable;
  final List<String> targetColumns;
  final ErdReferentialAction onDelete;
  final ErdReferentialAction onUpdate;
}
