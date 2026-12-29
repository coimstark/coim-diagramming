import 'dart:math' as math;

import 'feel_parser.dart';
import 'feel_token.dart';

/// Custom host function invoked from FEEL expressions.
typedef FeelCustomFunction =
    Object? Function(List<Object?> positionalArgs, Map<String, Object?> namedArgs);

/// Immutable FEEL interval range (`[a..b]`, `(a..b)`, `]a..b[`, etc.).
final class FeelRange {
  const FeelRange({
    required this.low,
    required this.high,
    required this.startInclusive,
    required this.endInclusive,
  });

  final Object? low;
  final Object? high;
  final bool startInclusive;
  final bool endInclusive;

  /// Returns `true` when [value] falls inside this range, or `false` if outside
  /// or incomparable.
  bool contains(Object? value) {
    if (value == null || low == null || high == null) return false;
    final cmpLow = FeelEvaluator.compareValues(value, low);
    final cmpHigh = FeelEvaluator.compareValues(value, high);
    if (cmpLow == null || cmpHigh == null) return false;
    final aboveLow = startInclusive ? cmpLow >= 0 : cmpLow > 0;
    final belowHigh = endInclusive ? cmpHigh <= 0 : cmpHigh < 0;
    return aboveLow && belowHigh;
  }

  @override
  String toString() =>
      '${startInclusive ? "[" : "("}$low..$high${endInclusive ? "]" : ")"}';
}

/// First-class FEEL function closure capturing lexical scope bindings.
final class FeelClosure {
  const FeelClosure({
    required this.parameters,
    required this.body,
    required this.capturedContext,
    this.external = false,
  });

  final List<String> parameters;
  final FeelAstNode body;
  final Map<String, Object?> capturedContext;
  final bool external;
}

/// Result returned by [FeelEvaluator].
final class FeelEvalResult {
  const FeelEvalResult({
    required this.value,
    required this.diagnostics,
    this.trace = const <String>[],
  });

  final Object? value;
  final List<FeelDiagnostic> diagnostics;
  final List<String> trace;

  bool get isSuccess =>
      diagnostics.every((d) => d.severity != FeelDiagnosticSeverity.error);
}

/// Pure-Dart DMN FEEL evaluator executing ASTs produced by [FeelParser].
///
/// Supports DMN 3-valued null logic, unary tests, ranges, temporal literals,
/// sequential context bindings, list projection & filtering, `if`/`for`/
/// `some`/`every`, closures, named/positional arguments, custom host functions,
/// and 45+ core DMN FEEL built-in functions.
final class FeelEvaluator {
  const FeelEvaluator._();

  /// Parses and evaluates a FEEL [expression] against [context].
  static FeelEvalResult evaluate(
    String expression, {
    Map<String, Object?> context = const <String, Object?>{},
    Map<String, FeelCustomFunction> customFunctions =
        const <String, FeelCustomFunction>{},
    bool allowLeadingEquals = true,
    bool collectTrace = false,
  }) {
    final parsed = FeelParser.parse(
      expression,
      dialect: FeelDialect.expression,
      allowLeadingEquals: allowLeadingEquals,
    );
    if (!parsed.isValid || parsed.ast == null) {
      return FeelEvalResult(value: null, diagnostics: parsed.diagnostics);
    }
    return evaluateAst(
      parsed.ast!,
      context: context,
      customFunctions: customFunctions,
      initialDiagnostics: parsed.diagnostics,
      collectTrace: collectTrace,
    );
  }

  /// Evaluates a pre-parsed [ast] node against [context].
  static FeelEvalResult evaluateAst(
    FeelAstNode ast, {
    Map<String, Object?> context = const <String, Object?>{},
    Map<String, FeelCustomFunction> customFunctions =
        const <String, FeelCustomFunction>{},
    List<FeelDiagnostic> initialDiagnostics = const <FeelDiagnostic>[],
    bool collectTrace = false,
  }) {
    final runtime = _FeelRuntime(
      customFunctions: customFunctions,
      collectTrace: collectTrace,
    )..diagnostics.addAll(initialDiagnostics);
    final value = runtime.eval(ast, Map<String, Object?>.of(context));
    return FeelEvalResult(
      value: value,
      diagnostics: List<FeelDiagnostic>.unmodifiable(runtime.diagnostics),
      trace: List<String>.unmodifiable(runtime.trace),
    );
  }

