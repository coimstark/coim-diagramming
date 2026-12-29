import 'feel_token.dart';

/// Grammar mode for [FeelParser.parse].
enum FeelDialect {
  /// Full DMN FEEL expression (default for sequence flows, scripts, mappings).
  expression,

  /// FEEL unary tests (decision table inputs, simple range/comparison checks).
  unaryTests,
}

/// Diagnostic severity reported by [FeelParser].
enum FeelDiagnosticSeverity { error, warning }

/// Syntax or semantic diagnostic with source offsets and 1-based line/column.
final class FeelDiagnostic {
  const FeelDiagnostic({
    required this.severity,
    required this.code,
    required this.message,
    required this.start,
    required this.end,
    required this.line,
    required this.column,
  });

  final FeelDiagnosticSeverity severity;
  final String code;
  final String message;
  final int start;
  final int end;
  final int line;
  final int column;

  @override
  String toString() =>
      '[$line:$column ${severity.name}:$code] $message ($start..$end)';
}

/// Base class for error-tolerant FEEL AST nodes.
sealed class FeelAstNode {
  const FeelAstNode({required this.start, required this.end});

  final int start;
  final int end;
}

/// AST node representing a literal value (number, string, boolean, null, or temporal).
final class FeelLiteralNode extends FeelAstNode {
  const FeelLiteralNode({
    required super.start,
    required super.end,
    required this.kind,
    required this.raw,
  });

  final FeelTokenKind kind;
  final String raw;
}

/// AST node representing a variable or symbol identifier reference.
final class FeelIdentifierNode extends FeelAstNode {
  const FeelIdentifierNode({
    required super.start,
    required super.end,
    required this.name,
  });

  final String name;
}

/// AST node representing a unary operator expression (such as negation).
final class FeelUnaryNode extends FeelAstNode {
  const FeelUnaryNode({
    required super.start,
    required super.end,
    required this.operator,
    required this.operand,
  });

  final String operator;
  final FeelAstNode operand;
}

/// AST node representing a binary operator expression.
final class FeelBinaryNode extends FeelAstNode {
  const FeelBinaryNode({
    required super.start,
    required super.end,
    required this.operator,
    required this.left,
    required this.right,
  });

  final String operator;
  final FeelAstNode left;
  final FeelAstNode right;
}

/// AST node representing a `value between low and high` expression.
final class FeelBetweenNode extends FeelAstNode {
  const FeelBetweenNode({
    required super.start,
    required super.end,
    required this.target,
    required this.low,
    required this.high,
  });

  final FeelAstNode target;
  final FeelAstNode low;
  final FeelAstNode high;
}

/// AST node representing an `if cond then ... else ...` expression.
final class FeelIfNode extends FeelAstNode {
  const FeelIfNode({
    required super.start,
    required super.end,
    required this.condition,
    required this.thenBranch,
    required this.elseBranch,
  });

  final FeelAstNode condition;
  final FeelAstNode thenBranch;
  final FeelAstNode elseBranch;
}

/// Variable binding paired with its iterable expression in `for`/`some`/`every`.
final class FeelIterationBinding {
  const FeelIterationBinding({required this.variable, required this.domain});
  final String variable;
  final FeelAstNode domain;
}

/// AST node representing a `for ... return ...` iteration expression.
final class FeelForNode extends FeelAstNode {
  const FeelForNode({
    required super.start,
    required super.end,
    required this.bindings,
    required this.body,
  });

  final List<FeelIterationBinding> bindings;
  final FeelAstNode body;
}

/// AST node representing a `some` or `every` quantified expression.
final class FeelQuantifiedNode extends FeelAstNode {
  const FeelQuantifiedNode({
    required super.start,
    required super.end,
    required this.quantifier,
    required this.bindings,
    required this.satisfies,
  });

  final String quantifier;
  final List<FeelIterationBinding> bindings;
  final FeelAstNode satisfies;
}

/// AST node representing a `function(params) body` definition.
final class FeelFunctionDefNode extends FeelAstNode {
  const FeelFunctionDefNode({
    required super.start,
    required super.end,
    required this.parameters,
    required this.external,
    required this.body,
  });

  final List<String> parameters;
  final bool external;
  final FeelAstNode body;
}

