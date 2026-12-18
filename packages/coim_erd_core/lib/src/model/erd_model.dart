import 'package:collection/collection.dart';

/// Supported SQL DDL dialects for ERD import and export.
enum ErdDialect { postgresql, mysql, sqlite, sqlServer, generic }

/// Logical (business-friendly names) vs physical (exact SQL identifiers) display mode.
enum ErdModelingMode { physical, logical }

/// Crow's Foot endpoint cardinality.
enum ErdCardinality { exactlyOne, zeroOrOne, oneOrMany, zeroOrMany }

/// SQL foreign-key referential integrity action.
enum ErdReferentialAction { noAction, cascade, setNull, setDefault, restrict }

/// Column definition inside an [ErdTable].
class ErdColumn {
  ErdColumn({
    required this.id,
    required this.name,
    String? logicalName,
    required this.dataType,
    this.isPrimaryKey = false,
    this.isForeignKey = false,
    this.isUnique = false,
    this.isNullable = true,
    this.isAutoIncrement = false,
    this.defaultValue,
    this.comment,
    Map<String, Object?>? vendorExtensions,
  }) : logicalName = logicalName ?? name,
       vendorExtensions = vendorExtensions ?? <String, Object?>{};

  final String id;
  String name;
  String logicalName;
  String dataType;
  bool isPrimaryKey;
  bool isForeignKey;
  bool isUnique;
  bool isNullable;
  bool isAutoIncrement;
  String? defaultValue;
  String? comment;
  final Map<String, Object?> vendorExtensions;

  String displayName(ErdModelingMode mode) =>
      mode == ErdModelingMode.logical ? logicalName : name;

  ErdColumn copy({String? id}) => ErdColumn(
    id: id ?? this.id,
    name: name,
    logicalName: logicalName,
    dataType: dataType,
    isPrimaryKey: isPrimaryKey,
    isForeignKey: isForeignKey,
    isUnique: isUnique,
    isNullable: isNullable,
    isAutoIncrement: isAutoIncrement,
    defaultValue: defaultValue,
    comment: comment,
    vendorExtensions: Map<String, Object?>.of(vendorExtensions),
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    if (logicalName != name) 'logicalName': logicalName,
    'dataType': dataType,
    if (isPrimaryKey) 'isPrimaryKey': true,
    if (isForeignKey) 'isForeignKey': true,
    if (isUnique) 'isUnique': true,
    if (!isNullable) 'isNullable': false,
    if (isAutoIncrement) 'isAutoIncrement': true,
    if (defaultValue != null) 'defaultValue': defaultValue,
    if (comment != null) 'comment': comment,
    if (vendorExtensions.isNotEmpty) 'vendorExtensions': vendorExtensions,
  };

  factory ErdColumn.fromJson(Map<String, Object?> json) => ErdColumn(
    id: json['id']! as String,
    name: json['name']! as String,
    logicalName: json['logicalName'] as String?,
    dataType: json['dataType'] as String? ?? 'TEXT',
    isPrimaryKey: json['isPrimaryKey'] as bool? ?? false,
    isForeignKey: json['isForeignKey'] as bool? ?? false,
    isUnique: json['isUnique'] as bool? ?? false,
    isNullable: json['isNullable'] as bool? ?? true,
    isAutoIncrement: json['isAutoIncrement'] as bool? ?? false,
    defaultValue: json['defaultValue'] as String?,
    comment: json['comment'] as String?,
    vendorExtensions: (json['vendorExtensions'] as Map?)
        ?.cast<String, Object?>(),
  );
}

/// Table index definition supporting multi-column, unique, method, and partial filter.
class ErdIndex {
  ErdIndex({
    required this.id,
    required this.name,
    required List<String> columnIds,
    this.isUnique = false,
    this.method,
    this.whereClause,
    Map<String, Object?>? vendorExtensions,
  }) : columnIds = List<String>.of(columnIds),
       vendorExtensions = vendorExtensions ?? <String, Object?>{};

  final String id;
  String name;
  final List<String> columnIds;
  bool isUnique;
  String? method;
  String? whereClause;
  final Map<String, Object?> vendorExtensions;