  /// Evaluates a DMN decision-table [unaryTests] string against [inputValue].
  ///
  /// Empty strings and `-` match any value (`true`). Supports comma-separated
  /// OR clauses, `not(...)` negation, `< <= > >= = !=`, intervals `[a..b]` /
  /// `(a..b)`, list membership, boolean predicates referencing `?`, and exact
  /// equality.
  static FeelEvalResult evaluateUnaryTests(
    String unaryTests,
    Object? inputValue, {
    Map<String, Object?> context = const <String, Object?>{},
    Map<String, FeelCustomFunction> customFunctions =
        const <String, FeelCustomFunction>{},
    bool allowLeadingEquals = true,
    bool collectTrace = false,
  }) {
    final trimmed = unaryTests.trim();
    if (trimmed.isEmpty || trimmed == '-') {
      return const FeelEvalResult(
        value: true,
        diagnostics: <FeelDiagnostic>[],
      );
    }
    final parsed = FeelParser.parse(
      trimmed,
      dialect: FeelDialect.unaryTests,
      allowLeadingEquals: allowLeadingEquals,
    );
    if (!parsed.isValid || parsed.ast == null) {
      return FeelEvalResult(value: false, diagnostics: parsed.diagnostics);
    }
    final scope = Map<String, Object?>.of(context)..['?'] = inputValue;
    final runtime = _FeelRuntime(
      customFunctions: customFunctions,
      collectTrace: collectTrace,
    )..diagnostics.addAll(parsed.diagnostics);
    final root = parsed.ast!;
    final result = root is FeelUnaryTestsNode
        ? runtime.evalUnaryTests(root, inputValue, scope)
        : runtime.evalSingleUnaryTest(root, inputValue, scope);
    return FeelEvalResult(
      value: result,
      diagnostics: List<FeelDiagnostic>.unmodifiable(runtime.diagnostics),
      trace: List<String>.unmodifiable(runtime.trace),
    );
  }

  /// Compares two FEEL values (`num`, `String`, `DateTime`, `Duration`).
  /// Returns `null` when incomparable.
  static int? compareValues(Object? left, Object? right) {
    if (left is num && right is num) {
      if (left.isNaN || right.isNaN) return null;
      return left.compareTo(right);
    }
    if (left is String && right is String) return left.compareTo(right);
    if (left is DateTime && right is DateTime) return left.compareTo(right);
    if (left is Duration && right is Duration) return left.compareTo(right);
    if (left is bool && right is bool) {
      return left == right ? 0 : (left ? 1 : -1);
    }
    return null;
  }

  /// Deep FEEL equality check.
  static bool valuesEqual(Object? left, Object? right) {
    if (identical(left, right)) return true;
    if (left == null || right == null) return left == null && right == null;
    if (left is num && right is num) {
      if (left.isNaN || right.isNaN) return false;
      return left == right;
    }
    if (left is List && right is List) {
      if (left.length != right.length) return false;
      for (var i = 0; i < left.length; i++) {
        if (!valuesEqual(left[i], right[i])) return false;
      }
      return true;
    }
    if (left is Map && right is Map) {
      if (left.length != right.length) return false;
      for (final entry in left.entries) {
        if (!right.containsKey(entry.key)) return false;
        if (!valuesEqual(entry.value, right[entry.key])) return false;
      }
      return true;
    }
    if (left is FeelRange && right is FeelRange) {
      return left.startInclusive == right.startInclusive &&
          left.endInclusive == right.endInclusive &&
          valuesEqual(left.low, right.low) &&
          valuesEqual(left.high, right.high);
    }
    return left == right;
  }
}

final class _FeelRuntime {
  _FeelRuntime({
    required this.customFunctions,
    required this.collectTrace,
  });

  final Map<String, FeelCustomFunction> customFunctions;
  final bool collectTrace;
  final List<FeelDiagnostic> diagnostics = <FeelDiagnostic>[];
  final List<String> trace = <String>[];

  int _depth = 0;
  static const int _maxDepth = 128;

  void _diag(String code, String message, FeelAstNode node) {
    diagnostics.add(
      FeelDiagnostic(
        severity: FeelDiagnosticSeverity.error,
        code: code,
        message: message,
        start: node.start,
        end: node.end,
        line: 1,
        column: node.start + 1,
      ),
    );
  }

  void _log(String msg) {
    if (collectTrace) trace.add(msg);
  }

  bool evalUnaryTests(
    FeelUnaryTestsNode node,
    Object? inputValue,
    Map<String, Object?> scope,
  ) {
    if (node.tests.isEmpty) return true;
    var matched = false;
    for (final test in node.tests) {
      if (evalSingleUnaryTest(test, inputValue, scope)) {
        matched = true;
        break;
      }
    }
    return node.negated ? !matched : matched;
  }

  bool evalSingleUnaryTest(
    FeelAstNode node,
    Object? inputValue,
    Map<String, Object?> scope,
  ) {
    if (node is FeelLiteralNode &&
        node.kind == FeelTokenKind.operator &&
        node.raw == '-') {
      return true;
    }
    if (node is FeelUnaryNode &&
        const <String>{'<', '<=', '>', '>=', '=', '!='}.contains(node.operator)) {
      final rhs = eval(node.operand, scope);
      return _compareOp(node.operator, inputValue, rhs) == true;
    }
    if (node is FeelRangeNode) {
      final range = eval(node, scope);
      return range is FeelRange && range.contains(inputValue);
    }
    if (_referencesQuestionMark(node)) {
      final v = eval(node, scope);
      return v == true;
    }
    final candidate = eval(node, scope);
    if (candidate is FeelRange) {
      return candidate.contains(inputValue);
    }
    if (candidate is bool &&
        inputValue is! bool &&
        node is! FeelLiteralNode) {
      return candidate;
    }
    if (candidate is List) {
      return candidate.any((item) {
        if (item is FeelRange) return item.contains(inputValue);
        return FeelEvaluator.valuesEqual(item, inputValue);
      });
    }
    return FeelEvaluator.valuesEqual(inputValue, candidate);
  }

