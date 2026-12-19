import 'package:coim_dmn_core/coim_dmn_core.dart';
import 'package:coim_feel/coim_feel.dart';

/// Per-decision evaluation trace including matched rules and explanation.
final class DmnDecisionTrace {
  const DmnDecisionTrace({
    required this.decisionId,
    required this.decisionName,
    required this.inputs,
    required this.output,
    required this.matchedRuleIndices,
    required this.ruleCellMatches,
    required this.explanation,
    this.diagnostics = const <String>[],
  });

  final String decisionId;
  final String decisionName;
  final Map<String, Object?> inputs;
  final Object? output;
  final List<int> matchedRuleIndices;
  final List<List<bool>> ruleCellMatches;
  final String explanation;
  final List<String> diagnostics;
}

/// Complete DRD evaluation result returned by [DmnEvaluator].
final class DmnEvaluationResult {
  const DmnEvaluationResult({
    required this.outputs,
    required this.traces,
    required this.diagnostics,
  });

  final Map<String, Object?> outputs;
  final Map<String, DmnDecisionTrace> traces;
  final List<String> diagnostics;

  bool get hasErrors => diagnostics.isNotEmpty;
}

/// Pure-Dart DMN 1.3 evaluator powered by [FeelEvaluator].
///
/// Supports topological DRD evaluation, BKMs (`FunctionDefinition`),
/// DecisionServices, `LiteralExpression`, `Context`, `Invocation`, `List`,
/// `Relation`, and `DecisionTable` across all 7 DMN hit policies (`UNIQUE`,
/// `FIRST`, `PRIORITY`, `ANY`, `COLLECT` with `+`/`<`/`>`/`#`, `RULE ORDER`,
/// and `OUTPUT ORDER`).
final class DmnEvaluator {
  const DmnEvaluator();

  DmnEvaluationResult evaluate(
    DmnDefinitions defs,
    Map<String, Object?> inputs, {
    String? targetDecisionId,
    String? decisionServiceId,
  }) {
    final scope = Map<String, Object?>.of(inputs);
    final outputs = <String, Object?>{};
    final traces = <String, DmnDecisionTrace>{};
    final diagnostics = <String>[];

    // Expose all BKMs as callable FEEL custom functions.
    final customFns = <String, FeelCustomFunction>{};
    for (final bkm in defs.businessKnowledgeModels) {
      final fnDef = bkm.encapsulatedLogic;
      if (fnDef == null) continue;
      customFns[bkm.variableName] = (pos, named) =>
          _evalFunction(fnDef, pos, named, scope, customFns);
      customFns[bkm.name] = customFns[bkm.variableName]!;
    }

    final visited = <String>{};
    final visiting = <String>{};

    Object? evalDecision(String id) {
      if (visited.contains(id)) return traces[id]?.output;
      if (!visiting.add(id)) {
        diagnostics.add('Circular dependency detected at decision "$id".');
        return null;
      }
      final dec = defs.decisionById(id);
      if (dec == null) return null;

      // Evaluate required decisions first.
      for (final req in defs.requirements) {
        if (req.targetId == id &&
            req.kind == DmnRequirementKind.information &&
            defs.decisionById(req.sourceId) != null) {
          evalDecision(req.sourceId);
        }
      }

      final decDiags = <String>[];
      final localInputs = Map<String, Object?>.of(scope);
      final logic = dec.decisionLogic;
      Object? result;
      var matchedRules = const <int>[];
      var cellMatches = const <List<bool>>[];
      String explanation;

      if (logic is DmnDecisionTable) {
        final tableRes = _evalDecisionTable(logic, scope, customFns, decDiags);
        result = tableRes.value;
        matchedRules = tableRes.matchedIndices;
        cellMatches = tableRes.cellMatches;
        explanation = matchedRules.isEmpty
            ? 'No rules matched (${logic.hitPolicy.xmlValue}).'
            : 'Matched rule(s) ${matchedRules.map((i) => i + 1).join(", ")} under ${logic.hitPolicy.xmlValue}${logic.aggregation != DmnBuiltinAggregator.none ? " (${logic.aggregation.symbol})" : ""}.';
      } else if (logic != null) {
        result = _evalLogic(logic, scope, customFns, decDiags);
        explanation = 'Evaluated ${logic.runtimeType} expression.';
      } else {
        explanation = 'Decision has no logic attached.';
      }

      scope[dec.variableName] = result;
      scope[dec.id] = result;
      outputs[dec.variableName] = result;
      diagnostics.addAll(decDiags);

      traces[dec.id] = DmnDecisionTrace(
        decisionId: dec.id,
        decisionName: dec.name.isEmpty ? dec.id : dec.name,
        inputs: localInputs,
        output: result,
        matchedRuleIndices: matchedRules,
        ruleCellMatches: cellMatches,
        explanation: explanation,
        diagnostics: decDiags,
      );

      visiting.remove(id);
      visited.add(id);
      return result;
    }

    if (targetDecisionId != null) {
      evalDecision(targetDecisionId);
    } else if (decisionServiceId != null) {
      final ds = defs.decisionServiceById(decisionServiceId);
      if (ds != null) {
        for (final outId in ds.outputDecisionIds) {
          evalDecision(outId);
        }
      }
    } else {
      for (final d in defs.decisions) {
        evalDecision(d.id);
      }
    }

    return DmnEvaluationResult(
      outputs: outputs,
      traces: traces,
      diagnostics: diagnostics,
    );
  }