  ErdIndex copy() => ErdIndex(
    id: id,
    name: name,
    columnIds: columnIds,
    isUnique: isUnique,
    method: method,
    whereClause: whereClause,
    vendorExtensions: Map<String, Object?>.of(vendorExtensions),
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'columnIds': columnIds,
    if (isUnique) 'isUnique': true,
    if (method != null) 'method': method,
    if (whereClause != null) 'whereClause': whereClause,
    if (vendorExtensions.isNotEmpty) 'vendorExtensions': vendorExtensions,
  };

  factory ErdIndex.fromJson(Map<String, Object?> json) => ErdIndex(
    id: json['id']! as String,
    name: json['name']! as String,
    columnIds: (json['columnIds'] as List<Object?>? ?? const <Object?>[])
        .whereType<String>()
        .toList(),
    isUnique: json['isUnique'] as bool? ?? false,
    method: json['method'] as String?,
    whereClause: json['whereClause'] as String?,
    vendorExtensions: (json['vendorExtensions'] as Map?)
        ?.cast<String, Object?>(),
  );
}

/// SQL CHECK constraint attached to an [ErdTable].
class ErdCheckConstraint {
  ErdCheckConstraint({
    required this.id,
    required this.name,
    required this.expression,
  });

  final String id;
  String name;
  String expression;

  ErdCheckConstraint copy() =>
      ErdCheckConstraint(id: id, name: name, expression: expression);

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'expression': expression,
  };

  factory ErdCheckConstraint.fromJson(Map<String, Object?> json) =>
      ErdCheckConstraint(
        id: json['id']! as String,
        name: json['name']! as String,
        expression: json['expression']! as String,
      );
}

/// Table / entity node in an [ErdSchemaDocument].
class ErdTable {
  ErdTable({
    required this.id,
    required this.name,
    String? logicalName,
    this.schema,
    this.comment,
    List<ErdColumn>? columns,
    List<ErdIndex>? indexes,
    List<ErdCheckConstraint>? checks,
    List<List<String>>? uniqueConstraints,
    this.x = 80,
    this.y = 80,
    this.width = 240,
    this.collapsed = false,
    this.colorHex,
    Map<String, Object?>? vendorExtensions,
  }) : logicalName = logicalName ?? name,
       columns = columns ?? <ErdColumn>[],
       indexes = indexes ?? <ErdIndex>[],
       checks = checks ?? <ErdCheckConstraint>[],
       uniqueConstraints = uniqueConstraints ?? <List<String>>[],
       vendorExtensions = vendorExtensions ?? <String, Object?>{};

  final String id;
  String name;
  String logicalName;
  String? schema;
  String? comment;
  final List<ErdColumn> columns;
  final List<ErdIndex> indexes;
  final List<ErdCheckConstraint> checks;
  final List<List<String>> uniqueConstraints;
  double x;
  double y;
  double width;
  bool collapsed;
  String? colorHex;
  final Map<String, Object?> vendorExtensions;

  String get qualifiedName =>
      (schema != null && schema!.isNotEmpty) ? '$schema.$name' : name;

  String displayName(ErdModelingMode mode) =>
      mode == ErdModelingMode.logical ? logicalName : name;

  List<ErdColumn> get primaryKeyColumns =>
      columns.where((c) => c.isPrimaryKey).toList(growable: false);

  ErdColumn? columnById(String id) =>
      columns.firstWhereOrNull((c) => c.id == id);

  ErdColumn? columnByName(String name) {
    final lower = name.toLowerCase();
    return columns.firstWhereOrNull((c) => c.name.toLowerCase() == lower);
  }

  ErdTable copy() => ErdTable(
    id: id,
    name: name,
    logicalName: logicalName,
    schema: schema,
    comment: comment,
    columns: columns.map((c) => c.copy()).toList(),
    indexes: indexes.map((i) => i.copy()).toList(),
    checks: checks.map((c) => c.copy()).toList(),
    uniqueConstraints: uniqueConstraints
        .map((u) => List<String>.of(u))
        .toList(),
    x: x,
    y: y,
    width: width,
    collapsed: collapsed,
    colorHex: colorHex,
    vendorExtensions: Map<String, Object?>.of(vendorExtensions),
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    if (logicalName != name) 'logicalName': logicalName,
    if (schema != null) 'schema': schema,
    if (comment != null) 'comment': comment,
    'columns': columns.map((c) => c.toJson()).toList(),
    if (indexes.isNotEmpty) 'indexes': indexes.map((i) => i.toJson()).toList(),
    if (checks.isNotEmpty) 'checks': checks.map((c) => c.toJson()).toList(),
    if (uniqueConstraints.isNotEmpty) 'uniqueConstraints': uniqueConstraints,
    'x': x,
    'y': y,
    'width': width,
    if (collapsed) 'collapsed': true,
    if (colorHex != null) 'colorHex': colorHex,
    if (vendorExtensions.isNotEmpty) 'vendorExtensions': vendorExtensions,
  };

