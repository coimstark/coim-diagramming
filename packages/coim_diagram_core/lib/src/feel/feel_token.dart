import 'feel_builtins.dart';

/// Lexical token kinds for FEEL (Friendly Enough Expression Language).
enum FeelTokenKind {
  keyword,
  booleanLiteral,
  nullLiteral,
  numberLiteral,
  stringLiteral,
  temporalLiteral,
  identifier,
  builtinFunction,
  operator,
  punctuation,
  rangeDots,
  comment,
  whitespace,
  invalid,
  eof,
}

/// Immutable token produced by [FeelLexer].
final class FeelToken {
  const FeelToken({
    required this.kind,
    required this.text,
    required this.start,
    required this.end,
    required this.line,
    required this.column,
  });

  final FeelTokenKind kind;
  final String text;
  final int start;
  final int end;
  final int line;
  final int column;

  bool get isTrivia =>
      kind == FeelTokenKind.whitespace || kind == FeelTokenKind.comment;
}

/// Deterministic, position-tracking FEEL lexer supporting numbers, strings,
/// backtick identifiers, `@"..."` temporal literals, `..` ranges, comments,
/// keywords, multi-word built-in tagging, and optional leading `=` Camunda
/// FEEL expression prefix.
final class FeelLexer {
  const FeelLexer._();