/// Single positional or named argument in a FEEL function invocation.
final class FeelCallArg {
  const FeelCallArg({this.name, required this.value});
  final String? name;
  final FeelAstNode value;
}

/// AST node representing a function call expression.
final class FeelCallNode extends FeelAstNode {
  const FeelCallNode({
    required super.start,
    required super.end,
    required this.callee,
    required this.arguments,
  });

  final FeelAstNode callee;
  final List<FeelCallArg> arguments;
}

/// AST node representing a member path lookup (`a.b`).
final class FeelPathNode extends FeelAstNode {
  const FeelPathNode({
    required super.start,
    required super.end,
    required this.target,
    required this.property,
  });

  final FeelAstNode target;
  final String property;
}

/// AST node representing a list filter expression (`items[pred]`).
final class FeelFilterNode extends FeelAstNode {
  const FeelFilterNode({
    required super.start,
    required super.end,
    required this.target,
    required this.filter,
  });

  final FeelAstNode target;
  final FeelAstNode filter;
}

/// AST node representing a list literal (`[a, b, ...]`).
final class FeelListNode extends FeelAstNode {
  const FeelListNode({
    required super.start,
    required super.end,
    required this.items,
  });

  final List<FeelAstNode> items;
}

/// Single key-value entry inside a FEEL context literal.
final class FeelContextEntry {
  const FeelContextEntry({required this.key, required this.value});
  final String key;
  final FeelAstNode value;
}

/// AST node representing a context literal (`{k: v, ...}`).
final class FeelContextNode extends FeelAstNode {
  const FeelContextNode({
    required super.start,
    required super.end,
    required this.entries,
  });

  final List<FeelContextEntry> entries;
}

/// AST node representing an open or closed interval range (`[a..b]`).
final class FeelRangeNode extends FeelAstNode {
  const FeelRangeNode({
    required super.start,
    required super.end,
    required this.startInclusive,
    required this.endInclusive,
    required this.low,
    required this.high,
  });

  final bool startInclusive;
  final bool endInclusive;
  final FeelAstNode low;
  final FeelAstNode high;
}

/// AST node representing comma-separated unary tests.
final class FeelUnaryTestsNode extends FeelAstNode {
  const FeelUnaryTestsNode({
    required super.start,
    required super.end,
    required this.negated,
    required this.tests,
  });

  final bool negated;
  final List<FeelAstNode> tests;
}

/// AST placeholder node emitted when parsing encounters invalid syntax.
final class FeelErrorNode extends FeelAstNode {
  const FeelErrorNode({required super.start, required super.end});
}

/// Complete parse result containing tokens, diagnostics, and root AST node.
final class FeelParseResult {
  const FeelParseResult({
    required this.source,
    required this.tokens,
    required this.diagnostics,
    required this.ast,
    required this.dialect,
    required this.hadLeadingEquals,
  });

  final String source;
  final List<FeelToken> tokens;
  final List<FeelDiagnostic> diagnostics;
  final FeelAstNode? ast;
  final FeelDialect dialect;
  final bool hadLeadingEquals;

  bool get isValid =>
      diagnostics.every((d) => d.severity != FeelDiagnosticSeverity.error);
}

/// Error-recovering recursive-descent FEEL parser for DMN / Camunda FEEL
/// expressions and unary tests.
final class FeelParser {
  FeelParser._(
    this._source,
    this._allTokens,
    this._tokens,
    this.dialect,
    this.hadLeadingEquals,
  );

  final String _source;
  final List<FeelToken> _allTokens;
  final List<FeelToken> _tokens;
  final FeelDialect dialect;
  final bool hadLeadingEquals;

  int _pos = 0;
  final List<FeelDiagnostic> _diagnostics = <FeelDiagnostic>[];

  static final RegExp _isoDateRe = RegExp(r'^-?\d{4,}-\d{2}-\d{2}$');
  static final RegExp _isoTimeRe = RegExp(
    r'^\d{2}:\d{2}:\d{2}(\.\d+)?(Z|[+-]\d{2}:\d{2}|@[A-Za-z_/+.-]+)?$',
  );
  static final RegExp _isoDateTimeRe = RegExp(
    r'^-?\d{4,}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?(Z|[+-]\d{2}:\d{2}|@[A-Za-z_/+.-]+)?$',
  );
  static final RegExp _isoDurationRe = RegExp(
    r'^-?P(?!$)((\d+Y)?(\d+M)?(\d+W)?(\d+D)?(T(?!$)(\d+H)?(\d+M)?(\d+(\.\d+)?S)?)?)$',
  );

