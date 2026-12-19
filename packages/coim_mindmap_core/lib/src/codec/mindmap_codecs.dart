import 'dart:convert';

import 'package:xml/xml.dart';

import '../model/mindmap_model.dart';

final class MindMapJsonCodec {
  const MindMapJsonCodec();
  String encode(MindMapDocument doc, {bool pretty = true}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(doc.toJson())
      : jsonEncode(doc.toJson());
  MindMapDocument decode(String source) {
    final m = jsonDecode(source);
    if (m is! Map<String, Object?>) throw const FormatException('Expected JSON object for mind map.');
    return MindMapDocument.fromJson(m);
  }
}

/// OPML 2.0 outline import/export codec.
final class MindMapOpmlCodec {
  const MindMapOpmlCodec();

  String encode(MindMapDocument doc) {
    final b = XmlBuilder();
    b.processing('xml', 'version="1.0" encoding="UTF-8"');
    b.element(
      'opml',
      attributes: const {'version': '2.0'},
      nest: () {
        b.element('head', nest: () => b.element('title', nest: doc.root.title));
        b.element('body', nest: () => _writeNode(b, doc.root));
      },
    );
    return b.buildDocument().toXmlString(pretty: true);
  }

  void _writeNode(XmlBuilder b, MindMapTopic t) {
    b.element(
      'outline',
      attributes: <String, String>{'text': t.title, if (t.notes.isNotEmpty) '_note': t.notes},
      nest: () {
        for (final c in t.children) {
          _writeNode(b, c);
        }
      },
    );
  }

  MindMapDocument decode(String opml) {
    final doc = XmlDocument.parse(opml);
    final body = doc.rootElement.childElements.where((e) => e.localName == 'body').firstOrNull;
    final first = body?.childElements.where((e) => e.localName == 'outline').firstOrNull;
    var seq = 0;
    MindMapTopic read(XmlElement e) => MindMapTopic(
      id: 't_${++seq}',
      title: e.getAttribute('text') ?? 'Topic',
      notes: e.getAttribute('_note') ?? '',
      children: e.childElements.where((c) => c.localName == 'outline').map(read).toList(),
    );
    return MindMapDocument(id: 'mm_opml', root: first == null ? MindMapTopic(id: 'root', title: 'Map') : read(first));
  }
}

/// Indented Markdown bullet-list import/export codec.
final class MindMapMarkdownCodec {
  const MindMapMarkdownCodec();

  String encode(MindMapDocument doc) {
    final sb = StringBuffer()..writeln('# ${doc.root.title}');
    void write(MindMapTopic t, int depth) {
      sb.writeln('${'  ' * depth}- ${t.title}');
      for (final c in t.children) {
        write(c, depth + 1);
      }
    }
    for (final c in doc.root.children) {
      write(c, 0);
    }
    return sb.toString();
  }

  MindMapDocument decode(String md) {
    final lines = md.split('\n').where((l) => l.trim().isNotEmpty).toList();
    var rootTitle = 'Central Topic';
    var seq = 0;
    final stack = <(int, MindMapTopic)>[];
    MindMapTopic? root;
    for (final line in lines) {
      final t = line.trimLeft();
      if (t.startsWith('# ')) {
        rootTitle = t.substring(2).trim();
        root = MindMapTopic(id: 'root', title: rootTitle);
        stack
          ..clear()
          ..add((-1, root));
      } else if (t.startsWith('- ') || t.startsWith('* ')) {
        root ??= MindMapTopic(id: 'root', title: rootTitle);
        if (stack.isEmpty) stack.add((-1, root));
        final indent = line.length - t.length;
        final node = MindMapTopic(id: 't_${++seq}', title: t.substring(2).trim());
        while (stack.length > 1 && stack.last.$1 >= indent) {
          stack.removeLast();
        }
        stack.last.$2.children.add(node);
        stack.add((indent, node));
      }
    }
    return MindMapDocument(id: 'mm_md', root: root ?? MindMapTopic(id: 'root', title: rootTitle));
  }
}

/// FreeMind `.mm` XML import/export codec.
final class MindMapFreeMindCodec {
  const MindMapFreeMindCodec();

  String encode(MindMapDocument doc) {
    final b = XmlBuilder();
    b.element('map', attributes: const {'version': '1.0.1'}, nest: () => _write(b, doc.root));
    return b.buildDocument().toXmlString(pretty: true);
  }

  void _write(XmlBuilder b, MindMapTopic t) {
    b.element(
      'node',
      attributes: {'ID': t.id, 'TEXT': t.title, if (t.collapsed) 'FOLDED': 'true'},
      nest: () {
        for (final c in t.children) {
          _write(b, c);
        }
      },
    );
  }

  MindMapDocument decode(String xml) {
    final doc = XmlDocument.parse(xml);
    final rootEl = doc.rootElement.childElements.where((e) => e.localName == 'node').firstOrNull;
    var seq = 0;
    MindMapTopic read(XmlElement e) => MindMapTopic(
      id: e.getAttribute('ID') ?? 'fm_${++seq}',
      title: e.getAttribute('TEXT') ?? 'Topic',
      collapsed: e.getAttribute('FOLDED') == 'true',
      children: e.childElements.where((c) => c.localName == 'node').map(read).toList(),
    );
    return MindMapDocument(id: 'mm_fm', root: rootEl == null ? MindMapTopic(id: 'root', title: 'Map') : read(rootEl));
  }
}