  factory ErdTable.fromJson(Map<String, Object?> json) => ErdTable(
    id: json['id']! as String,
    name: json['name']! as String,
    logicalName: json['logicalName'] as String?,
    schema: json['schema'] as String?,
    comment: json['comment'] as String?,
    columns: (json['columns'] as List<Object?>? ?? const <Object?>[])
        .whereType<Map<Object?, Object?>>()
        .map((m) => ErdColumn.fromJson(m.cast<String, Object?>()))
        .toList(),
    indexes: (json['indexes'] as List<Object?>? ?? const <Object?>[])
        .whereType<Map<Object?, Object?>>()
        .map((m) => ErdIndex.fromJson(m.cast<String, Object?>()))
        .toList(),
    checks: (json['checks'] as List<Object?>? ?? const <Object?>[])
        .whereType<Map<Object?, Object?>>()
        .map((m) => ErdCheckConstraint.fromJson(m.cast<String, Object?>()))
        .toList(),
    uniqueConstraints:
        (json['uniqueConstraints'] as List<Object?>? ?? const <Object?>[])
            .whereType<List<Object?>>()
            .map((l) => l.whereType<String>().toList())
            .toList(),
    x: (json['x'] as num?)?.toDouble() ?? 80,
    y: (json['y'] as num?)?.toDouble() ?? 80,
    width: (json['width'] as num?)?.toDouble() ?? 240,
    collapsed: json['collapsed'] as bool? ?? false,
    colorHex: json['colorHex'] as String?,
    vendorExtensions: (json['vendorExtensions'] as Map?)
        ?.cast<String, Object?>(),
  );
}

/// Foreign-key or conceptual relationship connecting two [ErdTable]s at column level.
class ErdRelationship {
  ErdRelationship({
    required this.id,
    this.name,
    required this.sourceTableId,
    required List<String> sourceColumnIds,
    required this.targetTableId,
    required List<String> targetColumnIds,
    this.sourceCardinality = ErdCardinality.zeroOrMany,
    this.targetCardinality = ErdCardinality.exactlyOne,
    this.identifying = false,
    this.onDelete = ErdReferentialAction.noAction,
    this.onUpdate = ErdReferentialAction.noAction,
    List<({double x, double y})>? waypoints,
    Map<String, Object?>? vendorExtensions,
  }) : sourceColumnIds = List<String>.of(sourceColumnIds),
       targetColumnIds = List<String>.of(targetColumnIds),
       waypoints = waypoints ?? <({double x, double y})>[],
       vendorExtensions = vendorExtensions ?? <String, Object?>{};

  final String id;
  String? name;
  String sourceTableId;
  final List<String> sourceColumnIds;
  String targetTableId;
  final List<String> targetColumnIds;
  ErdCardinality sourceCardinality;
  ErdCardinality targetCardinality;
  bool identifying;
  ErdReferentialAction onDelete;
  ErdReferentialAction onUpdate;
  final List<({double x, double y})> waypoints;
  final Map<String, Object?> vendorExtensions;

  bool get isSelfReferencing => sourceTableId == targetTableId;
  bool get isComposite =>
      sourceColumnIds.length > 1 || targetColumnIds.length > 1;

  ErdRelationship copy() => ErdRelationship(
    id: id,
    name: name,
    sourceTableId: sourceTableId,
    sourceColumnIds: sourceColumnIds,
    targetTableId: targetTableId,
    targetColumnIds: targetColumnIds,
    sourceCardinality: sourceCardinality,
    targetCardinality: targetCardinality,
    identifying: identifying,
    onDelete: onDelete,
    onUpdate: onUpdate,
    waypoints: List<({double x, double y})>.of(waypoints),
    vendorExtensions: Map<String, Object?>.of(vendorExtensions),
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    if (name != null) 'name': name,
    'sourceTableId': sourceTableId,
    'sourceColumnIds': sourceColumnIds,
    'targetTableId': targetTableId,
    'targetColumnIds': targetColumnIds,
    'sourceCardinality': sourceCardinality.name,
    'targetCardinality': targetCardinality.name,
    if (identifying) 'identifying': true,
    if (onDelete != ErdReferentialAction.noAction) 'onDelete': onDelete.name,
    if (onUpdate != ErdReferentialAction.noAction) 'onUpdate': onUpdate.name,
    if (waypoints.isNotEmpty)
      'waypoints': waypoints
          .map((p) => <String, double>{'x': p.x, 'y': p.y})
          .toList(),
    if (vendorExtensions.isNotEmpty) 'vendorExtensions': vendorExtensions,
  };