  static FeelParseResult parse(
    String source, {
    FeelDialect dialect = FeelDialect.expression,
    bool allowLeadingEquals = true,
  }) {
    final allTokens = FeelLexer.tokenize(
      source,
      leadingEqualsMode: allowLeadingEquals,
    );

    final codeTokens = <FeelToken>[];
    final diagnostics = <FeelDiagnostic>[];
    var hadLeadingEquals = false;

    for (final t in allTokens) {
      if (t.isTrivia) continue;
      if (allowLeadingEquals &&
          !hadLeadingEquals &&
          codeTokens.isEmpty &&
          t.kind == FeelTokenKind.operator &&
          t.text == '=') {
        hadLeadingEquals = true;
        continue;
      }
      codeTokens.add(t);
    }

    final parser = FeelParser._(
      source,
      allTokens,
      codeTokens,
      dialect,
      hadLeadingEquals,
    );
    diagnostics.addAll(parser._collectLexErrors(allTokens));
    final ast = parser._parseRoot();
    diagnostics.addAll(parser._diagnostics);

    return FeelParseResult(
      source: source,
      tokens: allTokens,
      diagnostics: List<FeelDiagnostic>.unmodifiable(diagnostics),
      ast: ast,
      dialect: dialect,
      hadLeadingEquals: hadLeadingEquals,
    );
  }

  List<FeelDiagnostic> _collectLexErrors(List<FeelToken> tokens) {
    final out = <FeelDiagnostic>[];
    for (final t in tokens) {
      if (t.kind != FeelTokenKind.invalid) continue;
      final String msg;
      final String code;
      if (t.text.startsWith('/*')) {
        code = 'UNTERMINATED_COMMENT';
        msg = 'Unterminated block comment "/* ... */".';
      } else if (t.text.startsWith('@"')) {
        code = 'UNTERMINATED_TEMPORAL';
        msg = 'Unterminated temporal literal @"...".';
      } else if (t.text.startsWith('"')) {
        code = 'UNTERMINATED_STRING';
        msg = 'Unterminated string literal.';
      } else if (t.text.startsWith('`')) {
        code = 'UNTERMINATED_IDENTIFIER';
        msg = 'Unterminated backtick identifier.';
      } else {
        code = 'UNEXPECTED_CHARACTER';
        msg = 'Unexpected character "${t.text}".';
      }
      out.add(
        FeelDiagnostic(
          severity: FeelDiagnosticSeverity.error,
          code: code,
          message: msg,
          start: t.start,
          end: t.end,
          line: t.line,
          column: t.column,
        ),
      );
    }
    return out;
  }

  FeelToken get _cur => _pos < _tokens.length ? _tokens[_pos] : _tokens.last;

  FeelToken _peek([int offset = 1]) {
    final idx = _pos + offset;
    if (idx < 0 || idx >= _tokens.length) return _tokens.last;
    return _tokens[idx];
  }

  FeelToken _advance() {
    final t = _cur;
    if (t.kind != FeelTokenKind.eof) _pos++;
    return t;
  }

  bool _at(String text) => _cur.text == text && _cur.kind != FeelTokenKind.eof;

  bool _atKeyword(String kw) =>
      _cur.kind == FeelTokenKind.keyword && _cur.text == kw;

  void _error(String code, String message, [FeelToken? token]) {
    final t = token ?? _cur;
    final safeStart = t.start.clamp(0, _source.length);
    final safeEnd = t.end.clamp(safeStart, _source.length);
    _diagnostics.add(
      FeelDiagnostic(
        severity: FeelDiagnosticSeverity.error,
        code: code,
        message: message,
        start: safeStart,
        end: safeEnd,
        line: t.line,
        column: t.column,
      ),
    );
  }

