import 'package:xml/xml.dart';

import '../../../json_document.dart';
import '../model/mindmap_model.dart';

/// JSON codec for [MindMapDocument], identified by `"format": "coim-mindmap/1.0"`.
final class MindMapJsonCodec {
  const MindMapJsonCodec();

  static const String formatId = 'coim-mindmap/1.0';

  String encode(MindMapDocument document, {bool pretty = true}) =>
      encodeJsonDocument(formatId, document.toJson(), pretty: pretty);

  MindMapDocument decode(String source) =>
      MindMapDocument.fromJson(decodeJsonDocument(formatId, source));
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
    final head = doc.rootElement.childElements
        .where((e) => e.localName == 'head')
        .firstOrNull;
    final headTitle = head?.childElements
        .where((e) => e.localName == 'title')
        .firstOrNull
        ?.innerText
        .trim();
    final mapTitle = (headTitle != null && headTitle.isNotEmpty)
        ? headTitle
        : 'Map';
    final body = doc.rootElement.childElements
        .where((e) => e.localName == 'body')
        .firstOrNull;
    final topOutlines =
        body?.childElements.where((e) => e.localName == 'outline').toList() ??
        const <XmlElement>[];
    var seq = 0;
    MindMapTopic read(XmlElement e) => MindMapTopic(
      id: 't_${++seq}',
      title: e.getAttribute('text') ?? 'Topic',
      notes: e.getAttribute('_note') ?? '',
      children: e.childElements
          .where((c) => c.localName == 'outline')
          .map(read)
          .toList(),
    );
    if (topOutlines.isEmpty) {
      return MindMapDocument(
        id: 'mm_opml',
        root: MindMapTopic(id: 'root', title: mapTitle),
      );
    }
    if (topOutlines.length == 1) {
      return MindMapDocument(id: 'mm_opml', root: read(topOutlines.first));
    }
    return MindMapDocument(
      id: 'mm_opml',
      root: MindMapTopic(
        id: 'root',
        title: mapTitle,
        children: topOutlines.map(read).toList(),
      ),
    );
  }
}

/// Indented Markdown heading & bullet-list import/export codec with notes.
final class MindMapMarkdownCodec {
  const MindMapMarkdownCodec();

  static final RegExp _headingPattern = RegExp(r'^(#{1,6})\s+(.*)$');

  String encode(MindMapDocument doc) {
    final sb = StringBuffer()..writeln('# ${doc.root.title}');
    if (doc.root.notes.isNotEmpty) {
      for (final noteLine in doc.root.notes.split('\n')) {
        sb.writeln('> $noteLine');
      }
    }
    void write(MindMapTopic t, int depth) {
      final prefix = '  ' * depth;
      sb.writeln('$prefix- ${t.title}');
      if (t.notes.isNotEmpty) {
        for (final noteLine in t.notes.split('\n')) {
          sb.writeln('$prefix  > $noteLine');
        }
      }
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
    final rawLines = md.replaceAll('\r\n', '\n').split('\n');
    var rootTitle = 'Central Topic';
    var seq = 0;
    var seenH1 = false;
    final headingStack = <(int, MindMapTopic)>[];
    final bulletStack = <(int, MindMapTopic)>[];
    MindMapTopic? root;
    MindMapTopic? lastTopic;

    void appendNote(MindMapTopic target, String line) {
      final cleaned = line.startsWith('> ')
          ? line.substring(2).trimRight()
          : (line == '>' ? '' : line.trim());
      if (cleaned.isEmpty) return;
      target.notes = target.notes.isEmpty ? cleaned : '${target.notes}\n$cleaned';
    }

    for (final rawLine in rawLines) {
      if (rawLine.trim().isEmpty) continue;
      final expanded = rawLine.replaceAll('\t', '  ');
      final trimmedLeft = expanded.trimLeft();
      final indent = expanded.length - trimmedLeft.length;

      final headingMatch = _headingPattern.firstMatch(trimmedLeft);
      if (headingMatch != null) {
        final level = headingMatch.group(1)!.length;
        final title = headingMatch.group(2)!.trim();
        if (level == 1 && !seenH1) {
          seenH1 = true;
          rootTitle = title.isEmpty ? 'Central Topic' : title;
          if (root == null) {
            root = MindMapTopic(id: 'root', title: rootTitle);
          } else {
            root.title = rootTitle;
          }
          headingStack
            ..clear()
            ..add((1, root));
          bulletStack.clear();
          lastTopic = root;
        } else {
          final targetLevel = level == 1 ? 2 : level;
          root ??= MindMapTopic(id: 'root', title: rootTitle);
          if (headingStack.isEmpty) headingStack.add((1, root));
          final node = MindMapTopic(
            id: 't_${++seq}',
            title: title.isEmpty ? 'Topic' : title,
          );
          while (headingStack.length > 1 &&
              headingStack.last.$1 >= targetLevel) {
            headingStack.removeLast();
          }
          headingStack.last.$2.children.add(node);
          headingStack.add((targetLevel, node));
          bulletStack.clear();
          lastTopic = node;
        }
      } else if (trimmedLeft.startsWith('- ') || trimmedLeft.startsWith('* ')) {
        root ??= MindMapTopic(id: 'root', title: rootTitle);
        if (headingStack.isEmpty) headingStack.add((1, root));
        final node = MindMapTopic(
          id: 't_${++seq}',
          title: trimmedLeft.substring(2).trim(),
        );
        while (bulletStack.isNotEmpty && bulletStack.last.$1 >= indent) {
          bulletStack.removeLast();
        }
        final parent = bulletStack.isNotEmpty
            ? bulletStack.last.$2
            : headingStack.last.$2;
        parent.children.add(node);
        bulletStack.add((indent, node));
        lastTopic = node;
      } else {
        root ??= MindMapTopic(id: 'root', title: rootTitle);
        appendNote(lastTopic ?? root, trimmedLeft);
      }
    }
    return MindMapDocument(
      id: 'mm_md',
      root: root ?? MindMapTopic(id: 'root', title: rootTitle),
    );
  }
}

/// FreeMind `.mm` XML import/export codec with `<richcontent>` notes & `<icon>`.
final class MindMapFreeMindCodec {
  const MindMapFreeMindCodec();