  Object? _evalFunction(
    DmnFunctionDefinition fn,
    List<Object?> pos,
    Map<String, Object?> named,
    Map<String, Object?> outerScope,
    Map<String, FeelCustomFunction> customFns,
  ) {
    final callScope = Map<String, Object?>.of(outerScope);
    for (var i = 0; i < fn.formalParameters.length; i++) {
      final p = fn.formalParameters[i].name;
      if (named.containsKey(p)) {
        callScope[p] = named[p];
      } else if (i < pos.length) {
        callScope[p] = pos[i];
      } else {
        callScope[p] = null;
      }
    }
    if (fn.body == null) return null;
    final diags = <String>[];
    return _evalLogic(fn.body!, callScope, customFns, diags);
  }

  Object? _evalLogic(
    DmnDecisionLogic logic,
    Map<String, Object?> scope,
    Map<String, FeelCustomFunction> customFns,
    List<String> diags,
  ) {
    switch (logic) {
      case final DmnLiteralExpression le:
        final res = FeelEvaluator.evaluate(
          le.text,
          context: scope,
          customFunctions: customFns,
        );
        for (final d in res.diagnostics) {
          if (d.severity == FeelDiagnosticSeverity.error) diags.add(d.message);
        }
        return res.value;
      case final DmnDecisionTable dt:
        return _evalDecisionTable(dt, scope, customFns, diags).value;
      case final DmnContext ctx:
        final inner = Map<String, Object?>.of(scope);
        final outMap = <String, Object?>{};
        Object? unnamedResult;
        var hasUnnamed = false;
        for (final entry in ctx.entries) {
          final val = entry.value == null
              ? null
              : _evalLogic(entry.value!, inner, customFns, diags);
          final name = entry.variable?.name.trim() ?? '';
          if (name.isEmpty) {
            unnamedResult = val;
            hasUnnamed = true;
          } else {
            inner[name] = val;
            outMap[name] = val;
          }
        }
        return hasUnnamed ? unnamedResult : outMap;
      case final DmnInvocation inv:
        final namedArgs = <String, Object?>{};
        for (final b in inv.bindings) {
          namedArgs[b.parameterName] = b.expression == null
              ? null
              : _evalLogic(b.expression!, scope, customFns, diags);
        }
        final fn = customFns[inv.calledFunction.trim()];
        if (fn == null) {
          diags.add('Invoked function "${inv.calledFunction}" not found.');
          return null;
        }
        return fn(const <Object?>[], namedArgs);
      case final DmnListExpression list:
        return list.elements
            .map((e) => _evalLogic(e, scope, customFns, diags))
            .toList();
      case final DmnFunctionDefinition fn:
        return (List<Object?> pos, Map<String, Object?> named) =>
            _evalFunction(fn, pos, named, scope, customFns);
      case final DmnRelation rel:
        return rel.rows.map((row) {
          final m = <String, Object?>{};
          for (var c = 0; c < rel.columns.length; c++) {
            final expr = c < row.length ? row[c] : '';
            m[rel.columns[c].name] = expr.trim().isEmpty
                ? null
                : FeelEvaluator.evaluate(
                    expr,
                    context: scope,
                    customFunctions: customFns,
                  ).value;
          }
          return m;
        }).toList();
    }
  }