  FeelAstNode? _parseRoot() {
    if (_cur.kind == FeelTokenKind.eof) {
      if (hadLeadingEquals) {
        _error('EMPTY_EXPRESSION', 'Expected FEEL expression after "=".');
        return FeelErrorNode(start: _cur.start, end: _cur.end);
      }
      if (dialect == FeelDialect.unaryTests) {
        return FeelUnaryTestsNode(
          start: 0,
          end: 0,
          negated: false,
          tests: const <FeelAstNode>[],
        );
      }
      _error('EMPTY_EXPRESSION', 'Expected FEEL expression.');
      return FeelErrorNode(start: 0, end: 0);
    }

    final node = dialect == FeelDialect.unaryTests
        ? _parseUnaryTests()
        : _parseExpression();

    if (_cur.kind != FeelTokenKind.eof) {
      _error(
        'UNEXPECTED_TOKEN',
        'Unexpected token "${_cur.text}" after expression.',
        _cur,
      );
    }
    return node;
  }

  FeelAstNode _parseUnaryTests() {
    final start = _cur.start;
    if (_at('-') && _peek().kind == FeelTokenKind.eof) {
      final dash = _advance();
      return FeelUnaryTestsNode(
        start: start,
        end: dash.end,
        negated: false,
        tests: <FeelAstNode>[
          FeelLiteralNode(
            start: dash.start,
            end: dash.end,
            kind: FeelTokenKind.operator,
            raw: '-',
          ),
        ],
      );
    }

    var negated = false;
    var wrappedNegation = false;
    if ((_atKeyword('not') ||
            _cur.kind == FeelTokenKind.builtinFunction && _cur.text == 'not') &&
        _peek().text == '(') {
      _advance(); // not
      _advance(); // (
      negated = true;
      wrappedNegation = true;
    }

    final tests = <FeelAstNode>[];
    tests.add(_parseSingleUnaryTest());
    while (_at(',')) {
      _advance();
      if (_cur.kind == FeelTokenKind.eof || (wrappedNegation && _at(')'))) {
        _error('TRAILING_COMMA', 'Expected test after ",".');
        break;
      }
      tests.add(_parseSingleUnaryTest());
    }

    var end = tests.last.end;
    if (wrappedNegation) {
      if (_at(')')) {
        end = _advance().end;
      } else {
        _error('MISSING_CLOSING_PAREN', 'Expected ")" to close not(...).');
      }
    }

    return FeelUnaryTestsNode(
      start: start,
      end: end,
      negated: negated,
      tests: tests,
    );
  }

  FeelAstNode _parseSingleUnaryTest() {
    if (_cur.kind == FeelTokenKind.operator &&
        const <String>{'<', '<=', '>', '>=', '=', '!='}.contains(_cur.text)) {
      final op = _advance();
      final rhs = _parseExpression();
      return FeelUnaryNode(
        start: op.start,
        end: rhs.end,
        operator: op.text,
        operand: rhs,
      );
    }
    return _parseExpression();
  }

  FeelAstNode _parseExpression() {
    if (_atKeyword('if')) return _parseIf();
    if (_atKeyword('for')) return _parseFor();
    if (_atKeyword('some') || _atKeyword('every')) return _parseQuantified();
    if (_atKeyword('function')) return _parseFunctionDef();
    return _parseDisjunction();
  }

  FeelAstNode _parseIf() {
    final start = _advance().start; // if
    final cond = _parseExpression();
    if (!_atKeyword('then')) {
      _error(
        'MISSING_THEN',
        'Expected "then" in "if ... then ... else" expression.',
      );
      return FeelErrorNode(start: start, end: cond.end);
    }
    _advance(); // then
    final thenBranch = _parseExpression();
    if (!_atKeyword('else')) {
      _error(
        'MISSING_ELSE',
        'Expected "else" in "if ... then ... else" expression.',
      );
      return FeelErrorNode(start: start, end: thenBranch.end);
    }
    _advance(); // else
    final elseBranch = _parseExpression();
    return FeelIfNode(
      start: start,
      end: elseBranch.end,
      condition: cond,
      thenBranch: thenBranch,
      elseBranch: elseBranch,
    );
  }

  FeelAstNode _parseFor() {
    final start = _advance().start; // for
    final bindings = _parseIterationBindings();
    if (!_atKeyword('return')) {
      _error(
        'MISSING_RETURN',
        'Expected "return" in "for ... in ... return" expression.',
      );
      return FeelErrorNode(start: start, end: _cur.end);
    }
    _advance(); // return
    final body = _parseExpression();
    return FeelForNode(
      start: start,
      end: body.end,
      bindings: bindings,
      body: body,
    );
  }