  String encode(MindMapDocument doc) {
    final b = XmlBuilder();
    b.element(
      'map',
      attributes: const {'version': '1.0.1'},
      nest: () => _write(b, doc.root),
    );
    return b.buildDocument().toXmlString(pretty: true);
  }

  void _write(XmlBuilder b, MindMapTopic t) {
    b.element(
      'node',
      attributes: <String, String>{
        'ID': t.id,
        'TEXT': t.title,
        if (t.collapsed) 'FOLDED': 'true',
        if (t.colorHex != null) 'COLOR': t.colorHex!,
      },
      nest: () {
        for (final icon in t.icons) {
          b.element('icon', attributes: <String, String>{'BUILTIN': icon});
        }
        if (t.notes.isNotEmpty) {
          b.element(
            'richcontent',
            attributes: const <String, String>{'TYPE': 'NOTE'},
            nest: () {
              b.element(
                'html',
                nest: () {
                  b.element(
                    'body',
                    nest: () {
                      for (final line in t.notes.split('\n')) {
                        b.element('p', nest: line);
                      }
                    },
                  );
                },
              );
            },
          );
        }
        for (final c in t.children) {
          _write(b, c);
        }
      },
    );
  }

  String _extractRichContentText(XmlElement rc) {
    final blocks = rc.descendants
        .whereType<XmlElement>()
        .where((e) => e.localName == 'p' || e.localName == 'li')
        .toList();
    if (blocks.isNotEmpty) {
      return blocks
          .map((e) => e.innerText.replaceAll(RegExp(r'\s+'), ' ').trim())
          .where((s) => s.isNotEmpty)
          .join('\n');
    }
    return rc.innerText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .join('\n');
  }

  MindMapDocument decode(String xml) {
    final doc = XmlDocument.parse(xml);
    final rootEl = doc.rootElement.childElements
        .where((e) => e.localName == 'node')
        .firstOrNull;
    var seq = 0;
    MindMapTopic read(XmlElement e) {
      final icons = <String>[];
      final noteParts = <String>[];
      final children = <MindMapTopic>[];
      for (final child in e.childElements) {
        switch (child.localName) {
          case 'icon':
            final builtin =
                child.getAttribute('BUILTIN') ?? child.getAttribute('name');
            if (builtin != null && builtin.trim().isNotEmpty) {
              icons.add(builtin.trim());
            }
          case 'richcontent':
            final type = child.getAttribute('TYPE')?.toUpperCase();
            if (type == null || type == 'NOTE') {
              final text = _extractRichContentText(child);
              if (text.isNotEmpty) noteParts.add(text);
            }
          case 'node':
            children.add(read(child));
        }
      }
      final color = e.getAttribute('COLOR');
      return MindMapTopic(
        id: e.getAttribute('ID') ?? 'fm_${++seq}',
        title: e.getAttribute('TEXT') ?? 'Topic',
        notes: noteParts.join('\n'),
        collapsed: e.getAttribute('FOLDED') == 'true',
        colorHex: (color != null && color.trim().isNotEmpty)
            ? color.trim()
            : null,
        icons: icons,
        children: children,
      );
    }

    return MindMapDocument(
      id: 'mm_fm',
      root: rootEl == null
          ? MindMapTopic(id: 'root', title: 'Map')
          : read(rootEl),
    );
  }
}