  factory ErdRelationship.fromJson(Map<String, Object?> json) =>
      ErdRelationship(
        id: json['id']! as String,
        name: json['name'] as String?,
        sourceTableId: json['sourceTableId']! as String,
        sourceColumnIds:
            (json['sourceColumnIds'] as List<Object?>? ?? const <Object?>[])
                .whereType<String>()
                .toList(),
        targetTableId: json['targetTableId']! as String,
        targetColumnIds:
            (json['targetColumnIds'] as List<Object?>? ?? const <Object?>[])
                .whereType<String>()
                .toList(),
        sourceCardinality: ErdCardinality.values.firstWhere(
          (c) => c.name == json['sourceCardinality'],
          orElse: () => ErdCardinality.zeroOrMany,
        ),
        targetCardinality: ErdCardinality.values.firstWhere(
          (c) => c.name == json['targetCardinality'],
          orElse: () => ErdCardinality.exactlyOne,
        ),
        identifying: json['identifying'] as bool? ?? false,
        onDelete: ErdReferentialAction.values.firstWhere(
          (a) => a.name == json['onDelete'],
          orElse: () => ErdReferentialAction.noAction,
        ),
        onUpdate: ErdReferentialAction.values.firstWhere(
          (a) => a.name == json['onUpdate'],
          orElse: () => ErdReferentialAction.noAction,
        ),
        waypoints: (json['waypoints'] as List<Object?>? ?? const <Object?>[])
            .whereType<Map<Object?, Object?>>()
            .map(
              (m) => (
                x: (m['x'] as num?)?.toDouble() ?? 0,
                y: (m['y'] as num?)?.toDouble() ?? 0,
              ),
            )
            .toList(),
        vendorExtensions: (json['vendorExtensions'] as Map?)
            ?.cast<String, Object?>(),
      );
}

/// Annotation note placed anywhere on the ERD canvas.
class ErdNote {
  ErdNote({
    required this.id,
    required this.text,
    this.x = 60,
    this.y = 60,
    this.width = 200,
    this.height = 100,
    this.colorHex,
  });

  final String id;
  String text;
  double x;
  double y;
  double width;
  double height;
  String? colorHex;

  ErdNote copy() => ErdNote(
    id: id,
    text: text,
    x: x,
    y: y,
    width: width,
    height: height,
    colorHex: colorHex,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'text': text,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    if (colorHex != null) 'colorHex': colorHex,
  };

  factory ErdNote.fromJson(Map<String, Object?> json) => ErdNote(
    id: json['id']! as String,
    text: json['text'] as String? ?? '',
    x: (json['x'] as num?)?.toDouble() ?? 60,
    y: (json['y'] as num?)?.toDouble() ?? 60,
    width: (json['width'] as num?)?.toDouble() ?? 200,
    height: (json['height'] as num?)?.toDouble() ?? 100,
    colorHex: json['colorHex'] as String?,
  );
}

/// Visual domain group / bounding box clustering related tables.
class ErdGroup {
  ErdGroup({
    required this.id,
    required this.name,
    this.schema,
    this.x = 40,
    this.y = 40,
    this.width = 480,
    this.height = 360,
    this.colorHex,
    List<String>? tableIds,
  }) : tableIds = tableIds ?? <String>[];

  final String id;
  String name;
  String? schema;
  double x;
  double y;
  double width;
  double height;
  String? colorHex;
  final List<String> tableIds;

  ErdGroup copy() => ErdGroup(
    id: id,
    name: name,
    schema: schema,
    x: x,
    y: y,
    width: width,
    height: height,
    colorHex: colorHex,
    tableIds: List<String>.of(tableIds),
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    if (schema != null) 'schema': schema,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    if (colorHex != null) 'colorHex': colorHex,
    if (tableIds.isNotEmpty) 'tableIds': tableIds,
  };