  FeelAstNode _parseQuantified() {
    final quantTok = _advance(); // some | every
    final bindings = _parseIterationBindings();
    if (!_atKeyword('satisfies')) {
      _error(
        'MISSING_SATISFIES',
        'Expected "satisfies" in "${quantTok.text} ... in ... satisfies" expression.',
      );
      return FeelErrorNode(start: quantTok.start, end: _cur.end);
    }
    _advance(); // satisfies
    final expr = _parseExpression();
    return FeelQuantifiedNode(
      start: quantTok.start,
      end: expr.end,
      quantifier: quantTok.text,
      bindings: bindings,
      satisfies: expr,
    );
  }

  List<FeelIterationBinding> _parseIterationBindings() {
    final bindings = <FeelIterationBinding>[];
    do {
      if (_cur.kind != FeelTokenKind.identifier &&
          _cur.kind != FeelTokenKind.keyword) {
        _error('EXPECTED_VARIABLE', 'Expected loop variable name.');
        break;
      }
      final varName = _advance().text;
      if (!_atKeyword('in')) {
        _error('EXPECTED_IN', 'Expected "in" after variable "$varName".');
        break;
      }
      _advance(); // in
      var domain = _parseExpression();
      if (_at('..')) {
        _advance();
        final hi = _parseExpression();
        domain = FeelRangeNode(
          start: domain.start,
          end: hi.end,
          startInclusive: true,
          endInclusive: true,
          low: domain,
          high: hi,
        );
      }
      bindings.add(FeelIterationBinding(variable: varName, domain: domain));
    } while (_at(',') && _advance().text == ',');
    return bindings;
  }

  FeelAstNode _parseFunctionDef() {
    final start = _advance().start; // function
    final params = <String>[];
    if (!_at('(')) {
      _error('MISSING_PAREN', 'Expected "(" after "function".');
      return FeelErrorNode(start: start, end: _cur.end);
    }
    _advance(); // (
    if (!_at(')')) {
      while (true) {
        if (_cur.kind != FeelTokenKind.identifier &&
            _cur.kind != FeelTokenKind.keyword) {
          _error('EXPECTED_PARAM', 'Expected parameter name.');
          break;
        }
        params.add(_advance().text);
        if (_at(':')) {
          _advance();
          _parseTypeRef();
        }
        if (!_at(',')) break;
        _advance();
      }
    }
    if (_at(')')) {
      _advance();
    } else {
      _error(
        'MISSING_CLOSING_PAREN',
        'Expected ")" closing function parameters.',
      );
    }
    var external = false;
    if (_atKeyword('external')) {
      _advance();
      external = true;
    }
    final body = _parseExpression();
    return FeelFunctionDefNode(
      start: start,
      end: body.end,
      parameters: params,
      external: external,
      body: body,
    );
  }

  void _parseTypeRef() {
    // Handles FEEL type annotations like string, number, list<string>, context<...>
    if (_cur.kind == FeelTokenKind.identifier ||
        _cur.kind == FeelTokenKind.keyword) {
      _advance();
      if (_at('<')) {
        _advance();
        _parseTypeRef();
        if (_at('>')) _advance();
      }
    }
  }

  FeelAstNode _parseDisjunction() {
    var left = _parseConjunction();
    while (_atKeyword('or')) {
      final op = _advance().text;
      final right = _parseConjunction();
      left = FeelBinaryNode(
        start: left.start,
        end: right.end,
        operator: op,
        left: left,
        right: right,
      );
    }
    return left;
  }

  FeelAstNode _parseConjunction() {
    var left = _parseComparison();
    while (_atKeyword('and')) {
      final op = _advance().text;
      final right = _parseComparison();
      left = FeelBinaryNode(
        start: left.start,
        end: right.end,
        operator: op,
        left: left,
        right: right,
      );
    }
    return left;
  }

