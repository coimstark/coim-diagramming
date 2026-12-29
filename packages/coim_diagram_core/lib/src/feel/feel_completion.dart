import 'feel_builtins.dart';
import 'feel_parser.dart';
import 'feel_token.dart';
import 'feel_variable_info.dart';

/// Classification for a cursor-aware FEEL completion candidate.
enum FeelCompletionKind {
  variable,
  property,
  function,
  keyword,
  operator,
  snippet,
}

/// Autocomplete suggestion item with exact replacement span in source text.
final class FeelCompletionItem {
  const FeelCompletionItem({
    required this.label,
    required this.insertText,
    required this.kind,
    required this.replaceStart,
    required this.replaceEnd,
    this.detail,
    this.documentation,
  });

  final String label;
  final String insertText;
  final FeelCompletionKind kind;
  final int replaceStart;
  final int replaceEnd;
  final String? detail;
  final String? documentation;
}

/// Context-aware, cursor-sensitive FEEL autocomplete engine supporting:
/// - Variable suggestions & nested `.property` path resolution
/// - Local context `{ ... }` key propagation
/// - 75+ DMN/Camunda built-in functions (including multi-word names)
/// - Keywords, control-flow snippets, and post-value operators
final class FeelCompletionEngine {
  const FeelCompletionEngine._();

  static const List<({String label, String snippet, String detail})> _snippets =
      <({String label, String snippet, String detail})>[
        (
          label: 'if ... then ... else ...',
          snippet: 'if  then  else ',
          detail: 'Conditional branch expression',
        ),
        (
          label: 'for x in ... return ...',
          snippet: 'for item in  return ',
          detail: 'List iteration projection',
        ),
        (
          label: 'some x in ... satisfies ...',
          snippet: 'some item in  satisfies ',
          detail: 'Existential quantifier over list',
        ),
        (
          label: 'every x in ... satisfies ...',
          snippet: 'every item in  satisfies ',
          detail: 'Universal quantifier over list',
        ),
      ];

  static const List<String> _binaryOperators = <String>[
    'and',
    'or',
    '=',
    '!=',
    '<',
    '<=',
    '>',
    '>=',
    'between',
    'in',
    '+',
    '-',
    '*',
    '/',
    '**',
    '..',
  ];

  static List<FeelCompletionItem> complete(
    String source,
    int cursorOffset, {
    List<FeelVariableInfo> variables = const <FeelVariableInfo>[],
    FeelDialect dialect = FeelDialect.expression,
    bool allowLeadingEquals = true,
  }) {
    final cursor = cursorOffset.clamp(0, source.length);
    final parseRes = FeelParser.parse(
      source,
      dialect: dialect,
      allowLeadingEquals: allowLeadingEquals,
    );

    final mergedVars = <String, FeelVariableInfo>{
      for (final v in variables) v.name: v,
    };
    _collectLocalContextVariables(parseRes.ast, mergedVars);

    // Determine replacement prefix immediately before cursor.
    final before = source.substring(0, cursor);
    final dotPathMatch = RegExp(
      r'([A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z_][A-Za-z0-9_]*)*)\.([A-Za-z0-9_]*)$',
    ).firstMatch(before);

    if (dotPathMatch != null) {
      final basePath = dotPathMatch.group(1)!.split('.');
      final propPrefix = (dotPathMatch.group(2) ?? '').toLowerCase();
      final replaceStart = cursor - (dotPathMatch.group(2)?.length ?? 0);

      final children = _resolvePathChildren(basePath, mergedVars);
      final out = <FeelCompletionItem>[];
      for (final child in children) {
        if (propPrefix.isEmpty ||
            child.name.toLowerCase().startsWith(propPrefix)) {
          out.add(
            FeelCompletionItem(
              label: child.name,
              insertText: child.name,
              kind: FeelCompletionKind.property,
              replaceStart: replaceStart,
              replaceEnd: cursor,
              detail:
                  '${child.type}${child.detail != null ? ' • ${child.detail}' : ''}',
            ),
          );
        }
      }
      return out;
    }

    // Check if cursor sits immediately after a completed value token (suggest operators).
    final wordMatch = RegExp(r'([A-Za-z_][A-Za-z0-9_ ]*)$').firstMatch(before);
    final prefix = (wordMatch?.group(1) ?? '').trimLeft();
    // Only capture trailing single identifier token unless matching a known multi-word built-in prefix.
    final lastWordMatch = RegExp(r'([A-Za-z_][A-Za-z0-9_]*)$')
        .firstMatch(before);
    final singlePrefix = lastWordMatch?.group(1) ?? '';

    final matchesMultiWordPrefix =
        prefix.contains(' ') &&
        feelBuiltins.any(
          (b) => b.name.toLowerCase().startsWith(prefix.toLowerCase()),
        );
    final activePrefix = matchesMultiWordPrefix ? prefix : singlePrefix;
    final replaceStart = cursor - activePrefix.length;
    final lowerPrefix = activePrefix.toLowerCase();

    final items = <FeelCompletionItem>[];

    // If previous non-trivia token ended a complete value expression and user has typed
    // whitespace (singlePrefix is empty and no leading '(' or operator just before),
    // put operators first.
    final nonTriviaBefore = parseRes.tokens
        .where(
          (t) => !t.isTrivia && t.kind != FeelTokenKind.eof && t.end <= cursor,
        )
        .toList();
    final afterValue =
        singlePrefix.isEmpty &&
        nonTriviaBefore.isNotEmpty &&
        _endsValue(nonTriviaBefore.last);

    if (afterValue) {
      for (final op in _binaryOperators) {
        items.add(
          FeelCompletionItem(
            label: op,
            insertText: '$op ',
            kind: FeelCompletionKind.operator,
            replaceStart: cursor,
            replaceEnd: cursor,
            detail: 'Operator',
          ),
        );
      }
      return items;
    }

    // 1. Variables
    for (final v in mergedVars.values) {
      if (lowerPrefix.isEmpty || v.name.toLowerCase().contains(lowerPrefix)) {
        items.add(
          FeelCompletionItem(
            label: v.name,
            insertText: v.name,
            kind: FeelCompletionKind.variable,
            replaceStart: replaceStart,
            replaceEnd: cursor,
            detail: '${v.type}${v.detail != null ? ' • ${v.detail}' : ''}',
          ),
        );
      }
    }

    // 2. Built-in functions
    for (final fn in feelBuiltins) {
      if (lowerPrefix.isEmpty || fn.name.toLowerCase().contains(lowerPrefix)) {
        final callSnippet = fn.parameters.isEmpty
            ? '${fn.name}()'
            : '${fn.name}(';
        items.add(
          FeelCompletionItem(
            label: fn.signature,
            insertText: callSnippet,
            kind: FeelCompletionKind.function,
            replaceStart: replaceStart,
            replaceEnd: cursor,
            detail: fn.category,
            documentation: fn.description,
          ),
        );
      }
    }

    // 3. Keywords & snippets (expression mode)
    if (dialect == FeelDialect.expression) {
      for (final snip in _snippets) {
        if (lowerPrefix.isEmpty ||
            snip.label.toLowerCase().startsWith(lowerPrefix)) {
          items.add(
            FeelCompletionItem(
              label: snip.label,
              insertText: snip.snippet,
              kind: FeelCompletionKind.snippet,
              replaceStart: replaceStart,
              replaceEnd: cursor,
              detail: snip.detail,
            ),
          );
        }
      }
      for (final kw in feelKeywords) {
        if (lowerPrefix.isEmpty || kw.startsWith(lowerPrefix)) {
          items.add(
            FeelCompletionItem(
              label: kw,
              insertText: '$kw ',
              kind: FeelCompletionKind.keyword,
              replaceStart: replaceStart,
              replaceEnd: cursor,
              detail: 'FEEL keyword',
            ),
          );
        }
      }
    } else if (lowerPrefix.isEmpty || 'not'.startsWith(lowerPrefix)) {
      items.add(
        FeelCompletionItem(
          label: 'not(...)',
          insertText: 'not(',
          kind: FeelCompletionKind.function,
          replaceStart: replaceStart,
          replaceEnd: cursor,
          detail: 'Negated unary test',
        ),
      );
    }

    // Exact prefix matches first.
    items.sort((a, b) {
      final aStarts = a.label.toLowerCase().startsWith(lowerPrefix) ? 0 : 1;
      final bStarts = b.label.toLowerCase().startsWith(lowerPrefix) ? 0 : 1;
      if (aStarts != bStarts) return aStarts.compareTo(bStarts);
      if (a.kind != b.kind) return a.kind.index.compareTo(b.kind.index);
      return a.label.compareTo(b.label);
    });

    return items;
  }

