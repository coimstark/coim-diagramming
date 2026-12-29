import '../model/erd_model.dart';

/// Dialect-aware pure-Dart SQL DDL exporter targeting PostgreSQL, MySQL,
/// SQLite, and SQL Server while preserving vendor extension clauses and
/// emitting foreign keys via `ALTER TABLE` where supported (or inline for SQLite).
class ErdSqlExporter {
  const ErdSqlExporter();

  String export(ErdSchemaDocument doc, {ErdDialect? dialect}) {
    final target = dialect ?? doc.dialect;
    final out = StringBuffer()
      ..writeln('-- Exported by Coim ERD (${target.name})')
      ..writeln('-- Schema: ${doc.name}')
      ..writeln();

    // 1. Schemas (not applicable in SQLite)
    if (target != ErdDialect.sqlite) {
      for (final schema in doc.schemas) {
        out.writeln(
          target == ErdDialect.sqlServer
              ? 'IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = N\'${_escapeSqlString(schema.name)}\') EXEC(\'CREATE SCHEMA ${_quote(schema.name, target)}\');'
              : 'CREATE SCHEMA IF NOT EXISTS ${_quote(schema.name, target)};',
        );
      }
      if (doc.schemas.isNotEmpty) out.writeln();
    }

    // 2. Tables
    for (final table in doc.tables) {
      final qTable = _qualify(table.schema, table.name, target);
      final prefix = target == ErdDialect.sqlServer
          ? 'CREATE TABLE'
          : 'CREATE TABLE IF NOT EXISTS';
      out.writeln('$prefix $qTable (');

      final lines = <String>[];
      final pkCols = table.primaryKeyColumns;
      final compositePk = pkCols.length > 1;

      for (final col in table.columns) {
        final colBuf = StringBuffer()
          ..write('  ${_quote(col.name, target)} ${_mapType(col, target)}');
        if (!col.isNullable && !(col.isPrimaryKey && !compositePk)) {
          colBuf.write(' NOT NULL');
        }
        if (col.isPrimaryKey && !compositePk) {
          colBuf.write(' PRIMARY KEY');
        }
        if (col.isAutoIncrement) {
          final autoClause = _autoIncrementClause(col, target);
          if (autoClause.isNotEmpty) colBuf.write(' $autoClause');
        }
        if (col.isUnique && !col.isPrimaryKey) {
          colBuf.write(' UNIQUE');
        }
        if (col.defaultValue != null && col.defaultValue!.isNotEmpty) {
          colBuf.write(' DEFAULT ${col.defaultValue}');
        }
        if (target == ErdDialect.mysql &&
            col.comment != null &&
            col.comment!.isNotEmpty) {
          colBuf.write(" COMMENT '${_escapeSqlString(col.comment!)}'");
        }
        lines.add(colBuf.toString());
      }

      if (compositePk) {
        final pkList = pkCols.map((c) => _quote(c.name, target)).join(', ');
        lines.add(
          '  CONSTRAINT ${_quote('pk_${table.name}', target)} PRIMARY KEY ($pkList)',
        );
      }

      for (var i = 0; i < table.uniqueConstraints.length; i++) {
        final uqCols = table.uniqueConstraints[i]
            .map(table.columnById)
            .whereType<ErdColumn>()
            .map((c) => _quote(c.name, target))
            .join(', ');
        if (uqCols.isNotEmpty) {
          lines.add(
            '  CONSTRAINT ${_quote('uq_${table.name}_${i + 1}', target)} UNIQUE ($uqCols)',
          );
        }
      }

      for (final chk in table.checks) {
        lines.add(
          '  CONSTRAINT ${_quote(chk.name, target)} CHECK (${chk.expression})',
        );
      }

      // SQLite requires inline foreign keys inside CREATE TABLE
      if (target == ErdDialect.sqlite) {
        for (final rel in doc.relationships.where(
          (r) => r.sourceTableId == table.id,
        )) {
          final fkLine = _formatForeignKeyClause(doc, table, rel, target);
          if (fkLine != null) lines.add('  $fkLine');
        }
      }

      out.writeln(lines.join(',\n'));
      final options = table.vendorExtensions['tableOptions'];
      if (target == ErdDialect.mysql &&
          options is String &&
          options.isNotEmpty) {
        out.writeln(') $options;');
      } else {
        out.writeln(');');
      }
      out.writeln();
    }

    // 3. Indexes
    for (final table in doc.tables) {
      final qTable = _qualify(table.schema, table.name, target);
      for (final idx in table.indexes) {
        final colNames = idx.columnIds
            .map(table.columnById)
            .whereType<ErdColumn>()
            .map((c) => _quote(c.name, target))
            .join(', ');
        if (colNames.isEmpty) continue;
        final uniq = idx.isUnique ? 'UNIQUE ' : '';
        final method = (target == ErdDialect.postgresql && idx.method != null)
            ? ' USING ${idx.method}'
            : '';
        final where =
            (idx.whereClause != null &&
                idx.whereClause!.isNotEmpty &&
                target != ErdDialect.mysql)
            ? ' WHERE ${idx.whereClause}'
            : '';
        final ifNotExists =
            target == ErdDialect.postgresql || target == ErdDialect.sqlite
            ? 'IF NOT EXISTS '
            : '';
        out.writeln(
          'CREATE ${uniq}INDEX $ifNotExists${_quote(idx.name, target)} ON $qTable$method ($colNames)$where;',
        );
      }
    }

    // 4. Deferred foreign keys (PostgreSQL / MySQL / SQL Server / generic)
    if (target != ErdDialect.sqlite) {
      for (final rel in doc.relationships) {
        final src = doc.tableById(rel.sourceTableId);
        if (src == null) continue;
        final fkClause = _formatForeignKeyClause(doc, src, rel, target);
        if (fkClause == null) continue;
        final qSrc = _qualify(src.schema, src.name, target);
        out.writeln('ALTER TABLE $qSrc ADD $fkClause;');
      }
    }

    // 5. Comments (PostgreSQL)
    if (target == ErdDialect.postgresql) {
      for (final table in doc.tables) {
        final qTable = _qualify(table.schema, table.name, target);
        if (table.comment != null && table.comment!.isNotEmpty) {
          out.writeln(
            "COMMENT ON TABLE $qTable IS '${_escapeSqlString(table.comment!)}';",
          );
        }
        for (final col in table.columns) {
          if (col.comment != null && col.comment!.isNotEmpty) {
            out.writeln(
              "COMMENT ON COLUMN $qTable.${_quote(col.name, target)} IS '${_escapeSqlString(col.comment!)}';",
            );
          }
        }
      }
    }

    // 6. Preserved vendor statements
    final preserved = doc.vendorExtensions['preservedStatements'];
    if (preserved is List) {
      for (final stmt in preserved.whereType<String>()) {
        final trimmed = stmt.trim();
        if (trimmed.isNotEmpty) {
          out.writeln(trimmed.endsWith(';') ? trimmed : '$trimmed;');
        }
      }
    }

    return out.toString();
  }