  FeelAstNode _parseComparison() {
    final left = _parseAdditive();
    if (_at('=') ||
        _at('!=') ||
        _at('<') ||
        _at('<=') ||
        _at('>') ||
        _at('>=')) {
      final op = _advance().text;
      final right = _parseAdditive();
      return FeelBinaryNode(
        start: left.start,
        end: right.end,
        operator: op,
        left: left,
        right: right,
      );
    }
    if (_atKeyword('between')) {
      _advance();
      final low = _parseAdditive();
      if (!_atKeyword('and')) {
        _error(
          'MISSING_AND',
          'Expected "and" in "between ... and ..." comparison.',
        );
        return FeelBetweenNode(
          start: left.start,
          end: low.end,
          target: left,
          low: low,
          high: FeelErrorNode(start: low.end, end: low.end),
        );
      }
      _advance();
      final high = _parseAdditive();
      return FeelBetweenNode(
        start: left.start,
        end: high.end,
        target: left,
        low: low,
        high: high,
      );
    }
    if (_atKeyword('in')) {
      _advance();
      final test = _parseSingleUnaryTest();
      return FeelBinaryNode(
        start: left.start,
        end: test.end,
        operator: 'in',
        left: left,
        right: test,
      );
    }
    if (_atKeyword('instance')) {
      _advance();
      if (!_atKeyword('of')) {
        _error('MISSING_OF', 'Expected "of" after "instance".');
      } else {
        _advance();
      }
      final typeStart = _cur.start;
      _parseTypeRef();
      final typeEnd = _pos > 0
          ? _allTokens
                .lastWhere(
                  (t) => !t.isTrivia && t.start < _cur.start,
                  orElse: () => _cur,
                )
                .end
          : typeStart;
      return FeelBinaryNode(
        start: left.start,
        end: typeEnd,
        operator: 'instance of',
        left: left,
        right: FeelIdentifierNode(
          start: typeStart,
          end: typeEnd,
          name: _source
              .substring(
                typeStart.clamp(0, _source.length),
                typeEnd.clamp(typeStart, _source.length),
              )
              .trim(),
        ),
      );
    }
    return left;
  }

  FeelAstNode _parseAdditive() {
    var left = _parseMultiplicative();
    while (_at('+') || _at('-')) {
      final op = _advance().text;
      final right = _parseMultiplicative();
      left = FeelBinaryNode(
        start: left.start,
        end: right.end,
        operator: op,
        left: left,
        right: right,
      );
    }
    return left;
  }

  FeelAstNode _parseMultiplicative() {
    var left = _parseExponentiation();
    while (_at('*') || _at('/')) {
      final op = _advance().text;
      final right = _parseExponentiation();
      left = FeelBinaryNode(
        start: left.start,
        end: right.end,
        operator: op,
        left: left,
        right: right,
      );
    }
    return left;
  }

  FeelAstNode _parseExponentiation() {
    final left = _parseUnary();
    if (_at('**')) {
      _advance();
      final right = _parseExponentiation();
      return FeelBinaryNode(
        start: left.start,
        end: right.end,
        operator: '**',
        left: left,
        right: right,
      );
    }
    return left;
  }

  FeelAstNode _parseUnary() {
    if (_at('-')) {
      final op = _advance();
      final operand = _parseUnary();
      return FeelUnaryNode(
        start: op.start,
        end: operand.end,
        operator: '-',
        operand: operand,
      );
    }
    if (_atKeyword('not')) {
      final op = _advance();
      final operand = _parseUnary();
      return FeelUnaryNode(
        start: op.start,
        end: operand.end,
        operator: 'not',
        operand: operand,
      );
    }
    return _parsePostfix();
  }

  FeelAstNode _parsePostfix() {
    var expr = _parsePrimary();
    while (true) {
      if (_at('.')) {
        _advance();
        if (_cur.kind == FeelTokenKind.identifier ||
            _cur.kind == FeelTokenKind.keyword ||
            _cur.kind == FeelTokenKind.builtinFunction) {
          final prop = _advance();
          expr = FeelPathNode(
            start: expr.start,
            end: prop.end,
            target: expr,
            property: prop.text,
          );
        } else {
          _error('EXPECTED_PROPERTY', 'Expected property name after ".". ');
          break;
        }
      } else if (_at('[')) {
        _advance();
        if (_at(']')) {
          final close = _advance();
          _error(
            'EMPTY_FILTER',
            'Expected filter expression inside "[...]".',
            close,
          );
          expr = FeelFilterNode(
            start: expr.start,
            end: close.end,
            target: expr,
            filter: FeelErrorNode(start: close.start, end: close.end),
          );
          continue;
        }
        final filter = _parseExpression();
        var end = filter.end;
        if (_at(']')) {
          end = _advance().end;
        } else {
          _error('MISSING_CLOSING_BRACKET', 'Expected "]" closing filter.');
        }
        expr = FeelFilterNode(
          start: expr.start,
          end: end,
          target: expr,
          filter: filter,
        );
      } else if (_at('(')) {
        expr = _parseInvocation(expr);
      } else {
        break;
      }
    }
    return expr;
  }