  _TableEvalResult _evalDecisionTable(
    DmnDecisionTable dt,
    Map<String, Object?> scope,
    Map<String, FeelCustomFunction> customFns,
    List<String> diags,
  ) {
    final inputValues = dt.inputs
        .map(
          (inp) => FeelEvaluator.evaluate(
            inp.expression,
            context: scope,
            customFunctions: customFns,
          ).value,
        )
        .toList();

    final matchedIndices = <int>[];
    final matchedOutputs = <Object?>[];
    final cellMatches = <List<bool>>[];

    for (var rIdx = 0; rIdx < dt.rules.length; rIdx++) {
      final rule = dt.rules[rIdx];
      final rowBools = <bool>[];
      var allMatched = true;
      for (var cIdx = 0; cIdx < dt.inputs.length; cIdx++) {
        final expr = cIdx < rule.inputEntries.length
            ? rule.inputEntries[cIdx]
            : '';
        final res = FeelEvaluator.evaluateUnaryTests(
          expr,
          inputValues[cIdx],
          context: scope,
          customFunctions: customFns,
        );
        final ok = res.value == true;
        rowBools.add(ok);
        if (!ok) allMatched = false;
      }
      cellMatches.add(rowBools);
      if (allMatched) {
        matchedIndices.add(rIdx);
        matchedOutputs.add(_evalRuleOutput(dt, rule, scope, customFns));
      }
    }

    if (matchedOutputs.isEmpty) {
      return _TableEvalResult(
        value: _defaultOutput(dt, scope, customFns),
        matchedIndices: matchedIndices,
        cellMatches: cellMatches,
      );
    }

    switch (dt.hitPolicy) {
      case DmnHitPolicy.unique:
        if (matchedOutputs.length > 1) {
          diags.add(
            'UNIQUE hit policy violation in "${dt.id}": ${matchedOutputs.length} rules matched.',
          );
        }
        return _TableEvalResult(
          value: matchedOutputs.first,
          matchedIndices: matchedIndices,
          cellMatches: cellMatches,
        );
      case DmnHitPolicy.first:
        return _TableEvalResult(
          value: matchedOutputs.first,
          matchedIndices: <int>[matchedIndices.first],
          cellMatches: cellMatches,
        );
      case DmnHitPolicy.any:
        for (final out in matchedOutputs.skip(1)) {
          if (!FeelEvaluator.valuesEqual(out, matchedOutputs.first)) {
            diags.add(
              'ANY hit policy violation in "${dt.id}": conflicting outputs.',
            );
            break;
          }
        }
        return _TableEvalResult(
          value: matchedOutputs.first,
          matchedIndices: matchedIndices,
          cellMatches: cellMatches,
        );
      case DmnHitPolicy.ruleOrder:
        return _TableEvalResult(
          value: matchedOutputs,
          matchedIndices: matchedIndices,
          cellMatches: cellMatches,
        );
      case DmnHitPolicy.priority:
        final ordered = _sortByOutputPriority(dt, matchedOutputs, matchedIndices);
        return _TableEvalResult(
          value: ordered.outputs.first,
          matchedIndices: ordered.indices,
          cellMatches: cellMatches,
        );
      case DmnHitPolicy.outputOrder:
        final ordered = _sortByOutputPriority(dt, matchedOutputs, matchedIndices);
        return _TableEvalResult(
          value: ordered.outputs,
          matchedIndices: ordered.indices,
          cellMatches: cellMatches,
        );
      case DmnHitPolicy.collect:
        final val = _applyCollectAggregation(dt.aggregation, matchedOutputs);
        return _TableEvalResult(
          value: val,
          matchedIndices: matchedIndices,
          cellMatches: cellMatches,
        );
    }
  }