  static List<FeelToken> tokenize(
    String source, {
    bool leadingEqualsMode = false,
  }) {
    final tokens = <FeelToken>[];
    final len = source.length;
    var i = 0;
    var line = 1;
    var col = 1;

    void advanceChar(int ch) {
      i++;
      if (ch == 0x0A) {
        line++;
        col = 1;
      } else {
        col++;
      }
    }

    bool isWs(int c) => c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D;
    bool isDigit(int c) => c >= 0x30 && c <= 0x39;
    bool isIdentStart(int c) =>
        (c >= 0x41 && c <= 0x5A) ||
        (c >= 0x61 && c <= 0x7A) ||
        c == 0x5F ||
        c > 0x7F;
    bool isIdentPart(int c) => isIdentStart(c) || isDigit(c);

    // Optional leading '=' FEEL expression prefix (with leading whitespace).
    if (leadingEqualsMode) {
      while (i < len && isWs(source.codeUnitAt(i))) {
        final start = i;
        final sLine = line;
        final sCol = col;
        while (i < len && isWs(source.codeUnitAt(i))) {
          advanceChar(source.codeUnitAt(i));
        }
        tokens.add(
          FeelToken(
            kind: FeelTokenKind.whitespace,
            text: source.substring(start, i),
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
      }
      if (i < len && source.codeUnitAt(i) == 0x3D) {
        final start = i;
        final sLine = line;
        final sCol = col;
        advanceChar(0x3D);
        tokens.add(
          FeelToken(
            kind: FeelTokenKind.operator,
            text: '=',
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
      }
    }

    while (i < len) {
      final start = i;
      final sLine = line;
      final sCol = col;
      final ch = source.codeUnitAt(i);

      // Whitespace
      if (isWs(ch)) {
        while (i < len && isWs(source.codeUnitAt(i))) {
          advanceChar(source.codeUnitAt(i));
        }
        tokens.add(
          FeelToken(
            kind: FeelTokenKind.whitespace,
            text: source.substring(start, i),
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // Line comment // ...
      if (ch == 0x2F && i + 1 < len && source.codeUnitAt(i + 1) == 0x2F) {
        advanceChar(ch);
        advanceChar(0x2F);
        while (i < len && source.codeUnitAt(i) != 0x0A) {
          advanceChar(source.codeUnitAt(i));
        }
        tokens.add(
          FeelToken(
            kind: FeelTokenKind.comment,
            text: source.substring(start, i),
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // Block comment /* ... */
      if (ch == 0x2F && i + 1 < len && source.codeUnitAt(i + 1) == 0x2A) {
        advanceChar(ch);
        advanceChar(0x2A);
        var closed = false;
        while (i < len) {
          final c = source.codeUnitAt(i);
          if (c == 0x2A && i + 1 < len && source.codeUnitAt(i + 1) == 0x2F) {
            advanceChar(c);
            advanceChar(0x2F);
            closed = true;
            break;
          }
          advanceChar(c);
        }
        tokens.add(
          FeelToken(
            kind: closed ? FeelTokenKind.comment : FeelTokenKind.invalid,
            text: source.substring(start, i),
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // Temporal literal @"..."
      if (ch == 0x40 && i + 1 < len && source.codeUnitAt(i + 1) == 0x22) {
        advanceChar(ch);
        advanceChar(0x22);
        var closed = false;
        while (i < len) {
          final c = source.codeUnitAt(i);
          if (c == 0x5C && i + 1 < len) {
            advanceChar(c);
            advanceChar(source.codeUnitAt(i));
            continue;
          }
          advanceChar(c);
          if (c == 0x22) {
            closed = true;
            break;
          }
        }
        tokens.add(
          FeelToken(
            kind: closed
                ? FeelTokenKind.temporalLiteral
                : FeelTokenKind.invalid,
            text: source.substring(start, i),
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // String literal "..."
      if (ch == 0x22) {
        advanceChar(ch);
        var closed = false;
        while (i < len) {
          final c = source.codeUnitAt(i);
          if (c == 0x5C && i + 1 < len) {
            advanceChar(c);
            advanceChar(source.codeUnitAt(i));
            continue;
          }
          advanceChar(c);
          if (c == 0x22) {
            closed = true;
            break;
          }
        }
        tokens.add(
          FeelToken(
            kind: closed ? FeelTokenKind.stringLiteral : FeelTokenKind.invalid,
            text: source.substring(start, i),
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // Backtick-escaped identifier `...`
      if (ch == 0x60) {
        advanceChar(ch);
        var closed = false;
        while (i < len) {
          final c = source.codeUnitAt(i);
          if (c == 0x0A) break;
          advanceChar(c);
          if (c == 0x60) {
            closed = true;
            break;
          }
        }
        tokens.add(
          FeelToken(
            kind: closed ? FeelTokenKind.identifier : FeelTokenKind.invalid,
            text: source.substring(start, i),
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // DMN unary-test placeholder identifier (?)
      if (ch == 0x3F) {
        advanceChar(ch);
        tokens.add(
          FeelToken(
            kind: FeelTokenKind.identifier,
            text: '?',
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // Range dots ..
      if (ch == 0x2E && i + 1 < len && source.codeUnitAt(i + 1) == 0x2E) {
        advanceChar(ch);
        advanceChar(0x2E);
        tokens.add(
          FeelToken(
            kind: FeelTokenKind.rangeDots,
            text: '..',
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // Numbers (digits or leading '.' followed by digit)
      if (isDigit(ch) ||
          (ch == 0x2E && i + 1 < len && isDigit(source.codeUnitAt(i + 1)))) {
        if (ch == 0x2E) {
          advanceChar(ch);
        }
        while (i < len && isDigit(source.codeUnitAt(i))) {
          advanceChar(source.codeUnitAt(i));
        }
        if (i < len &&
            source.codeUnitAt(i) == 0x2E &&
            i + 1 < len &&
            source.codeUnitAt(i + 1) != 0x2E &&
            isDigit(source.codeUnitAt(i + 1))) {
          advanceChar(0x2E);
          while (i < len && isDigit(source.codeUnitAt(i))) {
            advanceChar(source.codeUnitAt(i));
          }
        }
        if (i < len &&
            (source.codeUnitAt(i) == 0x65 || source.codeUnitAt(i) == 0x45)) {
          final saveI = i;
          final saveLine = line;
          final saveCol = col;
          advanceChar(source.codeUnitAt(i));
          if (i < len &&
              (source.codeUnitAt(i) == 0x2B || source.codeUnitAt(i) == 0x2D)) {
            advanceChar(source.codeUnitAt(i));
          }
          if (i < len && isDigit(source.codeUnitAt(i))) {
            while (i < len && isDigit(source.codeUnitAt(i))) {
              advanceChar(source.codeUnitAt(i));
            }
          } else {
            // Rewind invalid exponent suffix so parser flags trailing ident cleanly.
            i = saveI;
            line = saveLine;
            col = saveCol;
          }
        }
        tokens.add(
          FeelToken(
            kind: FeelTokenKind.numberLiteral,
            text: source.substring(start, i),
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // Identifiers / keywords
      if (isIdentStart(ch)) {
        while (i < len && isIdentPart(source.codeUnitAt(i))) {
          advanceChar(source.codeUnitAt(i));
        }
        final word = source.substring(start, i);
        final FeelTokenKind kind;
        if (word == 'true' || word == 'false') {
          kind = FeelTokenKind.booleanLiteral;
        } else if (word == 'null') {
          kind = FeelTokenKind.nullLiteral;
        } else if (feelKeywords.contains(word)) {
          kind = FeelTokenKind.keyword;
        } else {
          kind = FeelTokenKind.identifier;
        }
        tokens.add(
          FeelToken(
            kind: kind,
            text: word,
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // Two-character operators: !=, <=, >=, **, ->
      if (i + 1 < len) {
        final two = source.substring(i, i + 2);
        if (two == '!=' ||
            two == '<=' ||
            two == '>=' ||
            two == '**' ||
            two == '->') {
          advanceChar(ch);
          advanceChar(source.codeUnitAt(i));
          tokens.add(
            FeelToken(
              kind: FeelTokenKind.operator,
              text: two,
              start: start,
              end: i,
              line: sLine,
              column: sCol,
            ),
          );
          continue;
        }
      }

      // Single-character operators and punctuation
      if (ch == 0x2B || // +
          ch == 0x2D || // -
          ch == 0x2A || // *
          ch == 0x2F || // /
          ch == 0x3D || // =
          ch == 0x3C || // <
          ch == 0x3E) {
        advanceChar(ch);
        tokens.add(
          FeelToken(
            kind: FeelTokenKind.operator,
            text: source.substring(start, i),
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      if (ch == 0x28 || // (
          ch == 0x29 || // )
          ch == 0x5B || // [
          ch == 0x5D || // ]
          ch == 0x7B || // {
          ch == 0x7D || // }
          ch == 0x2C || // ,
          ch == 0x3A || // :
          ch == 0x2E) {
        advanceChar(ch);
        tokens.add(
          FeelToken(
            kind: FeelTokenKind.punctuation,
            text: source.substring(start, i),
            start: start,
            end: i,
            line: sLine,
            column: sCol,
          ),
        );
        continue;
      }

      // Unknown character -> invalid token so highlighter + parser surface error span cleanly
      advanceChar(ch);
      tokens.add(
        FeelToken(
          kind: FeelTokenKind.invalid,
          text: source.substring(start, i),
          start: start,
          end: i,
          line: sLine,
          column: sCol,
        ),
      );
    }

    _markBuiltinCalls(tokens);

    tokens.add(
      FeelToken(
        kind: FeelTokenKind.eof,
        text: '',
        start: len,
        end: len,
        line: line,
        column: col,
      ),
    );
    return tokens;
  }

  /// Marks single- and multi-word built-in function name tokens (e.g.
  /// `string length(...)`, `days and time duration(...)`) as
  /// [FeelTokenKind.builtinFunction] when followed by `(`.
  static void _markBuiltinCalls(List<FeelToken> tokens) {
    final codeIdx = <int>[];
    for (var idx = 0; idx < tokens.length; idx++) {
      if (!tokens[idx].isTrivia) codeIdx.add(idx);
    }
    for (var ci = 0; ci < codeIdx.length; ci++) {
      final t = tokens[codeIdx[ci]];
      if (t.kind != FeelTokenKind.identifier &&
          t.kind != FeelTokenKind.keyword) {
        continue;
      }
      // Try longest multi-word built-in phrase up to 4 words before '('.
      for (var wordLen = 4; wordLen >= 1; wordLen--) {
        if (ci + wordLen >= codeIdx.length) continue;
        final openParen = tokens[codeIdx[ci + wordLen]];
        if (openParen.text != '(') continue;

        final words = <String>[];
        var validPhrase = true;
        for (var k = 0; k < wordLen; k++) {
          final wTok = tokens[codeIdx[ci + k]];
          if (wTok.kind != FeelTokenKind.identifier &&
              wTok.kind != FeelTokenKind.keyword) {
            validPhrase = false;
            break;
          }
          words.add(wTok.text);
        }
        if (!validPhrase) continue;
        final joined = words.join(' ');
        if (feelBuiltinMap.containsKey(joined)) {
          for (var k = 0; k < wordLen; k++) {
            final orig = tokens[codeIdx[ci + k]];
            tokens[codeIdx[ci + k]] = FeelToken(
              kind: FeelTokenKind.builtinFunction,
              text: orig.text,
              start: orig.start,
              end: orig.end,
              line: orig.line,
              column: orig.column,
            );
          }
          ci += wordLen - 1;
          break;
        }
      }
    }
  }
}