  FeelAstNode _parseInvocation(FeelAstNode callee) {
    _advance(); // (
    final args = <FeelCallArg>[];
    if (!_at(')')) {
      while (true) {
        String? namedArg;
        if ((_cur.kind == FeelTokenKind.identifier ||
                _cur.kind == FeelTokenKind.keyword) &&
            _peek().text == ':') {
          namedArg = _advance().text;
          _advance(); // :
        }
        final val = _parseExpression();
        args.add(FeelCallArg(name: namedArg, value: val));
        if (!_at(',')) break;
        _advance();
        if (_at(')')) {
          _error('TRAILING_COMMA', 'Expected argument after ",".');
          break;
        }
      }
    }
    var end = args.isEmpty ? callee.end : args.last.value.end;
    if (_at(')')) {
      end = _advance().end;
    } else {
      _error(
        'MISSING_CLOSING_PAREN',
        'Expected ")" closing function arguments.',
      );
    }
    return FeelCallNode(
      start: callee.start,
      end: end,
      callee: callee,
      arguments: args,
    );
  }

  FeelAstNode _parsePrimary() {
    final t = _cur;
    switch (t.kind) {
      case FeelTokenKind.numberLiteral:
      case FeelTokenKind.stringLiteral:
      case FeelTokenKind.booleanLiteral:
      case FeelTokenKind.nullLiteral:
        _advance();
        return FeelLiteralNode(
          start: t.start,
          end: t.end,
          kind: t.kind,
          raw: t.text,
        );

      case FeelTokenKind.temporalLiteral:
        _advance();
        _validateTemporalLiteral(t);
        return FeelLiteralNode(
          start: t.start,
          end: t.end,
          kind: t.kind,
          raw: t.text,
        );

      case FeelTokenKind.builtinFunction:
        final words = <FeelToken>[_advance()];
        while (_cur.kind == FeelTokenKind.builtinFunction) {
          words.add(_advance());
        }
        final name = words.map((w) => w.text).join(' ');
        return FeelIdentifierNode(
          start: words.first.start,
          end: words.last.end,
          name: name,
        );

      case FeelTokenKind.identifier:
        _advance();
        return FeelIdentifierNode(start: t.start, end: t.end, name: t.text);

      case FeelTokenKind.invalid:
        _advance();
        return FeelErrorNode(start: t.start, end: t.end);

      case FeelTokenKind.punctuation:
        if (t.text == '(') return _parseParenOrOpenRange();
        if (t.text == '[') return _parseListOrClosedRange();
        if (t.text == '{') return _parseContext();
        break;

      case FeelTokenKind.keyword:
      case FeelTokenKind.operator:
      case FeelTokenKind.rangeDots:
      case FeelTokenKind.comment:
      case FeelTokenKind.whitespace:
      case FeelTokenKind.eof:
        break;
    }

    _error(
      'EXPECTED_EXPRESSION',
      t.kind == FeelTokenKind.eof
          ? 'Unexpected end of expression.'
          : 'Expected expression, found "${t.text}".',
      t,
    );
    if (t.kind != FeelTokenKind.eof) _advance();
    return FeelErrorNode(start: t.start, end: t.end);
  }

  FeelAstNode _parseParenOrOpenRange() {
    final open = _advance(); // (
    if (_at(')')) {
      final close = _advance();
      _error(
        'EMPTY_PARENS',
        'Empty parentheses "()" are not valid FEEL.',
        close,
      );
      return FeelErrorNode(start: open.start, end: close.end);
    }
    final first = _parseExpression();
    if (_at('..')) {
      _advance(); // ..
      final second = _parseExpression();
      var endInclusive = false;
      var end = second.end;
      if (_at(']')) {
        endInclusive = true;
        end = _advance().end;
      } else if (_at(')')) {
        end = _advance().end;
      } else {
        _error('MISSING_RANGE_END', 'Expected ")" or "]" closing interval.');
      }
      return FeelRangeNode(
        start: open.start,
        end: end,
        startInclusive: false,
        endInclusive: endInclusive,
        low: first,
        high: second,
      );
    }
    if (_at(')')) {
      _advance();
    } else {
      _error(
        'MISSING_CLOSING_PAREN',
        'Expected ")" closing parenthesized expression.',
      );
    }
    return first;
  }