  static bool _endsValue(FeelToken last) {
    switch (last.kind) {
      case FeelTokenKind.numberLiteral:
      case FeelTokenKind.stringLiteral:
      case FeelTokenKind.temporalLiteral:
      case FeelTokenKind.booleanLiteral:
      case FeelTokenKind.nullLiteral:
      case FeelTokenKind.identifier:
        return true;
      case FeelTokenKind.punctuation:
        return last.text == ')' || last.text == ']' || last.text == '}';
      case FeelTokenKind.keyword:
      case FeelTokenKind.builtinFunction:
      case FeelTokenKind.operator:
      case FeelTokenKind.rangeDots:
      case FeelTokenKind.comment:
      case FeelTokenKind.whitespace:
      case FeelTokenKind.invalid:
      case FeelTokenKind.eof:
        return false;
    }
  }

  static List<FeelVariableInfo> _resolvePathChildren(
    List<String> path,
    Map<String, FeelVariableInfo> rootVars,
  ) {
    if (path.isEmpty) return const <FeelVariableInfo>[];
    var current = rootVars[path.first];
    if (current == null) return const <FeelVariableInfo>[];
    for (var i = 1; i < path.length; i++) {
      FeelVariableInfo? next;
      for (final c in current!.children) {
        if (c.name == path[i]) {
          next = c;
          break;
        }
      }
      if (next == null) return const <FeelVariableInfo>[];
      current = next;
    }
    return current!.children;
  }

  static void _collectLocalContextVariables(
    FeelAstNode? node,
    Map<String, FeelVariableInfo> out,
  ) {
    if (node is! FeelContextNode) return;
    for (final entry in node.entries) {
      out.putIfAbsent(
        entry.key,
        () => FeelVariableInfo(
          name: entry.key,
          type: entry.value is FeelContextNode ? 'Context' : 'Local',
          detail: 'Local context entry',
          children: _extractContextChildren(entry.value),
        ),
      );
    }
  }

  static List<FeelVariableInfo> _extractContextChildren(FeelAstNode node) {
    if (node is! FeelContextNode) return const <FeelVariableInfo>[];
    return node.entries
        .map(
          (e) => FeelVariableInfo(
            name: e.key,
            type: e.value is FeelContextNode ? 'Context' : 'Entry',
            children: _extractContextChildren(e.value),
          ),
        )
        .toList();
  }
}