  String? _formatForeignKeyClause(
    ErdSchemaDocument doc,
    ErdTable src,
    ErdRelationship rel,
    ErdDialect target,
  ) {
    final tgt = doc.tableById(rel.targetTableId);
    if (tgt == null) return null;
    final srcCols = rel.sourceColumnIds
        .map(src.columnById)
        .whereType<ErdColumn>()
        .map((c) => _quote(c.name, target))
        .toList();
    final tgtCols = rel.targetColumnIds
        .map(tgt.columnById)
        .whereType<ErdColumn>()
        .map((c) => _quote(c.name, target))
        .toList();
    if (srcCols.isEmpty || tgtCols.isEmpty) return null;

    final fkName = rel.name ?? 'fk_${src.name}_${tgt.name}';
    final buf = StringBuffer()
      ..write(
        'CONSTRAINT ${_quote(fkName, target)} FOREIGN KEY (${srcCols.join(', ')}) '
        'REFERENCES ${_qualify(tgt.schema, tgt.name, target)} (${tgtCols.join(', ')})',
      );
    final del = _formatAction(rel.onDelete);
    final upd = _formatAction(rel.onUpdate);
    if (del != null) buf.write(' ON DELETE $del');
    if (upd != null) buf.write(' ON UPDATE $upd');
    return buf.toString();
  }

  String? _formatAction(ErdReferentialAction action) => switch (action) {
    ErdReferentialAction.noAction => null,
    ErdReferentialAction.cascade => 'CASCADE',
    ErdReferentialAction.setNull => 'SET NULL',
    ErdReferentialAction.setDefault => 'SET DEFAULT',
    ErdReferentialAction.restrict => 'RESTRICT',
  };

  String _mapType(ErdColumn col, ErdDialect target) {
    final raw = col.dataType;
    final upper = raw.toUpperCase();
    if (col.isAutoIncrement && target == ErdDialect.postgresql) {
      if (upper.contains('BIG')) return 'BIGSERIAL';
      return 'SERIAL';
    }
    if (col.isAutoIncrement && target == ErdDialect.sqlite) {
      return 'INTEGER';
    }
    return raw;
  }

  String _autoIncrementClause(ErdColumn col, ErdDialect target) {
    switch (target) {
      case ErdDialect.mysql:
        return 'AUTO_INCREMENT';
      case ErdDialect.sqlite:
        return col.isPrimaryKey ? 'AUTOINCREMENT' : '';
      case ErdDialect.sqlServer:
        return (col.vendorExtensions['identity'] as String?) != null
            ? 'IDENTITY${col.vendorExtensions['identity']}'
            : 'IDENTITY(1,1)';
      case ErdDialect.postgresql:
      case ErdDialect.generic:
        return '';
    }
  }

  String _qualify(String? schema, String table, ErdDialect target) {
    if (target == ErdDialect.sqlite || schema == null || schema.isEmpty) {
      return _quote(table, target);
    }
    return '${_quote(schema, target)}.${_quote(table, target)}';
  }

  String _quote(String ident, ErdDialect target) => switch (target) {
    ErdDialect.mysql => '`$ident`',
    ErdDialect.sqlServer => '[$ident]',
    _ => '"$ident"',
  };

  String _escapeSqlString(String s) => s.replaceAll("'", "''");
}
