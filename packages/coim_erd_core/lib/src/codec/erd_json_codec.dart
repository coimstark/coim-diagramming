import 'dart:convert';

import '../model/erd_model.dart';

/// Lossless versioned JSON interchange codec (`format: "coim-erd/1.0"`).
class ErdJsonCodec {
  const ErdJsonCodec();

  static const String formatId = 'coim-erd/1.0';

  String encode(ErdSchemaDocument doc, {bool pretty = true}) {
    final payload = <String, Object?>{
      'format': formatId,
      'id': doc.id,
      'name': doc.name,
      'dialect': doc.dialect.name,
      'modelingMode': doc.modelingMode.name,
      if (doc.schemas.isNotEmpty)
        'schemas': doc.schemas.map((s) => s.toJson()).toList(),
      'tables': doc.tables.map((t) => t.toJson()).toList(),
      'relationships': doc.relationships.map((r) => r.toJson()).toList(),
      if (doc.notes.isNotEmpty)
        'notes': doc.notes.map((n) => n.toJson()).toList(),
      if (doc.groups.isNotEmpty)
        'groups': doc.groups.map((g) => g.toJson()).toList(),
      if (doc.vendorExtensions.isNotEmpty)
        'vendorExtensions': doc.vendorExtensions,
    };
    return pretty
        ? const JsonEncoder.withIndent('  ').convert(payload)
        : jsonEncode(payload);
  }

  ErdSchemaDocument decode(String jsonStr) {
    final decoded = jsonDecode(jsonStr);
    if (decoded is! Map<Object?, Object?>) {
      throw const FormatException('Expected top-level JSON object for ERD.');
    }
    final map = decoded.cast<String, Object?>();
    final format = map['format'] as String?;
    if (format != null && !format.startsWith('coim-erd/')) {
      throw FormatException('Unsupported ERD JSON format: $format');
    }
    return ErdSchemaDocument(
      id: map['id'] as String? ?? 'erd_doc',
      name: map['name'] as String? ?? 'Untitled Schema',
      dialect: ErdDialect.values.firstWhere(
        (d) => d.name == map['dialect'],
        orElse: () => ErdDialect.postgresql,
      ),
      modelingMode: ErdModelingMode.values.firstWhere(
        (m) => m.name == map['modelingMode'],
        orElse: () => ErdModelingMode.physical,
      ),
      schemas: (map['schemas'] as List<Object?>? ?? const <Object?>[])
          .whereType<Map<Object?, Object?>>()
          .map((m) => ErdSchemaNamespace.fromJson(m.cast<String, Object?>()))
          .toList(),
      tables: (map['tables'] as List<Object?>? ?? const <Object?>[])
          .whereType<Map<Object?, Object?>>()
          .map((m) => ErdTable.fromJson(m.cast<String, Object?>()))
          .toList(),
      relationships:
          (map['relationships'] as List<Object?>? ?? const <Object?>[])
              .whereType<Map<Object?, Object?>>()
              .map((m) => ErdRelationship.fromJson(m.cast<String, Object?>()))
              .toList(),
      notes: (map['notes'] as List<Object?>? ?? const <Object?>[])
          .whereType<Map<Object?, Object?>>()
          .map((m) => ErdNote.fromJson(m.cast<String, Object?>()))
          .toList(),
      groups: (map['groups'] as List<Object?>? ?? const <Object?>[])
          .whereType<Map<Object?, Object?>>()
          .map((m) => ErdGroup.fromJson(m.cast<String, Object?>()))
          .toList(),
      vendorExtensions: (map['vendorExtensions'] as Map?)
          ?.cast<String, Object?>(),
    )..recomputeForeignKeyFlags();
  }
}