  bool _referencesQuestionMark(FeelAstNode node) {
    return switch (node) {
      FeelIdentifierNode() => node.name == '?',
      FeelUnaryNode() => _referencesQuestionMark(node.operand),
      FeelBinaryNode() =>
        _referencesQuestionMark(node.left) ||
            _referencesQuestionMark(node.right),
      FeelBetweenNode() =>
        _referencesQuestionMark(node.target) ||
            _referencesQuestionMark(node.low) ||
            _referencesQuestionMark(node.high),
      FeelIfNode() =>
        _referencesQuestionMark(node.condition) ||
            _referencesQuestionMark(node.thenBranch) ||
            _referencesQuestionMark(node.elseBranch),
      FeelCallNode() =>
        _referencesQuestionMark(node.callee) ||
            node.arguments.any((a) => _referencesQuestionMark(a.value)),
      FeelPathNode() => _referencesQuestionMark(node.target),
      FeelFilterNode() =>
        _referencesQuestionMark(node.target) ||
            _referencesQuestionMark(node.filter),
      FeelListNode() => node.items.any(_referencesQuestionMark),
      FeelContextNode() =>
        node.entries.any((e) => _referencesQuestionMark(e.value)),
      FeelRangeNode() =>
        _referencesQuestionMark(node.low) || _referencesQuestionMark(node.high),
      _ => false,
    };
  }

  Object? eval(FeelAstNode node, Map<String, Object?> scope) {
    if (++_depth > _maxDepth) {
      _depth--;
      _diag('STACK_OVERFLOW', 'Maximum FEEL evaluation depth exceeded.', node);
      return null;
    }
    try {
      return switch (node) {
        FeelLiteralNode() => _evalLiteral(node),
        FeelIdentifierNode() => _evalIdentifier(node, scope),
        FeelUnaryNode() => _evalUnary(node, scope),
        FeelBinaryNode() => _evalBinary(node, scope),
        FeelBetweenNode() => _evalBetween(node, scope),
        FeelIfNode() => _evalIf(node, scope),
        FeelForNode() => _evalFor(node, scope),
        FeelQuantifiedNode() => _evalQuantified(node, scope),
        FeelFunctionDefNode() => FeelClosure(
          parameters: node.parameters,
          body: node.body,
          capturedContext: Map<String, Object?>.of(scope),
          external: node.external,
        ),
        FeelCallNode() => _evalCall(node, scope),
        FeelPathNode() => _evalPath(node, scope),
        FeelFilterNode() => _evalFilter(node, scope),
        FeelListNode() => node.items.map((it) => eval(it, scope)).toList(),
        FeelContextNode() => _evalContext(node, scope),
        FeelRangeNode() => FeelRange(
          low: eval(node.low, scope),
          high: eval(node.high, scope),
          startInclusive: node.startInclusive,
          endInclusive: node.endInclusive,
        ),
        FeelUnaryTestsNode() => evalUnaryTests(node, scope['?'], scope),
        FeelErrorNode() => null,
      };
    } finally {
      _depth--;
    }
  }

  Object? _evalLiteral(FeelLiteralNode node) {
    switch (node.kind) {
      case FeelTokenKind.numberLiteral:
        final raw = node.raw;
        final parsedInt = int.tryParse(raw);
        if (parsedInt != null) return parsedInt;
        return double.tryParse(raw);
      case FeelTokenKind.booleanLiteral:
        return node.raw == 'true';
      case FeelTokenKind.nullLiteral:
        return null;
      case FeelTokenKind.stringLiteral:
        return _unescapeString(node.raw);
      case FeelTokenKind.temporalLiteral:
        final inner = _stripTemporalWrapper(node.raw);
        return _parseTemporal(inner);
      case FeelTokenKind.operator:
        return node.raw == '-' ? true : null;
      default:
        return node.raw;
    }
  }

