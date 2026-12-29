import '../model/erd_model.dart';
import '../sql/erd_sql_parser.dart';

/// Structured validation finding produced by [ErdValidator].
final class ErdValidationIssue {
  const ErdValidationIssue({
    required this.ruleId,
    required this.severity,
    required this.message,
    this.elementId,
    this.property,
    this.suggestion,
  });

  final String ruleId;
  final ErdDiagnosticSeverity severity;
  final String message;
  final String? elementId;
  final String? property;
  final String? suggestion;

  @override
  String toString() => '[$ruleId/${severity.name}] $message';
}

/// Validates structural and relational integrity of an [ErdSchemaDocument].
class ErdValidator {
  const ErdValidator();

  List<ErdValidationIssue> validate(ErdSchemaDocument doc) {
    final issues = <ErdValidationIssue>[];
    final seenTables = <String>{};

    for (final table in doc.tables) {
      final qKey = table.qualifiedName.toLowerCase();
      if (!seenTables.add(qKey)) {
        issues.add(
          ErdValidationIssue(
            ruleId: 'erd/duplicate-table',
            severity: ErdDiagnosticSeverity.error,
            message: 'Duplicate table name "${table.qualifiedName}".',
            elementId: table.id,
            property: 'name',
            suggestion: 'Rename one of the duplicate tables.',
          ),
        );
      }

      if (table.columns.isEmpty) {
        issues.add(
          ErdValidationIssue(
            ruleId: 'erd/empty-table',
            severity: ErdDiagnosticSeverity.warning,
            message: 'Table "${table.name}" has no columns.',
            elementId: table.id,
            suggestion: 'Add at least one column.',
          ),
        );
      } else if (table.primaryKeyColumns.isEmpty) {
        issues.add(
          ErdValidationIssue(
            ruleId: 'erd/missing-primary-key',
            severity: ErdDiagnosticSeverity.warning,
            message: 'Table "${table.name}" has no primary key.',
            elementId: table.id,
            suggestion: 'Mark an identifying column or composite key as PK.',
          ),
        );
      }

      final seenCols = <String>{};
      for (final col in table.columns) {
        final cKey = col.name.toLowerCase();
        if (!seenCols.add(cKey)) {
          issues.add(
            ErdValidationIssue(
              ruleId: 'erd/duplicate-column',
              severity: ErdDiagnosticSeverity.error,
              message:
                  'Duplicate column "${col.name}" in table "${table.name}".',
              elementId: table.id,
              property: col.id,
            ),
          );
        }
      }

      final seenIdx = <String>{};
      for (final idx in table.indexes) {
        final iKey = idx.name.toLowerCase();
        if (!seenIdx.add(iKey)) {
          issues.add(
            ErdValidationIssue(
              ruleId: 'erd/duplicate-index',
              severity: ErdDiagnosticSeverity.error,
              message:
                  'Duplicate index "${idx.name}" on table "${table.name}".',
              elementId: table.id,
              property: idx.id,
            ),
          );
        }
        for (final colId in idx.columnIds) {
          if (table.columnById(colId) == null) {
            issues.add(
              ErdValidationIssue(
                ruleId: 'erd/dangling-index-column',
                severity: ErdDiagnosticSeverity.error,
                message:
                    'Index "${idx.name}" references missing column id "$colId".',
                elementId: table.id,
              ),
            );
          }
        }
      }
    }

    // Relationship integrity
    final nonNullGraph = <String, List<String>>{};
    for (final rel in doc.relationships) {
      final src = doc.tableById(rel.sourceTableId);
      final tgt = doc.tableById(rel.targetTableId);
      if (src == null || tgt == null) {
        issues.add(
          ErdValidationIssue(
            ruleId: 'erd/dangling-relationship',
            severity: ErdDiagnosticSeverity.error,
            message:
                'Relationship "${rel.name ?? rel.id}" references a missing table.',
            elementId: rel.id,
          ),
        );
        continue;
      }

      if (rel.sourceColumnIds.length != rel.targetColumnIds.length) {
        issues.add(
          ErdValidationIssue(
            ruleId: 'erd/fk-arity-mismatch',
            severity: ErdDiagnosticSeverity.error,
            message:
                'Foreign key "${rel.name ?? rel.id}" has ${rel.sourceColumnIds.length} source column(s) vs ${rel.targetColumnIds.length} target column(s).',
            elementId: rel.id,
            suggestion: 'Match the number of source and target key columns.',
          ),
        );
      }

      var allNonNull = true;
      for (
        var i = 0;
        i < rel.sourceColumnIds.length && i < rel.targetColumnIds.length;
        i++
      ) {
        final sCol = src.columnById(rel.sourceColumnIds[i]);
        final tCol = tgt.columnById(rel.targetColumnIds[i]);
        if (sCol == null || tCol == null) {
          issues.add(
            ErdValidationIssue(
              ruleId: 'erd/dangling-fk-column',
              severity: ErdDiagnosticSeverity.error,
              message:
                  'Foreign key "${rel.name ?? rel.id}" references a missing column.',
              elementId: rel.id,
            ),
          );
          allNonNull = false;
          continue;
        }
        if (sCol.isNullable) allNonNull = false;
        if (!_typesCompatible(sCol.dataType, tCol.dataType)) {
          issues.add(
            ErdValidationIssue(
              ruleId: 'erd/fk-type-mismatch',
              severity: ErdDiagnosticSeverity.warning,
              message:
                  'FK column "${src.name}.${sCol.name}" (${sCol.dataType}) differs from "${tgt.name}.${tCol.name}" (${tCol.dataType}).',
              elementId: rel.id,
              suggestion: 'Align column types for referential integrity.',
            ),
          );
        }
      }

      if (allNonNull && !rel.isSelfReferencing) {
        nonNullGraph.putIfAbsent(src.id, () => <String>[]).add(tgt.id);
      }
    }

    // Detect circular non-nullable FK cycles
    final state = <String, int>{}; // 0=unvisited,1=visiting,2=done
    bool hasCycle(String id) {
      state[id] = 1;
      for (final next in nonNullGraph[id] ?? const <String>[]) {
        final st = state[next] ?? 0;
        if (st == 1) return true;
        if (st == 0 && hasCycle(next)) return true;
      }
      state[id] = 2;
      return false;
    }

    for (final t in doc.tables) {
      if ((state[t.id] ?? 0) == 0 && hasCycle(t.id)) {
        issues.add(
          ErdValidationIssue(
            ruleId: 'erd/circular-required-fk',
            severity: ErdDiagnosticSeverity.warning,
            message:
                'Circular non-nullable foreign-key cycle involving "${t.name}".',
            elementId: t.id,
            suggestion: 'Make at least one FK column in the cycle nullable or deferrable.',
          ),
        );
        break;
      }
    }

    return issues;
  }