  FeelAstNode _parseListOrClosedRange() {
    final open = _advance(); // [
    if (_at(']')) {
      final close = _advance();
      return FeelListNode(
        start: open.start,
        end: close.end,
        items: const <FeelAstNode>[],
      );
    }
    final first = _parseExpression();
    if (_at('..')) {
      _advance(); // ..
      final second = _parseExpression();
      var endInclusive = false;
      int end = second.end;
      if (_at(']')) {
        endInclusive = true;
        end = _advance().end;
      } else if (_at(')')) {
        end = _advance().end;
      } else {
        _error('MISSING_RANGE_END', 'Expected "]" or ")" closing interval.');
      }
      return FeelRangeNode(
        start: open.start,
        end: end,
        startInclusive: true,
        endInclusive: endInclusive,
        low: first,
        high: second,
      );
    }

    final items = <FeelAstNode>[first];
    while (_at(',')) {
      _advance();
      if (_at(']')) {
        _error('TRAILING_COMMA', 'Expected list element after ",".');
        break;
      }
      items.add(_parseExpression());
    }
    var end = items.last.end;
    if (_at(']')) {
      end = _advance().end;
    } else {
      _error('MISSING_CLOSING_BRACKET', 'Expected "]" closing list literal.');
    }
    return FeelListNode(start: open.start, end: end, items: items);
  }

  FeelAstNode _parseContext() {
    final open = _advance(); // {
    final entries = <FeelContextEntry>[];
    final seenKeys = <String>{};

    if (!_at('}')) {
      while (true) {
        final keyTok = _cur;
        String keyName;
        if (keyTok.kind == FeelTokenKind.identifier ||
            keyTok.kind == FeelTokenKind.keyword ||
            keyTok.kind == FeelTokenKind.builtinFunction) {
          keyName = _advance().text;
        } else if (keyTok.kind == FeelTokenKind.stringLiteral) {
          final raw = _advance().text;
          keyName = raw.length >= 2 ? raw.substring(1, raw.length - 1) : raw;
        } else {
          _error(
            'EXPECTED_CONTEXT_KEY',
            'Expected context entry key inside "{ ... }".',
            keyTok,
          );
          break;
        }

        if (!seenKeys.add(keyName)) {
          _error(
            'DUPLICATE_CONTEXT_KEY',
            'Duplicate context key "$keyName".',
            keyTok,
          );
        }

        if (!_at(':')) {
          _error('MISSING_COLON', 'Expected ":" after context key "$keyName".');
          break;
        }
        _advance(); // :

        final val = _parseExpression();
        entries.add(FeelContextEntry(key: keyName, value: val));

        if (!_at(',')) break;
        _advance();
        if (_at('}')) {
          _error('TRAILING_COMMA', 'Expected context entry after ",".');
          break;
        }
      }
    }

    var end = entries.isEmpty ? open.end : entries.last.value.end;
    if (_at('}')) {
      end = _advance().end;
    } else {
      _error('MISSING_CLOSING_BRACE', 'Expected "}" closing context literal.');
    }
    return FeelContextNode(start: open.start, end: end, entries: entries);
  }

  void _validateTemporalLiteral(FeelToken tok) {
    if (tok.text.length < 3 ||
        !tok.text.startsWith('@"') ||
        !tok.text.endsWith('"')) {
      return;
    }
    final inner = tok.text.substring(2, tok.text.length - 1);
    final valid =
        _isoDateRe.hasMatch(inner) ||
        _isoTimeRe.hasMatch(inner) ||
        _isoDateTimeRe.hasMatch(inner) ||
        _isoDurationRe.hasMatch(inner);
    if (!valid) {
      _error(
        'INVALID_TEMPORAL_LITERAL',
        'Invalid ISO-8601 date, time, date-time, or duration literal: "$inner".',
        tok,
      );
    }
  }
}