  factory ErdGroup.fromJson(Map<String, Object?> json) => ErdGroup(
    id: json['id']! as String,
    name: json['name'] as String? ?? 'Group',
    schema: json['schema'] as String?,
    x: (json['x'] as num?)?.toDouble() ?? 40,
    y: (json['y'] as num?)?.toDouble() ?? 40,
    width: (json['width'] as num?)?.toDouble() ?? 480,
    height: (json['height'] as num?)?.toDouble() ?? 360,
    colorHex: json['colorHex'] as String?,
    tableIds: (json['tableIds'] as List<Object?>? ?? const <Object?>[])
        .whereType<String>()
        .toList(),
  );
}

/// Logical schema namespace declaration (`CREATE SCHEMA`).
class ErdSchemaNamespace {
  ErdSchemaNamespace({required this.name, this.comment});

  final String name;
  String? comment;

  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    if (comment != null) 'comment': comment,
  };

  factory ErdSchemaNamespace.fromJson(Map<String, Object?> json) =>
      ErdSchemaNamespace(
        name: json['name']! as String,
        comment: json['comment'] as String?,
      );
}

/// Top-level Entity-Relationship Diagram semantic & layout document.
class ErdSchemaDocument {
  ErdSchemaDocument({
    required this.id,
    this.name = 'Untitled Schema',
    this.dialect = ErdDialect.postgresql,
    this.modelingMode = ErdModelingMode.physical,
    List<ErdSchemaNamespace>? schemas,
    List<ErdTable>? tables,
    List<ErdRelationship>? relationships,
    List<ErdNote>? notes,
    List<ErdGroup>? groups,
    Map<String, Object?>? vendorExtensions,
  }) : schemas = schemas ?? <ErdSchemaNamespace>[],
       tables = tables ?? <ErdTable>[],
       relationships = relationships ?? <ErdRelationship>[],
       notes = notes ?? <ErdNote>[],
       groups = groups ?? <ErdGroup>[],
       vendorExtensions = vendorExtensions ?? <String, Object?>{};

  final String id;
  String name;
  ErdDialect dialect;
  ErdModelingMode modelingMode;
  final List<ErdSchemaNamespace> schemas;
  final List<ErdTable> tables;
  final List<ErdRelationship> relationships;
  final List<ErdNote> notes;
  final List<ErdGroup> groups;
  final Map<String, Object?> vendorExtensions;

  ErdTable? tableById(String id) => tables.firstWhereOrNull((t) => t.id == id);

  ErdTable? tableByName(String name, {String? schema}) {
    final lowerName = name.toLowerCase();
    final lowerSchema = schema?.toLowerCase();
    if (lowerSchema != null && lowerSchema.isNotEmpty) {
      return tables.firstWhereOrNull(
        (t) =>
            t.name.toLowerCase() == lowerName &&
            (t.schema?.toLowerCase() ?? '') == lowerSchema,
      );
    }
    return tables.firstWhereOrNull((t) => t.name.toLowerCase() == lowerName);
  }

  ErdRelationship? relationshipById(String id) =>
      relationships.firstWhereOrNull((r) => r.id == id);

  ErdNote? noteById(String id) => notes.firstWhereOrNull((n) => n.id == id);

  ErdGroup? groupById(String id) => groups.firstWhereOrNull((g) => g.id == id);

  /// Synchronizes `isForeignKey` flags across all columns from [relationships].
  void recomputeForeignKeyFlags() {
    for (final table in tables) {
      for (final col in table.columns) {
        col.isForeignKey = false;
      }
    }
    for (final rel in relationships) {
      final src = tableById(rel.sourceTableId);
      if (src == null) continue;
      for (final colId in rel.sourceColumnIds) {
        src.columnById(colId)?.isForeignKey = true;
      }
    }
  }

  ErdSchemaDocument copy() => ErdSchemaDocument(
    id: id,
    name: name,
    dialect: dialect,
    modelingMode: modelingMode,
    schemas: schemas
        .map((s) => ErdSchemaNamespace(name: s.name, comment: s.comment))
        .toList(),
    tables: tables.map((t) => t.copy()).toList(),
    relationships: relationships.map((r) => r.copy()).toList(),
    notes: notes.map((n) => n.copy()).toList(),
    groups: groups.map((g) => g.copy()).toList(),
    vendorExtensions: Map<String, Object?>.of(vendorExtensions),
  );
}