  bool _typesCompatible(String a, String b) {
    String norm(String t) {
      final u = t.toUpperCase().split('(').first.trim();
      if (const <String>{'SERIAL', 'INT', 'INTEGER', 'INT4'}.contains(u)) {
        return 'INT';
      }
      if (const <String>{'BIGSERIAL', 'BIGINT', 'INT8'}.contains(u)) {
        return 'BIGINT';
      }
      if (const <String>{'SMALLSERIAL', 'SMALLINT', 'INT2'}.contains(u)) {
        return 'SMALLINT';
      }
      if (const <String>{
        'VARCHAR',
        'NVARCHAR',
        'TEXT',
        'CHAR',
        'CHARACTER VARYING',
      }.contains(u)) {
        return 'TEXT';
      }
      if (const <String>{'UUID', 'UNIQUEIDENTIFIER'}.contains(u)) return 'UUID';
      if (const <String>{'DECIMAL', 'NUMERIC'}.contains(u)) return 'NUMERIC';
      if (const <String>{'BOOLEAN', 'BOOL', 'BIT'}.contains(u)) return 'BOOL';
      if (u.startsWith('TIMESTAMP') || u.startsWith('DATETIME')) {
        return 'TIMESTAMP';
      }
      return u;
    }

    return norm(a) == norm(b);
  }
}