  String _unescapeString(String raw) {
    if (raw.length >= 2 && raw.startsWith('"') && raw.endsWith('"')) {
      final inner = raw.substring(1, raw.length - 1);
      final sb = StringBuffer();
      for (var i = 0; i < inner.length; i++) {
        final ch = inner[i];
        if (ch == r'\' && i + 1 < inner.length) {
          final next = inner[++i];
          switch (next) {
            case 'n':
              sb.write('\n');
            case 'r':
              sb.write('\r');
            case 't':
              sb.write('\t');
            case '"':
              sb.write('"');
            case r'\':
              sb.write(r'\');
            default:
              sb.write(next);
          }
        } else {
          sb.write(ch);
        }
      }
      return sb.toString();
    }
    return raw;
  }

  String _stripTemporalWrapper(String raw) {
    if (raw.startsWith('@"') && raw.endsWith('"') && raw.length >= 3) {
      return raw.substring(2, raw.length - 1);
    }
    return raw;
  }

  Object? _parseTemporal(String value) {
    final dur = _parseIsoDuration(value);
    if (dur != null) return dur;
    final dateOnly = RegExp(r'^(-?\d{4,})-(\d{2})-(\d{2})$').firstMatch(value);
    if (dateOnly != null) {
      return DateTime.utc(
        int.parse(dateOnly.group(1)!),
        int.parse(dateOnly.group(2)!),
        int.parse(dateOnly.group(3)!),
      );
    }
    final dt = DateTime.tryParse(value);
    if (dt != null) return dt.isUtc ? dt : DateTime.utc(dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second, dt.millisecond, dt.microsecond);
    // Time-only literal (HH:MM:SS) anchored on epoch date for ordering.
    final timeMatch = RegExp(
      r'^(\d{2}):(\d{2}):(\d{2})(?:\.(\d+))?(Z|[+-]\d{2}:\d{2})?$',
    ).firstMatch(value);
    if (timeMatch != null) {
      final hh = int.parse(timeMatch.group(1)!);
      final mm = int.parse(timeMatch.group(2)!);
      final ss = int.parse(timeMatch.group(3)!);
      final fracStr = timeMatch.group(4);
      final ms = fracStr != null
          ? int.parse(fracStr.padRight(3, '0').substring(0, 3))
          : 0;
      return DateTime.utc(1970, 1, 1, hh, mm, ss, ms);
    }
    return value;
  }

  Duration? _parseIsoDuration(String value) {
    final m = RegExp(
      r'^(-)?P(?:(\d+)Y)?(?:(\d+)M)?(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+(?:\.\d+)?)S)?)?$',
    ).firstMatch(value);
    if (m == null) return null;
    final sign = m.group(1) == '-' ? -1 : 1;
    final years = int.tryParse(m.group(2) ?? '') ?? 0;
    final months = int.tryParse(m.group(3) ?? '') ?? 0;
    final weeks = int.tryParse(m.group(4) ?? '') ?? 0;
    final days = int.tryParse(m.group(5) ?? '') ?? 0;
    final hours = int.tryParse(m.group(6) ?? '') ?? 0;
    final minutes = int.tryParse(m.group(7) ?? '') ?? 0;
    final seconds = double.tryParse(m.group(8) ?? '') ?? 0.0;
    final totalDays = years * 365 + months * 30 + weeks * 7 + days;
    final micros = (seconds * 1000000).round();
    return Duration(
      days: sign * totalDays,
      hours: sign * hours,
      minutes: sign * minutes,
      microseconds: sign * micros,
    );
  }

  Object? _evalIdentifier(FeelIdentifierNode node, Map<String, Object?> scope) {
    final clean = _stripBackticks(node.name);
    if (scope.containsKey(clean)) return scope[clean];
    if (scope.containsKey(node.name)) return scope[node.name];
    return null;
  }

  String _stripBackticks(String name) =>
      name.length >= 2 && name.startsWith('`') && name.endsWith('`')
      ? name.substring(1, name.length - 1)
      : name;

  Object? _evalUnary(FeelUnaryNode node, Map<String, Object?> scope) {
    final val = eval(node.operand, scope);
    switch (node.operator) {
      case '-':
        if (val is num) return -val;
        if (val is Duration) return -val;
        return null;
      case '+':
        return val is num ? val : null;
      case 'not':
        if (val is bool) return !val;
        return null;
      default:
        return null;
    }
  }

  Object? _evalBinary(FeelBinaryNode node, Map<String, Object?> scope) {
    final op = node.operator;
    if (op == 'and') {
      final l = eval(node.left, scope);
      final r = eval(node.right, scope);
      if (l == false || r == false) return false;
      if (l == true && r == true) return true;
      return null;
    }
    if (op == 'or') {
      final l = eval(node.left, scope);
      final r = eval(node.right, scope);
      if (l == true || r == true) return true;
      if (l == false && r == false) return false;
      return null;
    }
    if (op == 'instance of') {
      final l = eval(node.left, scope);
      final typeName = node.right is FeelIdentifierNode
          ? (node.right as FeelIdentifierNode).name.toLowerCase()
          : (eval(node.right, scope)?.toString().toLowerCase() ?? '');
      return _checkInstanceOf(l, typeName);
    }

    final l = eval(node.left, scope);
    final r = eval(node.right, scope);

    switch (op) {
      case '+':
        if (l is num && r is num) return l + r;
        if (l is String && r is String) return '$l$r';
        if (l is DateTime && r is Duration) return l.add(r);
        if (l is Duration && r is DateTime) return r.add(l);
        if (l is Duration && r is Duration) return l + r;
        return null;
      case '-':
        if (l is num && r is num) return l - r;
        if (l is DateTime && r is Duration) return l.subtract(r);
        if (l is DateTime && r is DateTime) return l.difference(r);
        if (l is Duration && r is Duration) return l - r;
        return null;
      case '*':
        if (l is num && r is num) return l * r;
        return null;
      case '/':
        if (l is num && r is num) {
          if (r == 0) {
            _diag('DIVISION_BY_ZERO', 'Division by zero.', node);
            return null;
          }
          return l / r;
        }
        return null;
      case '**':
        if (l is num && r is num) return math.pow(l, r);
        return null;
      case '=':
      case '!=':
      case '<':
      case '<=':
      case '>':
      case '>=':
        return _compareOp(op, l, r);
      case 'in':
        if (r is FeelRange) return r.contains(l);
        if (r is List) {
          return r.any((item) {
            if (item is FeelRange) return item.contains(l);
            return FeelEvaluator.valuesEqual(l, item);
          });
        }
        return FeelEvaluator.valuesEqual(l, r);
      case '..':
        return FeelRange(
          low: l,
          high: r,
          startInclusive: true,
          endInclusive: true,
        );
      default:
        _diag('UNSUPPORTED_OPERATOR', 'Unsupported operator "$op".', node);
        return null;
    }
  }

  Object? _compareOp(String op, Object? l, Object? r) {
    if (op == '=') return FeelEvaluator.valuesEqual(l, r);
    if (op == '!=') return !FeelEvaluator.valuesEqual(l, r);
    if (l == null || r == null) return null;
    final cmp = FeelEvaluator.compareValues(l, r);
    if (cmp == null) return null;
    return switch (op) {
      '<' => cmp < 0,
      '<=' => cmp <= 0,
      '>' => cmp > 0,
      '>=' => cmp >= 0,
      _ => null,
    };
  }

  bool _checkInstanceOf(Object? value, String typeName) {
    if (value == null) return typeName == 'null' || typeName == 'any';
    return switch (typeName) {
      'any' => true,
      'number' || 'integer' || 'double' || 'long' => value is num,
      'string' => value is String,
      'boolean' => value is bool,
      'list' => value is List,
      'context' => value is Map,
      'range' => value is FeelRange,
      'function' => value is FeelClosure,
      'date' || 'time' || 'date and time' => value is DateTime,
      'days and time duration' ||
      'years and months duration' ||
      'duration' => value is Duration,
      _ => false,
    };
  }

  Object? _evalBetween(FeelBetweenNode node, Map<String, Object?> scope) {
    final target = eval(node.target, scope);
    final low = eval(node.low, scope);
    final high = eval(node.high, scope);
    if (target == null || low == null || high == null) return null;
    final c1 = FeelEvaluator.compareValues(target, low);
    final c2 = FeelEvaluator.compareValues(target, high);
    if (c1 == null || c2 == null) return null;
    return c1 >= 0 && c2 <= 0;
  }

  Object? _evalIf(FeelIfNode node, Map<String, Object?> scope) {
    final cond = eval(node.condition, scope);
    if (cond == true) return eval(node.thenBranch, scope);
    return eval(node.elseBranch, scope);
  }

  Object? _evalFor(FeelForNode node, Map<String, Object?> scope) {
    final results = <Object?>[];
    void loop(int idx, Map<String, Object?> cur) {
      if (idx == node.bindings.length) {
        results.add(eval(node.body, cur));
        return;
      }
      final binding = node.bindings[idx];
      final domain = eval(binding.domain, cur);
      if (domain is! List) return;
      for (final item in domain) {
        final next = Map<String, Object?>.of(cur)
          ..[binding.variable] = item
          ..['partial'] = List<Object?>.unmodifiable(results);
        loop(idx + 1, next);
      }
    }

    loop(0, scope);
    return results;
  }

  Object? _evalQuantified(
    FeelQuantifiedNode node,
    Map<String, Object?> scope,
  ) {
    final isEvery = node.quantifier == 'every';
    bool check(int idx, Map<String, Object?> cur) {
      if (idx == node.bindings.length) {
        return eval(node.satisfies, cur) == true;
      }
      final binding = node.bindings[idx];
      final domain = eval(binding.domain, cur);
      if (domain is! List) return isEvery;
      for (final item in domain) {
        final next = Map<String, Object?>.of(cur)..[binding.variable] = item;
        final res = check(idx + 1, next);
        if (isEvery && !res) return false;
        if (!isEvery && res) return true;
      }
      return isEvery;
    }

    return check(0, scope);
  }

  Object? _evalPath(FeelPathNode node, Map<String, Object?> scope) {
    final target = eval(node.target, scope);
    final key = _stripBackticks(node.property);
    if (target is Map) {
      return target[key];
    }
    if (target is List) {
      return target
          .map((item) => item is Map ? item[key] : null)
          .toList(growable: false);
    }
    return null;
  }

  Object? _evalFilter(FeelFilterNode node, Map<String, Object?> scope) {
    final target = eval(node.target, scope);
    if (target == null) return null;
    final list = target is List ? target : <Object?>[target];

    // Check if filter expression evaluates to a 1-based integer index first.
    if (node.filter is FeelLiteralNode &&
            (node.filter as FeelLiteralNode).kind ==
                FeelTokenKind.numberLiteral ||
        node.filter is FeelUnaryNode &&
            (node.filter as FeelUnaryNode).operator == '-' &&
            (node.filter as FeelUnaryNode).operand is FeelLiteralNode) {
      final idxVal = eval(node.filter, scope);
      if (idxVal is int) {
        final pos = idxVal > 0 ? idxVal - 1 : list.length + idxVal;
        if (pos < 0 || pos >= list.length) return null;
        return list[pos];
      }
    }

    final filtered = <Object?>[];
    for (final item in list) {
      final itemScope = Map<String, Object?>.of(scope)..['item'] = item;
      if (item is Map) {
        for (final entry in item.entries) {
          itemScope[entry.key.toString()] = entry.value;
        }
      }
      if (eval(node.filter, itemScope) == true) {
        filtered.add(item);
      }
    }
    return filtered;
  }

  Object? _evalContext(FeelContextNode node, Map<String, Object?> scope) {
    final out = <String, Object?>{};
    final inner = Map<String, Object?>.of(scope);
    for (final entry in node.entries) {
      final key = _stripBackticks(entry.key);
      final value = eval(entry.value, inner);
      out[key] = value;
      inner[key] = value;
    }
    return out;
  }

  Object? _evalCall(FeelCallNode node, Map<String, Object?> scope) {
    final positional = <Object?>[];
    final named = <String, Object?>{};
    for (final arg in node.arguments) {
      final val = eval(arg.value, scope);
      if (arg.name != null) {
        named[_stripBackticks(arg.name!)] = val;
      } else {
        positional.add(val);
      }
    }

    final calleeName = _extractCalleeName(node.callee);
    if (calleeName != null) {
      final normalized = _normalizeFnName(calleeName);
      // 1. Lexical closure or host-injected function in context
      final bound = scope[calleeName] ?? scope[normalized];
      if (bound is FeelClosure) {
        return invokeClosure(bound, positional, named);
      }
      if (bound is FeelCustomFunction) {
        return bound(positional, named);
      }
      if (customFunctions.containsKey(calleeName)) {
        return customFunctions[calleeName]!(positional, named);
      }
      if (customFunctions.containsKey(normalized)) {
        return customFunctions[normalized]!(positional, named);
      }
      // 2. Built-in DMN FEEL function
      final builtinRes = _callBuiltin(normalized, positional, named, node);
      if (builtinRes != _unknownBuiltin) {
        _log('$normalized($positional${named.isEmpty ? "" : ", $named"}) = $builtinRes');
        return builtinRes;
      }
    }

    final evaluatedCallee = eval(node.callee, scope);
    if (evaluatedCallee is FeelClosure) {
      return invokeClosure(evaluatedCallee, positional, named);
    }
    if (evaluatedCallee is FeelCustomFunction) {
      return evaluatedCallee(positional, named);
    }
    _diag(
      'UNKNOWN_FUNCTION',
      'Unknown FEEL function "${calleeName ?? node.callee}".',
      node,
    );
    return null;
  }

  String? _extractCalleeName(FeelAstNode node) {
    if (node is FeelIdentifierNode) return _stripBackticks(node.name);
    if (node is FeelPathNode) {
      final prefix = _extractCalleeName(node.target);
      return prefix == null ? null : '$prefix.${_stripBackticks(node.property)}';
    }
    return null;
  }

  String _normalizeFnName(String name) =>
      name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  Object? invokeClosure(
    FeelClosure closure,
    List<Object?> positional,
    Map<String, Object?> named,
  ) {
    final callScope = Map<String, Object?>.of(closure.capturedContext);
    for (var i = 0; i < closure.parameters.length; i++) {
      final param = closure.parameters[i];
      if (named.containsKey(param)) {
        callScope[param] = named[param];
      } else if (i < positional.length) {
        callScope[param] = positional[i];
      } else {
        callScope[param] = null;
      }
    }
    return eval(closure.body, callScope);
  }

  static const Object _unknownBuiltin = Object();

  List<Object?> _asListArgs(List<Object?> args) {
    if (args.length == 1 && args.first is List) {
      return args.first! as List<Object?>;
    }
    return args;
  }

  List<num> _nums(List<Object?> items) => items.whereType<num>().toList();

  Object? _callBuiltin(
    String name,
    List<Object?> pos,
    Map<String, Object?> named,
    FeelAstNode node,
  ) {
    Object? arg(int i, [String? key]) {
      if (key != null && named.containsKey(key)) return named[key];
      return i < pos.length ? pos[i] : null;
    }

    switch (name) {
      // Numeric functions
      case 'abs':
        final n = arg(0, 'n');
        return n is num ? n.abs() : null;
      case 'floor':
        final n = arg(0, 'n');
        return n is num ? n.floor() : null;
      case 'ceiling':
        final n = arg(0, 'n');
        return n is num ? n.ceil() : null;
      case 'round':
      case 'round half up':
        final n = arg(0, 'n');
        final scale = (arg(1, 'scale') as num?)?.toInt() ?? 0;
        if (n is! num) return null;
        final factor = math.pow(10, scale);
        return (n * factor).round() / factor;
      case 'round up':
        final n = arg(0, 'n');
        final scale = (arg(1, 'scale') as num?)?.toInt() ?? 0;
        if (n is! num) return null;
        final factor = math.pow(10, scale);
        return (n >= 0 ? (n * factor).ceil() : (n * factor).floor()) / factor;
      case 'round down':
        final n = arg(0, 'n');
        final scale = (arg(1, 'scale') as num?)?.toInt() ?? 0;
        if (n is! num) return null;
        final factor = math.pow(10, scale);
        return (n * factor).truncate() / factor;
      case 'decimal':
        final n = arg(0, 'n');
        final scale = (arg(1, 'scale') as num?)?.toInt() ?? 0;
        if (n is! num) return null;
        return double.parse(n.toStringAsFixed(scale));
      case 'modulo':
        final dividend = arg(0, 'dividend');
        final divisor = arg(1, 'divisor');
        if (dividend is num && divisor is num && divisor != 0) {
          return dividend - divisor * (dividend / divisor).floor();
        }
        return null;
      case 'sqrt':
        final n = arg(0, 'number');
        return n is num && n >= 0 ? math.sqrt(n) : null;
      case 'exp':
        final n = arg(0, 'number');
        return n is num ? math.exp(n) : null;
      case 'log':
        final n = arg(0, 'number');
        return n is num && n > 0 ? math.log(n) : null;
      case 'odd':
        final n = arg(0, 'number');
        return n is num ? n.toInt().isOdd : null;
      case 'even':
        final n = arg(0, 'number');
        return n is num ? n.toInt().isEven : null;

      // List & aggregation functions
      case 'min':
        final list = _asListArgs(pos.isNotEmpty ? pos : [arg(0, 'list')]);
        if (list.isEmpty) return null;
        var best = list.first;
        for (final item in list.skip(1)) {
          final cmp = FeelEvaluator.compareValues(item, best);
          if (cmp != null && cmp < 0) best = item;
        }
        return best;
      case 'max':
        final list = _asListArgs(pos.isNotEmpty ? pos : [arg(0, 'list')]);
        if (list.isEmpty) return null;
        var best = list.first;
        for (final item in list.skip(1)) {
          final cmp = FeelEvaluator.compareValues(item, best);
          if (cmp != null && cmp > 0) best = item;
        }
        return best;
      case 'sum':
        final nums = _nums(_asListArgs(pos.isNotEmpty ? pos : [arg(0, 'list')]));
        if (nums.isEmpty) return 0;
        return nums.reduce((a, b) => a + b);
      case 'mean':
        final nums = _nums(_asListArgs(pos.isNotEmpty ? pos : [arg(0, 'list')]));
        if (nums.isEmpty) return null;
        return nums.reduce((a, b) => a + b) / nums.length;
      case 'median':
        final nums = _nums(_asListArgs(pos.isNotEmpty ? pos : [arg(0, 'list')]))
          ..sort();
        if (nums.isEmpty) return null;
        final mid = nums.length ~/ 2;
        return nums.length.isOdd
            ? nums[mid]
            : (nums[mid - 1] + nums[mid]) / 2;
      case 'product':
        final nums = _nums(_asListArgs(pos.isNotEmpty ? pos : [arg(0, 'list')]));
        if (nums.isEmpty) return null;
        return nums.reduce((a, b) => a * b);
      case 'count':
        final list = arg(0, 'list');
        return list is List ? list.length : (list == null ? 0 : 1);
      case 'all':
        final list = _asListArgs(pos.isNotEmpty ? pos : [arg(0, 'list')]);
        if (list.any((e) => e == false)) return false;
        if (list.every((e) => e == true)) return true;
        return null;
      case 'any':
        final list = _asListArgs(pos.isNotEmpty ? pos : [arg(0, 'list')]);
        if (list.any((e) => e == true)) return true;
        if (list.every((e) => e == false)) return false;
        return null;
      case 'list contains':
        final list = arg(0, 'list');
        final elem = arg(1, 'element');
        return list is List &&
            list.any((e) => FeelEvaluator.valuesEqual(e, elem));
      case 'append':
        final list = arg(0, 'list');
        if (list is! List) return null;
        return <Object?>[...list, ...pos.skip(1)];
      case 'concatenate':
        final out = <Object?>[];
        for (final p in pos) {
          if (p is List) {
            out.addAll(p);
          } else if (p != null) {
            out.add(p);
          }
        }
        return out;
      case 'distinct values':
        final list = arg(0, 'list');
        if (list is! List) return null;
        final out = <Object?>[];
        for (final item in list) {
          if (!out.any((e) => FeelEvaluator.valuesEqual(e, item))) {
            out.add(item);
          }
        }
        return out;
      case 'flatten':
        final list = arg(0, 'list');
        if (list is! List) return null;
        final out = <Object?>[];
        void walk(List<Object?> l) {
          for (final item in l) {
            if (item is List) {
              walk(item);
            } else {
              out.add(item);
            }
          }
        }
        walk(list);
        return out;
      case 'reverse':
        final list = arg(0, 'list');
        return list is List ? list.reversed.toList() : null;
      case 'sort':
        final list = arg(0, 'list');
        final precedes = arg(1, 'precedes');
        if (list is! List) return null;
        final copy = List<Object?>.of(list);
        copy.sort((a, b) {
          if (precedes is FeelClosure) {
            final r = invokeClosure(precedes, [a, b], const {});
            if (r == true) return -1;
            final r2 = invokeClosure(precedes, [b, a], const {});
            return r2 == true ? 1 : 0;
          }
          return FeelEvaluator.compareValues(a, b) ?? 0;
        });
        return copy;
      case 'index of':
        final list = arg(0, 'list');
        final match = arg(1, 'match');
        if (list is! List) return null;
        final indices = <int>[];
        for (var i = 0; i < list.length; i++) {
          if (FeelEvaluator.valuesEqual(list[i], match)) indices.add(i + 1);
        }
        return indices;
      case 'union':
        final out = <Object?>[];
        for (final p in pos) {
          final items = p is List ? p : [p];
          for (final item in items) {
            if (!out.any((e) => FeelEvaluator.valuesEqual(e, item))) {
              out.add(item);
            }
          }
        }
        return out;

      // String functions
      case 'string':
        final v = arg(0, 'from');
        return v?.toString();
      case 'number':
        final v = arg(0, 'from');
        if (v is num) return v;
        if (v is String) return num.tryParse(v.trim());
        return null;
      case 'contains':
        final s = arg(0, 'string');
        final sub = arg(1, 'match');
        return s is String && sub is String ? s.contains(sub) : null;
      case 'starts with':
        final s = arg(0, 'string');
        final sub = arg(1, 'match');
        return s is String && sub is String ? s.startsWith(sub) : null;
      case 'ends with':
        final s = arg(0, 'string');
        final sub = arg(1, 'match');
        return s is String && sub is String ? s.endsWith(sub) : null;
      case 'upper case':
        final s = arg(0, 'string');
        return s is String ? s.toUpperCase() : null;
      case 'lower case':
        final s = arg(0, 'string');
        return s is String ? s.toLowerCase() : null;
      case 'string length':
        final s = arg(0, 'string');
        return s is String ? s.length : null;
      case 'trim':
        final s = arg(0, 'string');
        return s is String ? s.trim() : null;
      case 'substring':
        final s = arg(0, 'string');
        final startPos = (arg(1, 'start position') as num?)?.toInt();
        final length = (arg(2, 'length') as num?)?.toInt();
        if (s is! String || startPos == null) return null;
        final idx = startPos > 0 ? startPos - 1 : s.length + startPos;
        if (idx < 0 || idx >= s.length) return '';
        final end = length == null
            ? s.length
            : (idx + length).clamp(idx, s.length);
        return s.substring(idx, end);
      case 'substring before':
        final s = arg(0, 'string');
        final match = arg(1, 'match');
        if (s is! String || match is! String) return null;
        final idx = s.indexOf(match);
        return idx < 0 ? '' : s.substring(0, idx);
      case 'substring after':
        final s = arg(0, 'string');
        final match = arg(1, 'match');
        if (s is! String || match is! String) return null;
        final idx = s.indexOf(match);
        return idx < 0 ? '' : s.substring(idx + match.length);
      case 'split':
        final s = arg(0, 'string');
        final delimiter = arg(1, 'delimiter');
        if (s is! String || delimiter is! String) return null;
        return s.split(RegExp(delimiter));
      case 'replace':
        final s = arg(0, 'input');
        final pattern = arg(1, 'pattern');
        final replacement = arg(2, 'replacement');
        if (s is! String || pattern is! String || replacement is! String) {
          return null;
        }
        return s.replaceAll(RegExp(pattern), replacement);
      case 'matches':
        final s = arg(0, 'input');
        final pattern = arg(1, 'pattern');
        if (s is! String || pattern is! String) return null;
        return RegExp(pattern).hasMatch(s);

      // Boolean & context helpers
      case 'not':
        final b = arg(0, 'negand');
        return b is bool ? !b : null;
      case 'is defined':
        return arg(0, 'value') != null;
      case 'get value':
        final m = arg(0, 'm');
        final key = arg(1, 'key');
        return m is Map && key != null ? m[key] : null;
      case 'get entries':
        final m = arg(0, 'm');
        if (m is! Map) return null;
        return m.entries
            .map((e) => <String, Object?>{'key': e.key, 'value': e.value})
            .toList();

      // Temporal constructors
      case 'date':
        if (pos.length == 3 && pos.every((e) => e is num)) {
          return DateTime.utc(
            (pos[0]! as num).toInt(),
            (pos[1]! as num).toInt(),
            (pos[2]! as num).toInt(),
          );
        }
        final from = arg(0, 'from');
        return from is String
            ? _parseTemporal(from)
            : (from is DateTime ? from : null);
      case 'time':
      case 'date and time':
        final from = arg(0, 'from');
        return from is String ? _parseTemporal(from) : from;
      case 'duration':
        final from = arg(0, 'from');
        return from is String ? _parseIsoDuration(from) : (from is Duration ? from : null);

      default:
        return _unknownBuiltin;
    }
  }
}
