import 'package:coim_flutter_erdviewer/erdviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() {
  const sql = '''
CREATE TABLE users (id BIGSERIAL PRIMARY KEY, email VARCHAR(255) NOT NULL);
CREATE TABLE orders (id BIGSERIAL PRIMARY KEY, user_id BIGINT NOT NULL REFERENCES users(id));
''';
  runApp(MaterialApp(home: Scaffold(body: CoimErdViewer.sql(sql))));
}