  Object? _evalRuleOutput(
    DmnDecisionTable dt,
    DmnDecisionRule rule,
    Map<String, Object?> scope,
    Map<String, FeelCustomFunction> customFns,
  ) {
    if (dt.outputs.length == 1) {
      final raw = rule.outputEntries.isNotEmpty ? rule.outputEntries.first : '';
      return raw.trim().isEmpty
          ? null
          : FeelEvaluator.evaluate(
              raw,
              context: scope,
              customFunctions: customFns,
            ).value;
    }
    final map = <String, Object?>{};
    for (var i = 0; i < dt.outputs.length; i++) {
      final out = dt.outputs[i];
      final raw = i < rule.outputEntries.length ? rule.outputEntries[i] : '';
      final key = out.name.trim().isNotEmpty ? out.name.trim() : out.id;
      map[key] = raw.trim().isEmpty
          ? null
          : FeelEvaluator.evaluate(
              raw,
              context: scope,
              customFunctions: customFns,
            ).value;
    }
    return map;
  }

  Object? _defaultOutput(
    DmnDecisionTable dt,
    Map<String, Object?> scope,
    Map<String, FeelCustomFunction> customFns,
  ) {
    if (dt.outputs.length == 1 &&
        dt.outputs.first.defaultOutputEntry != null &&
        dt.outputs.first.defaultOutputEntry!.trim().isNotEmpty) {
      return FeelEvaluator.evaluate(
        dt.outputs.first.defaultOutputEntry!,
        context: scope,
        customFunctions: customFns,
      ).value;
    }
    return null;
  }

  _OrderedOutputs _sortByOutputPriority(
    DmnDecisionTable dt,
    List<Object?> outputs,
    List<int> indices,
  ) {
    final firstOut = dt.outputs.isNotEmpty ? dt.outputs.first : null;
    final priority = <Object?>[];
    if (firstOut?.outputValues != null && firstOut!.outputValues!.trim().isNotEmpty) {
      final parsed = FeelEvaluator.evaluate('[${firstOut.outputValues}]').value;
      if (parsed is List) priority.addAll(parsed);
    }

    int rank(Object? value) {
      final target = value is Map && firstOut != null
          ? value[firstOut.name.isNotEmpty ? firstOut.name : firstOut.id]
          : value;
      final idx = priority.indexWhere((p) => FeelEvaluator.valuesEqual(p, target));
      return idx < 0 ? priority.length + 1 : idx;
    }

    final pairs = List.generate(
      outputs.length,
      (i) => (output: outputs[i], index: indices[i]),
    )..sort((a, b) => rank(a.output).compareTo(rank(b.output)));
    return _OrderedOutputs(
      outputs: pairs.map((p) => p.output).toList(),
      indices: pairs.map((p) => p.index).toList(),
    );
  }

  Object? _applyCollectAggregation(
    DmnBuiltinAggregator agg,
    List<Object?> outputs,
  ) {
    switch (agg) {
      case DmnBuiltinAggregator.none:
        return outputs;
      case DmnBuiltinAggregator.count:
        return outputs.length;
      case DmnBuiltinAggregator.sum:
        final nums = outputs.whereType<num>().toList();
        return nums.isEmpty ? 0 : nums.reduce((a, b) => a + b);
      case DmnBuiltinAggregator.min:
        if (outputs.isEmpty) return null;
        var best = outputs.first;
        for (final v in outputs.skip(1)) {
          final c = FeelEvaluator.compareValues(v, best);
          if (c != null && c < 0) best = v;
        }
        return best;
      case DmnBuiltinAggregator.max:
        if (outputs.isEmpty) return null;
        var best = outputs.first;
        for (final v in outputs.skip(1)) {
          final c = FeelEvaluator.compareValues(v, best);
          if (c != null && c > 0) best = v;
        }
        return best;
    }
  }
}

final class _TableEvalResult {
  const _TableEvalResult({
    required this.value,
    required this.matchedIndices,
    required this.cellMatches,
  });

  final Object? value;
  final List<int> matchedIndices;
  final List<List<bool>> cellMatches;
}

final class _OrderedOutputs {
  const _OrderedOutputs({required this.outputs, required this.indices});
  final List<Object?> outputs;
  final List<int> indices;
}
