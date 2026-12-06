import 'dart:math';

import 'package:crossnumber/src/expressions/cartesian.dart';
import 'package:crossnumber/src/expressions/polyadic.dart';
import '../models/evaluation_result.dart';
import '../models/expressable.dart';
import '../models/puzzle_definition.dart';
import 'expression.dart';
import 'generators.dart';
import 'monadic.dart';

// Arbitrary min/max limit when do not know what values are to be operated on
const arbitraryLimit = 10000;

/// Evaluates an [Expression] tree to a list of possible numerical results.
///
/// The evaluator can handle variables, generators, and references to grid entries,
/// provided that the necessary context ([puzzle]) is given.
class Evaluator implements ExpressionVisitor<List<EvaluationResult>> {
  final PuzzleDefinition puzzle;
  static final GeneratorRegistry _generatorRegistry = GeneratorRegistry();
  static final MonadicFunctionRegistry _monadicFunctionRegistry = MonadicFunctionRegistry();
  static final PolyadicFunctionRegistry _polyadicFunctionRegistry = PolyadicFunctionRegistry();
  Map<String, int> _pinnedVariables;
  String? _selfReferenceId;
  Set<int>? _selfValues;

  /// Candidate values for a root `NOT` expression.
  ///
  /// A root `NOT` only has to consider values that the owner can still take.
  /// Without this, every pass enumerates the whole `min`..`max` range even when
  /// the domain has narrowed to a handful of values.
  Set<int>? _notUniverse;

  // The minimum and maximum result values for the evaluation
  num? minResult;
  num? maxResult;

  /// Use a wider fallback for a left operand whose range is not known.
  ///
  /// Long-entry puzzles can enable this when expression results or intermediate
  /// values exceed the normal small-clue limit.
  bool wideLeftFallback = false;
  // Previously known results for the evaluation, used for hard-coded #result generator
  List<int>? knownResults;

  /// Sorted copies of large domains, shared with [copyWith] copies.
  ///
  /// A range lookup on a large domain used to scan the whole set for every
  /// candidate value of the other operand. Binary searching a sorted copy keeps
  /// nested arithmetic expressions affordable.
  Map<Set<int>, List<int>> _sortedDomains = {};

  /// Creates a new evaluator with the given [puzzle] context.
  Evaluator(this.puzzle) : _pinnedVariables = {};
  Evaluator copyWith({Map<String, int>? pinnedVariables}) {
    return Evaluator(puzzle)
      .._pinnedVariables = pinnedVariables ?? _pinnedVariables
      ..minResult = minResult
      ..maxResult = maxResult
      ..knownResults = knownResults
      .._selfReferenceId = _selfReferenceId
      .._selfValues = _selfValues
      .._notUniverse = _notUniverse
      .._sortedDomains = _sortedDomains
      ..wideLeftFallback = wideLeftFallback;
  }

  /// Evaluates the given [expressable] and returns a list of [EvaluationFinalResult]
  /// containing the evaluated values and their corresponding variable values.
  List<EvaluationFinalResult> evaluate(Expressable expressable,
      {required int min, required int max, Set<int>? previousResults}) {
    ensureKnownResultSet(min, max, previousResults);

    var results = <EvaluationFinalResult>[];
    var haveResults = false;
    for (var i = 0; i < expressable.expressionTrees.length; i++) {
      final expression = expressable.expressionTrees[i];
      final variables = expressable.variableLists[i];
      // A root NOT only needs to consider the owner's remaining values.
      _notUniverse =
          expression is UnaryExpression && expression.operator.type == TokenType.NOT ? previousResults : null;
      try {
        final selfReferences = variables.contains(expressable.id);
        final candidates = haveResults
            ? _candidatesForExpression(results, variables, selfReferences)
            : _initialCandidates(previousResults, selfReferences);
        // A root conjunction pins its shared variables internally, so the
        // candidate search would enumerate the other variables once per
        // candidate instead.
        final rootIsConjunction = expression is BinaryExpression && expression.operator.type == TokenType.AMPERSAND;
        final useCandidates =
            candidates.isNotEmpty && !rootIsConjunction && _candidateSearchIsSmaller(variables, candidates);
        final expressionResults = _evaluateExpressionWithCandidates(
          expression,
          variables,
          min: min,
          max: max,
          candidates: useCandidates ? candidates : const [],
          restrictSelfReference: useCandidates && (haveResults || previousResults != null),
          selfReferenceId: useCandidates && selfReferences ? expressable.id : null,
        );
        // If expression involved this expressable, then the result value must match the expressable's value
        if (variables.contains(expressable.id) &&
            expressionResults.every((r) => r.variableValues.containsKey(expressable.id))) {
          expressionResults.removeWhere((r) => r.value != r.variableValues[expressable.id]);
        }
        if (selfReferences && previousResults != null && i == 0) {
          expressionResults.removeWhere((r) => !previousResults.contains(r.value));
        }
        if (!haveResults) {
          results = expressionResults;
          haveResults = true;
        } else {
          results = resultsIntersection(results, expressionResults);
        }
      } on EvaluatorNotPossibleException {
        // If all expressions cannot be evaluated, then rethrow the exception
        if (!haveResults && i == expressable.expressionTrees.length - 1) {
          rethrow;
        }
      }
    }
    return results.toList();
  }

  bool _candidateSearchIsSmaller(List<String> variables, List<_EvaluationCandidate> candidates) {
    var combinations = 1;
    for (final variable in variables) {
      if (_pinnedVariables.containsKey(variable)) continue;
      final possibleValues = puzzle.getExpressable(variable).possibleValues;
      if (possibleValues == null) return true;
      combinations *= possibleValues.length;
      if (combinations >= candidates.length * 2) continue;
    }
    return candidates.length * 2 < combinations;
  }

  List<_EvaluationCandidate> _initialCandidates(Set<int>? previousResults, bool selfReferences) {
    if (!selfReferences || previousResults == null) return const [];
    return previousResults.map((value) => _EvaluationCandidate({}, value)).toList();
  }

  List<_EvaluationCandidate> _candidatesForExpression(
      List<EvaluationFinalResult> results, List<String> variables, bool selfReferences) {
    final candidates = <_EvaluationCandidate>[];
    for (final result in results) {
      final assignment = <String, int>{};
      for (final variable in variables) {
        final value = result.variableValues[variable];
        if (value != null) assignment[variable] = value;
      }
      final candidate = _EvaluationCandidate(assignment, selfReferences ? result.value : null);
      if (!candidates.contains(candidate)) candidates.add(candidate);
    }
    return candidates;
  }

  List<EvaluationFinalResult> _evaluateExpressionWithCandidates(Expression expression, List<String> variables,
      {required int min,
      required int max,
      required List<_EvaluationCandidate> candidates,
      required bool restrictSelfReference,
      String? selfReferenceId}) {
    if (candidates.isEmpty && selfReferenceId != null && restrictSelfReference) return [];
    if (candidates.isEmpty) return evaluateExpression(expression, variables, min: min, max: max);

    final results = <EvaluationFinalResult>[];
    for (final candidate in candidates) {
      final pinnedVariables = Map<String, int>.from(_pinnedVariables);
      var consistent = true;
      for (final entry in candidate.variableValues.entries) {
        final existingValue = pinnedVariables[entry.key];
        if (existingValue != null && existingValue != entry.value) {
          consistent = false;
          break;
        }
        pinnedVariables[entry.key] = entry.value;
      }
      if (selfReferenceId != null && candidate.selfValue != null) {
        final existingValue = pinnedVariables[selfReferenceId];
        if (existingValue != null && existingValue != candidate.selfValue) continue;
        pinnedVariables[selfReferenceId] = candidate.selfValue!;
      }
      if (!consistent) continue;

      final evaluator = copyWith(pinnedVariables: pinnedVariables)
        .._selfReferenceId = selfReferenceId
        .._selfValues = candidate.selfValue == null ? null : {candidate.selfValue!};
      final candidateResults = evaluator.evaluateExpression(expression, variables, min: min, max: max);
      results.addAll(candidateResults);
    }
    return results.toSet().toList();
  }

  /// Evaluates the given [expression] with the provided [variables] and returns
  /// a list of [EvaluationFinalResult] containing the evaluated values and their
  /// corresponding variable values.
  List<EvaluationFinalResult> evaluateExpression(Expression expression, List<String> variables,
      {required int min, required int max, Set<int>? previousResults}) {
    ensureKnownResultSet(min, max, previousResults);
    // Some variables may be pinned already
    var unpinnedVariables = variables.where((v) => !_pinnedVariables.containsKey(v)).toList();
    // Roots that pin their own variables internally are evaluated directly.
    // Running `_internalEvaluate` first would enumerate every variable
    // combination before the operator gets a chance to prune. Keep the normal
    // capped path for expressions with many variables: the direct path would
    // otherwise bypass the safety cap and build a huge result list.
    if (unpinnedVariables.length <= 3 && _handlesVariablesInternally(expression)) {
      final results = _evaluateWithPinnedVariables(expression, min: min as num, max: max as num);
      return _finalResults(results, min, max);
    }
    var combinations = tooManyCombinations(unpinnedVariables);
    if (combinations != null) {
      throw EvaluatorNotPossibleException(
          'Too many combinations $combinations for variables: ${unpinnedVariables.join(', ')}');
    }
    final results = _internalEvaluate(expression, unpinnedVariables, min: min as num, max: max as num);
    return _finalResults(results, min, max);
  }

  List<EvaluationFinalResult> _finalResults(List<EvaluationResult> results, int min, int max) {
    return results
        .where((r) => r.value.isFinite && r.value.truncate() == r.value)
        .map((r) => EvaluationFinalResult(r.value.toInt(), r.variableValues))
        .where((r) => r.value >= min && r.value <= max)
        .toSet()
        .toList();
  }

  /// Evaluates the given [expressable] and returns a list of integer results
  /// that fall within the specified [min] and [max] range.
  List<int> evaluateNoVariables(Expressable expressable, {required int min, required int max}) {
    ensureKnownResultSet(min, max);
    var results = <int>{};
    for (var i = 0; i < expressable.expressionTrees.length; i++) {
      final expression = expressable.expressionTrees[i];
      final variables = expressable.variableLists[i];
      final expressionResults = evaluateExpressionNoVariables(expression, variables, min: min, max: max);
      if (i == 0) {
        results = expressionResults.toSet();
      } else {
        results = results.intersection(expressionResults.toSet());
      }
      if (results.isEmpty) {
        // No results possible, so no need to continue evaluating other expressions
        break;
      }
    }
    return results.toList();
  }

  /// Evaluates the given [expression] with the provided [variables] and returns
  /// a list of integer results that fall within the specified [min] and [max] range.
  List<int> evaluateExpressionNoVariables(Expression expression, List<String> variables,
      {required int min, required int max}) {
    ensureKnownResultSet(min, max);
    // Some variables may be pinned already
    var unpinnedVariables = variables.where((v) => !_pinnedVariables.containsKey(v)).toList();
    final results = _internalEvaluate(expression, unpinnedVariables, min: min as num, max: max as num);
    return results
        .where((r) => r.value.isFinite && r.value.truncate() == r.value)
        .map((r) => r.value.toInt())
        .where((r) => r >= min && r <= max)
        .toSet()
        .toList();
  }

  List<EvaluationResult> _internalEvaluate(Expression expression, List<String> unpinnedVariables,
      {required num min, required num max}) {
    if (unpinnedVariables.isEmpty) {
      return _evaluateWithPinnedVariables(expression, min: min, max: max);
    }

    final results = <EvaluationResult>{};
    final currentVariable = unpinnedVariables.first;
    final newUnpinnedVariables = unpinnedVariables.sublist(1);

    var expressable = puzzle.getExpressable(currentVariable);
    final possibleValues = expressable.possibleValues!;

    for (final value in possibleValues) {
      // Check for duplicate variable values
      if (_pinnedVariables.containsValue(value)) continue;

      final newPinnedVariables = Map<String, int>.from(_pinnedVariables);
      newPinnedVariables[currentVariable] = value;

      final evaluator = copyWith(pinnedVariables: newPinnedVariables);
      final result = evaluator._internalEvaluate(expression, newUnpinnedVariables, min: min, max: max);
      results.addAll(result);
    }

    return results.toList();
  }

  List<EvaluationResult> _evaluateWithPinnedVariables(Expression expression, {required num min, required num max}) {
    return expression.accept(this, min: min, max: max);
  }

  /// Domains at least this large are sorted once and searched by range.
  static const _sortedDomainThreshold = 64;

  /// The values of [values] inside `[min, max]`.
  Iterable<int> _valuesInRange(Set<int> values, num min, num max) {
    if (values.length < _sortedDomainThreshold) {
      return values.where((value) => value >= min && value <= max);
    }
    final sorted = _sortedDomains.putIfAbsent(values, () => values.toList()..sort());
    return sorted.getRange(_lowerBound(sorted, min), _upperBound(sorted, max));
  }

  static int _lowerBound(List<int> sorted, num value) {
    var low = 0;
    var high = sorted.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (sorted[mid] < value) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  static int _upperBound(List<int> sorted, num value) {
    var low = 0;
    var high = sorted.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (sorted[mid] <= value) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  @override
  List<EvaluationResult> visitNumberExpression(NumberExpression expression, {required num min, required num max}) {
    final value = expression.value;
    // Hack! Do not impose range check for constants
    // if (value >= min && value <= max)
    return [EvaluationResult(value, {})];
  }

  @override
  List<EvaluationResult> visitVariableExpression(VariableExpression expression, {required num min, required num max}) {
    // Check for pinned variable first
    if (_pinnedVariables.containsKey(expression.name)) {
      final value = _pinnedVariables[expression.name]!;
      if (value >= min && value <= max) {
        return [
          EvaluationResult(value, {expression.name: value})
        ];
      }
      return [];
    }
    // If not pinned, self-reference values may be restricted
    if (expression.name == _selfReferenceId && _selfValues != null) {
      return _selfValues!
          .where((value) => value >= min && value <= max)
          .map((value) => EvaluationResult(value, {expression.name: value}))
          .toList();
    }
    // Expressale possible values
    var expressable = puzzle.getExpressable(expression.name);
    return _valuesInRange(expressable.possibleValues ?? <int>{}, min, max)
        .map((e) => EvaluationResult(e, {expression.name: e}))
        .toList();
  }

  @override
  List<EvaluationResult> visitGeneratorExpression(GeneratorExpression expression,
      {required num min, required num max}) {
    // Hard-coded #results generator returns previous values
    if (expression.name == 'result') {
      if (knownResults == null) {
        throw EvaluatorException('No known results for generator #result');
      }
      return knownResults!.map((e) => EvaluationResult(e, {})).toList();
    }
    final generator = _generatorRegistry.get(expression.name);
    if (generator != null) {
      return generator.getValues(min.ceil(), max.floor()).map((e) => EvaluationResult(e, {})).toList();
    }
    throw EvaluatorException('Unknown generator: ${expression.name}');
  }

  @override
  List<EvaluationResult> visitBinaryExpression(BinaryExpression expression, {required num min, required num max}) {
    // Equality is symmetric. Evaluate the cheaper side first so a generator or
    // a single variable does not have to be recomputed for every value of a
    // large arithmetic expression.
    var leftExpression = expression.left;
    var rightExpression = expression.right;
    if (expression.operator.type == TokenType.EQUAL &&
        _expressionCost(rightExpression) < _expressionCost(leftExpression)) {
      leftExpression = expression.right;
      rightExpression = expression.left;
    }

    num leftMin = -max;
    num leftMax = max;
    if (expression.operator.type == TokenType.EQUAL) {
      // Both sides equal the result, so the first side only has to be
      // evaluated inside the second side's possible value range. This keeps
      // `$multiple(X)` from enumerating its whole 1..100000 output when the
      // other side can only reach a few hundred values.
      final (lo, hi) = _expressionRange(rightExpression, min, max);
      leftMin = min > lo ? min : lo;
      leftMax = max < hi ? max : hi;
      if (leftMin > leftMax) return const [];
    } else if (!_isRangeReliable(leftExpression) &&
        expression.operator.type == TokenType.PLUS &&
        _isRangeReliable(rightExpression)) {
      // A generator or other opaque left side cannot use a fixed fallback.
      // Invert the result range through the exact right side instead.
      final (lo, hi) = _expressionRange(rightExpression, min, max);
      leftMin = min - hi;
      leftMax = max - lo;
      if (leftMin > leftMax) return const [];
    } else if (!_isRangeReliable(leftExpression) &&
        expression.operator.type == TokenType.MINUS &&
        _isRangeReliable(rightExpression)) {
      final (lo, hi) = _expressionRange(rightExpression, min, max);
      leftMin = min + lo;
      leftMax = max + hi;
      if (leftMin > leftMax) return const [];
    } else {
      // TODO If child nodes only have one value, then we can compute it and use that value to compuute the min/max for the other side.
      final fallback = wideLeftFallback
          ? [
                arbitraryLimit,
                _maxAbsValue(leftExpression),
                min.abs(),
                max.abs(),
              ].reduce((a, b) => a > b ? a : b) +
              arbitraryLimit
          : arbitraryLimit;
      leftMin = -fallback;
      leftMax = fallback;
    }

    if (expression.operator.type == TokenType.AMPERSAND) {
      return _evaluateConjunction(leftExpression, rightExpression, leftMin, leftMax);
    }

    final leftValues = _evaluateWithPinnedVariables(leftExpression, min: leftMin, max: leftMax);
    final results = <EvaluationResult>{};
    for (final leftResult in leftValues) {
      final left = leftResult.value;
      num rightMin, rightMax;
      switch (expression.operator.type) {
        case TokenType.PLUS:
          rightMin = min - left;
          rightMax = max - left;
          break;
        case TokenType.MINUS:
          rightMin = left - max;
          rightMax = left - min;
          break;
        case TokenType.STAR:
          if (left == 0) continue;
          if (left > 0) {
            rightMin = min / left;
            rightMax = max / left;
          } else {
            // left < 0
            rightMin = max / left;
            rightMax = min / left;
          }
          break;
        case TokenType.SLASH:
          if (left == 0) continue;
          if (min > 0 && max > 0) {
            rightMin = left / max;
            rightMax = left / min;
          } else if (min < 0 && max < 0) {
            rightMax = left / max;
            rightMin = left / min;
          } else {
            // Really there are two ranges that do not include a range around zero
            rightMin = -1000;
            rightMax = 1000;
          }
          if (rightMin > rightMax) {
            (rightMin, rightMax) = (rightMax, rightMin);
          }
          break;
        case TokenType.MODULUS:
          rightMin = 1;
          rightMax = leftMax;
          break;
        case TokenType.EXPONENT:
          if (left == 0) continue;
          if (min < 1) min = 1;
          rightMin = left <= 1 ? 2 : log(min) / log(left);
          if (rightMin == 0) rightMin = 1; // Avoid zero exponent
          rightMax = left <= 1 ? max : log(max) / log(left);
          break;
        case TokenType.EQUAL:
          // The result must equal both sides, so the right side only has to be
          // evaluated for the current left value.
          rightMin = left;
          rightMax = left;
          break;
        case TokenType.AMPERSAND:
        case TokenType.LESS:
        case TokenType.GREATER:
          rightMin = leftMin;
          rightMax = leftMax;
          break;
        default:
          throw EvaluatorException('Unknown binary operator: ${expression.operator.type}');
      }
      final rightValues = _evaluateWithPinnedVariables(rightExpression, min: rightMin, max: rightMax);
      for (final rightResult in rightValues) {
        final right = rightResult.value;
        num resultValue;
        switch (expression.operator.type) {
          case TokenType.PLUS:
            resultValue = left + right;
            break;
          case TokenType.MINUS:
            resultValue = left - right;
            break;
          case TokenType.STAR:
            resultValue = left * right;
            break;
          case TokenType.SLASH:
            if (right != 0) {
              resultValue = left / right;
            } else {
              continue;
            }
            break;
          case TokenType.MODULUS:
            if (right != 0) {
              resultValue = left % right;
            } else {
              continue;
            }
            break;
          case TokenType.EXPONENT:
            resultValue = pow(left, right);
            break;
          case TokenType.EQUAL:
            if (left != right) continue;
            resultValue = left;
            break;
          case TokenType.LESS:
            if (left >= right) continue;
            resultValue = left;
            break;
          case TokenType.GREATER:
            if (left <= right) continue;
            resultValue = left;
            break;
          case TokenType.AMPERSAND:
            // Existence of both sides is enough to return a value
            resultValue = left;
            break;
          default:
            throw EvaluatorException('Unknown binary operator: ${expression.operator.type}');
        }
        // compute the intersection of left and right variableValues for common variables
        final leftVariableValues = leftResult.variableValues;
        final rightVariableValues = rightResult.variableValues;
        var consistent = true;
        for (var key in leftVariableValues.keys) {
          if (rightVariableValues.containsKey(key) && leftVariableValues[key] != rightVariableValues[key]) {
            consistent = false;
            break;
          }
        }
        if (!consistent) continue;

        var variableValues = {...leftVariableValues, ...rightVariableValues};
        results.add(EvaluationResult(resultValue, variableValues));
      }
    }
    return results.toList();
  }

  /// Evaluates `left & right`.
  ///
  /// Both sides must hold, so the cheaper side is evaluated first and its
  /// variable values are pinned while evaluating the other side. This keeps a
  /// conjunction such as `A7 < D10 & A7 = 'D10` linear instead of enumerating
  /// every comparison pair.
  List<EvaluationResult> _evaluateConjunction(
    Expression left,
    Expression right,
    num min,
    num max,
  ) {
    final evaluateLeftFirst = _expressionCost(left) <= _expressionCost(right);
    final first = evaluateLeftFirst ? left : right;
    final second = evaluateLeftFirst ? right : left;

    final results = <EvaluationResult>{};
    final firstValues = _evaluateWithPinnedVariables(first, min: min, max: max);
    for (final firstResult in firstValues) {
      final pinned = <String, int>{..._pinnedVariables, ...firstResult.variableValues};
      final evaluator = copyWith(pinnedVariables: pinned);
      final secondValues = evaluator._evaluateWithPinnedVariables(second, min: min, max: max);
      for (final secondResult in secondValues) {
        final leftValue = evaluateLeftFirst ? firstResult.value : secondResult.value;
        results.add(EvaluationResult(leftValue, {
          ...firstResult.variableValues,
          ...secondResult.variableValues,
        }));
      }
    }
    return results.toList();
  }

  @override
  List<EvaluationResult> visitIfExpression(IfExpression expression, {required num min, required num max}) {
    final conditionResults = _evaluateWithPinnedVariables(
      expression.condition,
      min: -arbitraryLimit > min ? min : -arbitraryLimit,
      max: arbitraryLimit < max ? max : arbitraryLimit,
    );
    if (conditionResults.isEmpty) return [];

    // Pin the condition's variables while evaluating the value. Without this,
    // `@ IF @ % 4 = 1` cross-products the condition and value over the whole
    // domain (billions of pairs).
    final results = <EvaluationResult>{};
    for (final conditionResult in conditionResults) {
      final pinned = <String, int>{..._pinnedVariables, ...conditionResult.variableValues};
      final evaluator = copyWith(pinnedVariables: pinned);
      final valueResults = evaluator._evaluateWithPinnedVariables(expression.value, min: min, max: max);
      for (final valueResult in valueResults) {
        results.add(EvaluationResult(valueResult.value, {
          ...conditionResult.variableValues,
          ...valueResult.variableValues,
        }));
      }
    }
    return results.toList();
  }

  @override
  List<EvaluationResult> visitUnaryExpression(UnaryExpression expression, {required num min, required num max}) {
    var type = expression.operator.type;
    if (type == TokenType.NOT) {
      final candidateValues = _selfValues ??
          _notUniverse ??
          {
            for (var value = min.ceil(); value <= max.floor(); value++) value,
          };

      // A negated generator only needs membership tests. Evaluating the
      // generator first would materialise its whole value list, which is very
      // expensive for five-digit entries.
      final operand = _unwrapGrouping(expression.right);
      if (operand is GeneratorExpression) {
        final excluded = _generatorValues(operand, max);
        if (excluded != null) {
          return [
            for (var value in candidateValues)
              if (!excluded(value)) EvaluationResult(value, {})
          ];
        }
      }

      final operandValues = _evaluateWithPinnedVariables(expression.right, min: min, max: max);
      final excludedValues = operandValues.map((result) => result.value).toSet();
      return [
        for (var value in candidateValues)
          if (!excludedValues.contains(value)) EvaluationResult(value, {})
      ];
    }
    var rightMin = type == TokenType.MINUS ? -max : min;
    var rightMax = type == TokenType.MINUS ? -min : max;
    if (type == TokenType.REVERSE) {
      if (min == max) {
        // The result is a single value, so the operand is exactly its reverse.
        rightMin = _reverseInt(min.toInt());
        rightMax = rightMin;
      } else {
        // The operand is not bounded by the owner's current range: a 3-digit
        // owner narrowed to {821} still has to search 3-digit operands for 128.
        // Widen to the operand's digit range and let the caller's min/max filter
        // the reversed results.
        final digits = max.floor().abs().toString().length;
        rightMin = 0;
        rightMax = pow(10, digits).toInt() - 1;
      }
    }
    final rightValues = _evaluateWithPinnedVariables(expression.right, min: rightMin, max: rightMax);
    final results = <EvaluationResult>{};
    for (final rightResult in rightValues) {
      final right = rightResult.value;
      switch (type) {
        case TokenType.MINUS:
          results.add(EvaluationResult(-right, rightResult.variableValues));
          break;
        case TokenType.REVERSE:
          final reversed = int.parse(right.toInt().toString().split('').reversed.join(''));
          results.add(EvaluationResult(reversed, rightResult.variableValues));
          break;
        default:
          throw EvaluatorException('Invalid unary operator.');
      }
    }
    return results.toList();
  }

  @override
  List<EvaluationResult> visitGroupingExpression(GroupingExpression expression, {required num min, required num max}) {
    return _evaluateWithPinnedVariables(expression.expression, min: min, max: max);
  }

  @override
  List<EvaluationResult> visitGridReferenceExpression(GridReferenceExpression expression,
      {required num min, required num max}) {
    final referenceId = '${expression.gridId}.${expression.referenceId}';
    if (referenceId == _selfReferenceId && _selfValues != null) {
      return _selfValues!
          .where((value) => value >= min && value <= max)
          .map((value) => EvaluationResult(value, {}))
          .toList();
    }
    final expressable = puzzle.getExpressable(referenceId);
    if (expressable.possibleValues == null) return [];
    return _valuesInRange(expressable.possibleValues!, min, max).map((e) => EvaluationResult(e, {})).toList();
  }

  @override
  List<EvaluationResult> visitMonadicExpression(MonadicExpression expression, {required num min, required num max}) {
    // Heuristic for min/max of argument to function
    num fmin = 1;
    num fmax = max;
    final fname = expression.operator.lexeme;
    final maxOp = _monadicFunctionRegistry.getMaxOp(fname);
    if (maxOp == MonadicMaxOp.double) {
      fmax = max * 2;
    } else if (maxOp == MonadicMaxOp.same) {
      // The function returns a subset of its input, so the operand range is the
      // result range. This matters when the result is pinned by an equality.
      fmin = min;
      fmax = max;
    } else if (maxOp == MonadicMaxOp.limit) {
      // `limit` functions can read values beyond the caller's range, so use the
      // widest known bound: the caller's max, the owner's max, or the old
      // arbitrary cap.
      fmax = max;
      if (maxResult != null && maxResult! > fmax) fmax = maxResult!;
      if (fmax < arbitraryLimit) fmax = arbitraryLimit;
    } else if (maxOp == MonadicMaxOp.square) {
      fmax = maxResult! * maxResult!;
    } else if (maxOp == MonadicMaxOp.cube) {
      fmax = maxResult! * maxResult! * maxResult!;
    } else {
      fmax = max;
    }
    final values = _evaluateWithPinnedVariables(expression.right, min: fmin, max: fmax);
    final function = _monadicFunctionRegistry.get(fname);
    if (function != null) {
      var results = <EvaluationResult>[];
      for (var valueResult in values) {
        // Monadic functions return int, convert to num
        var valueValue = valueResult.value.toInt();
        var resultValue = function([valueValue], min: min.toInt(), max: max.toInt());
        var result = resultValue
            .where((value) => value >= min && value <= max)
            .map((e) => EvaluationResult(e, valueResult.variableValues))
            .toList();
        if (result.isEmpty) continue;
        results.addAll(result);
      }
      return results;
    }
    throw EvaluatorException('Unknown monadic function: ${expression.operator.lexeme}');
  }

  @override
  List<EvaluationResult> visitPolyadicExpression(PolyadicExpression expression, {required num min, required num max}) {
    // Heuristic for min/max of argument to function
    num fmin = 1;
    num fmax = max;
    final fname = expression.operator.lexeme;
    final maxOp = _polyadicFunctionRegistry.getMaxOp(fname);
    if (maxOp == PolyadicMaxOp.double) {
      fmax = max * 2;
    } else if (maxOp == PolyadicMaxOp.limit) {
      fmax = arbitraryLimit;
    } else if (maxOp == PolyadicMaxOp.square) {
      fmax = maxResult! * maxResult!;
    } else if (maxOp == PolyadicMaxOp.cube) {
      fmax = maxResult! * maxResult! * maxResult!;
    } else {
      fmax = max;
    }
    var args = <List<EvaluationResult>>[];
    var results = <EvaluationResult>[];
    for (final operand in expression.operands) {
      var operandValues = _evaluateWithPinnedVariables(operand, min: fmin, max: fmax);
      if (operandValues.isEmpty) {
        // No results
        return results;
      }
      args.add(operandValues);
    }
    final function = _polyadicFunctionRegistry.get(fname);
    if (function != null) {
      for (var arguments in cartesian(args)) {
        // Check that all variableValues are consistent across arguments
        var variableValues = <String, int>{};
        var consistent = true;
        var values = <int>[];
        for (var arg in arguments) {
          for (var key in arg.variableValues.keys) {
            if (variableValues.containsKey(key) && variableValues[key] != arg.variableValues[key]) {
              consistent = false;
              break;
            }
            variableValues[key] = arg.variableValues[key]!;
          }
          if (!consistent) break;
          values.add(arg.value.toInt());
        }
        if (!consistent) continue;
        var resultValue = function(values, min: min.toInt(), max: max.toInt());
        var result = resultValue
            .where((value) => value >= min && value <= max)
            .map((e) => EvaluationResult(e, variableValues))
            .toList();
        if (result.isEmpty) continue;
        results.addAll(result);
      }
      return results;
    }
    throw EvaluatorException('Unknown Polyadic function: ${expression.operator.lexeme}');
  }

  /// Removes any grouping nodes so `NOT (#prime)` sees the generator.
  static Expression _unwrapGrouping(Expression expression) {
    var current = expression;
    while (current is GroupingExpression) {
      current = current.expression;
    }
    return current;
  }

  /// True when the expression's operators pin variables themselves.
  ///
  /// Equalities, conjunctions, conditionals and negations derive ranges or pin
  /// shared variables while they evaluate. Enumerating all variables first
  /// would defeat that and can turn a linear evaluation into a cross product.
  bool _handlesVariablesInternally(Expression expression) {
    final current = _unwrapGrouping(expression);
    if (current is UnaryExpression) {
      if (current.operator.type == TokenType.NOT) return true;
      return _handlesVariablesInternally(current.right);
    }
    if (current is IfExpression) return true;
    if (current is MonadicExpression) return _handlesVariablesInternally(current.right);
    if (current is BinaryExpression) {
      final operator = current.operator.type;
      return operator == TokenType.EQUAL || operator == TokenType.AMPERSAND;
    }
    return false;
  }

  static int _reverseInt(int value) {
    final negative = value < 0;
    final reversed = int.parse(value.abs().toString().split('').reversed.join(''));
    return negative ? -reversed : reversed;
  }

  /// Whether [_expressionRange] gives a true bound for [expression].
  ///
  /// Unknown nodes fall back to the caller's range, which is not a bound for an
  /// operand of a sum or difference.
  bool _isRangeReliable(Expression expression) {
    if (expression is NumberExpression) return true;
    if (expression is VariableExpression) return true;
    if (expression is GridReferenceExpression) return true;
    if (expression is GroupingExpression) return _isRangeReliable(expression.expression);
    if (expression is UnaryExpression) {
      return expression.operator.type == TokenType.MINUS && _isRangeReliable(expression.right);
    }
    if (expression is BinaryExpression) {
      final left = _isRangeReliable(expression.left);
      final right = _isRangeReliable(expression.right);
      switch (expression.operator.type) {
        case TokenType.PLUS:
        case TokenType.MINUS:
        case TokenType.STAR:
          return left && right;
        default:
          return false;
      }
    }
    return false;
  }

  /// The largest absolute literal, variable or grid-reference value in
  /// [expression], or [arbitraryLimit] when it cannot be determined.
  int _maxAbsValue(Expression expression) {
    if (expression is NumberExpression) return expression.value.abs().toInt();
    if (expression is VariableExpression) {
      final values = puzzle.getExpressable(expression.name).possibleValues;
      if (values == null || values.isEmpty) return arbitraryLimit;
      return values.map((value) => value.abs()).reduce((a, b) => a > b ? a : b);
    }
    if (expression is GridReferenceExpression) {
      final id = '${expression.gridId}.${expression.referenceId}';
      final values = puzzle.getExpressable(id).possibleValues;
      if (values == null || values.isEmpty) return arbitraryLimit;
      return values.map((value) => value.abs()).reduce((a, b) => a > b ? a : b);
    }
    if (expression is GroupingExpression) return _maxAbsValue(expression.expression);
    if (expression is UnaryExpression) return _maxAbsValue(expression.right);
    if (expression is BinaryExpression) {
      final left = _maxAbsValue(expression.left);
      final right = _maxAbsValue(expression.right);
      return left > right ? left : right;
    }
    return arbitraryLimit;
  }

  /// The possible value range of [expression] inside `[min, max]`.
  ///
  /// This is a conservative interval estimate used to bound the other side of
  /// an equality. Unknown nodes fall back to the caller's range.
  (num, num) _expressionRange(Expression expression, num min, num max) {
    if (expression is NumberExpression) return (expression.value, expression.value);
    if (expression is VariableExpression) {
      final values = puzzle.getExpressable(expression.name).possibleValues;
      if (values == null || values.isEmpty) return (min, max);
      return (
        values.reduce((a, b) => a < b ? a : b),
        values.reduce((a, b) => a > b ? a : b),
      );
    }
    if (expression is GridReferenceExpression) {
      final id = '${expression.gridId}.${expression.referenceId}';
      final values = puzzle.getExpressable(id).possibleValues;
      if (values == null || values.isEmpty) return (min, max);
      return (
        values.reduce((a, b) => a < b ? a : b),
        values.reduce((a, b) => a > b ? a : b),
      );
    }
    if (expression is GroupingExpression) return _expressionRange(expression.expression, min, max);
    if (expression is UnaryExpression) {
      if (expression.operator.type == TokenType.MINUS) {
        final (lo, hi) = _expressionRange(expression.right, -max, -min);
        return (-hi, -lo);
      }
      if (expression.operator.type == TokenType.REVERSE) {
        final digits = max.floor().abs().toString().length;
        return (0, pow(10, digits).toInt() - 1);
      }
      return (min, max);
    }
    if (expression is BinaryExpression) {
      final (leftLo, leftHi) = _expressionRange(expression.left, min, max);
      final (rightLo, rightHi) = _expressionRange(expression.right, min, max);
      switch (expression.operator.type) {
        case TokenType.PLUS:
          return (leftLo + rightLo, leftHi + rightHi);
        case TokenType.MINUS:
          return (leftLo - rightHi, leftHi - rightLo);
        case TokenType.STAR:
          final products = [leftLo * rightLo, leftLo * rightHi, leftHi * rightLo, leftHi * rightHi];
          return (
            products.reduce((a, b) => a < b ? a : b),
            products.reduce((a, b) => a > b ? a : b),
          );
        case TokenType.EQUAL:
        case TokenType.AMPERSAND:
        case TokenType.LESS:
        case TokenType.GREATER:
          return (leftLo, leftHi);
        default:
          return (min, max);
      }
    }
    if (expression is IfExpression) return _expressionRange(expression.value, min, max);
    return (min, max);
  }

  /// A rough cost estimate used to order the sides of an equality.
  ///
  /// The value is the size of the expression's variable cross product, capped
  /// so large products cannot overflow.
  int _expressionCost(Expression expression) {
    const cap = 100000000;
    if (expression is NumberExpression) return 1;
    if (expression is GeneratorExpression) return 1000;
    if (expression is VariableExpression) {
      return puzzle.getExpressable(expression.name).possibleValues?.length ?? 1000000;
    }
    if (expression is GridReferenceExpression) {
      final id = '${expression.gridId}.${expression.referenceId}';
      return puzzle.getExpressable(id).possibleValues?.length ?? 1000000;
    }
    if (expression is GroupingExpression) return _expressionCost(expression.expression);
    if (expression is UnaryExpression) return _expressionCost(expression.right);
    if (expression is MonadicExpression) return _expressionCost(expression.right);
    if (expression is BinaryExpression) {
      final left = _expressionCost(expression.left);
      final right = _expressionCost(expression.right);
      if (expression.operator.type == TokenType.EQUAL) {
        // Equality evaluates the cheaper side first and pins its variables.
        return left < right ? left : right;
      }
      if (expression.operator.type == TokenType.AMPERSAND) {
        return left > right ? left : right;
      }
      final cost = left * right;
      return cost > cap ? cap : cost;
    }
    if (expression is IfExpression) {
      final cost = _expressionCost(expression.value) * _expressionCost(expression.condition);
      return cost > cap ? cap : cost;
    }
    return 1000000;
  }

  /// A membership test for a generator operand of a `NOT`, when one is
  /// available without materialising the generator's value list.
  bool Function(int)? _generatorValues(GeneratorExpression expression, num max) {
    if (expression.name == 'result') {
      final known = knownResults;
      if (known == null) return null;
      final excluded = known.toSet();
      return excluded.contains;
    }
    final generator = _generatorRegistry.get(expression.name);
    if (generator is CachedGenerator) {
      generator.ensureExtended(max.floor());
      return generator.contains;
    }
    return null;
  }

  /// The maximum number of discrete targets a sum projection will consider.
  static const _maxProjectionTargets = 64;

  /// The maximum number of value combinations enumerated for one half of a
  /// sum projection.
  static const _maxProjectionCombinations = 2000000;

  /// Computes exact projections for a filter applied to a sum of variables.
  ///
  /// The generic evaluator enumerates the whole cross product. When the owner's
  /// domain is a small discrete target set (for example `A7` narrowed to its
  /// possible squares), the projections can be computed with a meet-in-the-
  /// middle over the operands instead.
  ///
  /// Returns null when the expression does not match the pattern or the work
  /// would be too large.
  ExpressionProjection? evaluateSumProjection(
    Expressable expressable, {
    required int min,
    required int max,
    Set<int>? previousResults,
  }) {
    if (expressable.expressionTrees.length != 1) return null;
    final expression = _unwrapGrouping(expressable.expressionTrees.first);
    if (expression is! MonadicExpression) return null;
    final functionName = expression.operator.lexeme;
    if (_monadicFunctionRegistry.getMaxOp(functionName) != MonadicMaxOp.same) return null;
    final function = _monadicFunctionRegistry.get(functionName);
    if (function == null) return null;

    final targets = previousResults;
    if (targets == null || targets.isEmpty || targets.length > _maxProjectionTargets) return null;

    final operands = _flattenPlus(expression.right);
    if (operands.length < 2) return null;

    final operandValues = <List<int>>[];
    final operandIds = <String?>[];
    var constantTotal = 0;
    for (final operand in operands) {
      final unwrapped = _unwrapGrouping(operand);
      if (unwrapped is NumberExpression) {
        final value = unwrapped.value.toInt();
        operandValues.add([value]);
        operandIds.add(null);
        constantTotal += value;
      } else if (unwrapped is VariableExpression) {
        final values = puzzle.getExpressable(unwrapped.name).possibleValues;
        if (values == null || values.isEmpty) return null;
        operandValues.add(values.toList());
        operandIds.add(unwrapped.name);
      } else if (unwrapped is GridReferenceExpression) {
        final id = '${unwrapped.gridId}.${unwrapped.referenceId}';
        final values = puzzle.getExpressable(id).possibleValues;
        if (values == null || values.isEmpty) return null;
        operandValues.add(values.toList());
        operandIds.add(id);
      } else {
        return null;
      }
    }

    // Keep only targets the filter accepts.
    final acceptedTargets = <int>{};
    for (final target in targets) {
      if (function([target], min: min, max: max).isNotEmpty) acceptedTargets.add(target);
    }
    if (acceptedTargets.isEmpty) return ExpressionProjection(const {}, const {});

    final variableIndices = <int>[
      for (var index = 0; index < operandIds.length; index++)
        if (operandIds[index] != null) index,
    ];
    if (variableIndices.isEmpty) return null;

    if (variableIndices.length == 1) {
      final index = variableIndices.single;
      final values = <int>{};
      final variableValues = <int>{};
      final domain = operandValues[index];
      for (final target in acceptedTargets) {
        final required = target - constantTotal;
        if (domain.contains(required)) {
          values.add(target);
          variableValues.add(required);
        }
      }
      return ExpressionProjection(values, {operandIds[index]!: variableValues});
    }

    final half = variableIndices.length ~/ 2;
    final firstIndices = variableIndices.sublist(0, half);
    final secondIndices = variableIndices.sublist(half);
    final first = _buildHalfSums(firstIndices, operandValues);
    final second = _buildHalfSums(secondIndices, operandValues);
    if (first == null || second == null) return null;

    final values = <int>{};
    final projections = <int, Set<int>>{
      for (final index in variableIndices) index: <int>{},
    };
    for (final entry in first.entries) {
      final firstSum = entry.key;
      for (final target in acceptedTargets) {
        final needed = target - constantTotal - firstSum;
        final other = second[needed];
        if (other == null) continue;
        values.add(target);
        for (var index = 0; index < firstIndices.length; index++) {
          projections[firstIndices[index]]!.addAll(entry.value[index]);
        }
        for (var index = 0; index < secondIndices.length; index++) {
          projections[secondIndices[index]]!.addAll(other[index]);
        }
      }
    }

    return ExpressionProjection(values, {
      for (final index in variableIndices) operandIds[index]!: projections[index]!,
    });
  }

  /// Flattens a chain of `+` nodes into its operands.
  static List<Expression> _flattenPlus(Expression expression) {
    final unwrapped = _unwrapGrouping(expression);
    if (unwrapped is BinaryExpression && unwrapped.operator.type == TokenType.PLUS) {
      return [..._flattenPlus(unwrapped.left), ..._flattenPlus(unwrapped.right)];
    }
    return [unwrapped];
  }

  /// Enumerates the sums of one half of a projection.
  ///
  /// Returns, for each sum, the values of each operand that participate in it.
  /// Returns null if the combination cap is exceeded.
  Map<int, List<Set<int>>>? _buildHalfSums(List<int> indices, List<List<int>> domains) {
    final result = <int, List<Set<int>>>{};
    final chosen = List.filled(indices.length, 0);
    var combinations = 0;
    var aborted = false;

    void recurse(int position, int sum) {
      if (aborted) return;
      if (position == indices.length) {
        combinations++;
        if (combinations > _maxProjectionCombinations) {
          aborted = true;
          return;
        }
        final projection = result.putIfAbsent(
          sum,
          () => List.generate(indices.length, (_) => <int>{}),
        );
        for (var index = 0; index < indices.length; index++) {
          projection[index].add(chosen[index]);
        }
        return;
      }
      for (final value in domains[indices[position]]) {
        chosen[position] = value;
        recurse(position + 1, sum + value);
        if (aborted) return;
      }
    }

    recurse(0, 0);
    return aborted ? null : result;
  }

  int? tooManyCombinations(List<String> unpinnedVariables) {
    // Heuristic: if more than 100000 combinations, consider it too many
    const maxCombinations = 1000000;
    int combinations = 1;
    for (var variable in unpinnedVariables) {
      var expressable = puzzle.getExpressable(variable);
      final possibleValues = expressable.possibleValues;
      if (possibleValues == null) {
        return 0; // No possible values means cannot evaluate yet
      }
      combinations *= possibleValues.length;
    }
    if (combinations > maxCombinations) {
      return combinations;
    }
    return null;
  }

  void ensureKnownResultSet(int min, int max, [Set<int>? previousResults]) {
    minResult ??= min;
    maxResult ??= max;
    if (previousResults != null && knownResults == null) {
      knownResults = previousResults.toList()..sort();
      if (knownResults!.isNotEmpty) {
        minResult = knownResults!.first;
        maxResult = knownResults!.last;
      }
    }
  }
}

List<EvaluationFinalResult> resultsIntersection(
    List<EvaluationFinalResult> results, List<EvaluationFinalResult> expressionResults) {
  final resultMap = <int, List<Map<String, int>>>{};
  var resultVariables = <int, List<String>>{};
  for (var r in results) {
    resultMap.putIfAbsent(r.value, () => <Map<String, int>>[]).add(r.variableValues);
    resultVariables.putIfAbsent(r.value, () => <String>[]).addAll(r.variableValues.keys);
  }
  final matchingResults = <int, List<EvaluationFinalResult>>{};
  for (var r in expressionResults) {
    if (resultMap.containsKey(r.value)) {
      var listVariables = resultVariables[r.value]!;
      var listVariableValues = resultMap[r.value]!;
      var matchVariables = listVariables.where((v) => r.variableValues.containsKey(v));
      if (matchVariables.isNotEmpty) {
        var match = r.variableValues.entries.every((e) =>
            !matchVariables.contains(e.key) ||
            listVariableValues.any((m) => m.containsKey(e.key) && m[e.key]! == e.value));
        if (!match) continue;
        matchVariables.every((v) => false);
      }
      matchingResults.putIfAbsent(r.value, () => []).add(r);
    }
  }
  final finalResults = <EvaluationFinalResult>[];
  final seen = <String>{};
  const maxMergedPairs = 1000;
  matchingResults.forEach((value, rightResults) {
    final leftResults = resultMap[value]!;
    if (leftResults.length * rightResults.length > maxMergedPairs) {
      for (final left in leftResults) {
        final resultKey = '$value:${left.entries.map((entry) => '${entry.key}=${entry.value}').join(',')}';
        if (seen.add(resultKey)) finalResults.add(EvaluationFinalResult(value, left));
      }
      for (final right in rightResults) {
        final resultKey =
            '$value:${right.variableValues.entries.map((entry) => '${entry.key}=${entry.value}').join(',')}';
        if (seen.add(resultKey)) finalResults.add(EvaluationFinalResult(value, right.variableValues));
      }
      return;
    }
    for (final right in rightResults) {
      for (final left in leftResults) {
        final variableValues = <String, int>{...left};
        var consistent = true;
        for (final entry in right.variableValues.entries) {
          final existingValue = variableValues[entry.key];
          if (existingValue != null && existingValue != entry.value) {
            consistent = false;
            break;
          }
          variableValues[entry.key] = entry.value;
        }
        if (!consistent) continue;
        final resultKey = '$value:${variableValues.entries.map((entry) => '${entry.key}=${entry.value}').join(',')}';
        if (seen.add(resultKey)) {
          finalResults.add(EvaluationFinalResult(value, variableValues));
        }
      }
    }
  });
  return finalResults;
}

bool _mapsEqual(Map<String, int> first, Map<String, int> second) {
  if (first.length != second.length) return false;
  return first.entries.every((entry) => second[entry.key] == entry.value);
}

class _EvaluationCandidate {
  final Map<String, int> variableValues;
  final int? selfValue;

  _EvaluationCandidate(this.variableValues, this.selfValue);

  @override
  bool operator ==(Object other) {
    return other is _EvaluationCandidate &&
        selfValue == other.selfValue &&
        _mapsEqual(variableValues, other.variableValues);
  }

  @override
  int get hashCode => Object.hash(
      selfValue, Object.hashAll(variableValues.entries.map((entry) => Object.hash(entry.key, entry.value))));
}

/// Exact projections for a filtered sum expression.
///
/// [values] are the sum values the filter accepts. [variables] maps each operand
/// id to the values that can participate in a valid combination.
class ExpressionProjection {
  final Set<int> values;
  final Map<String, Set<int>> variables;

  const ExpressionProjection(this.values, this.variables);
}

/// An error thrown when the evaluator encounters an error.
class EvaluatorException implements Exception {
  String? msg;
  EvaluatorException([this.msg]);
}

/// An error thrown when the evaluator encounters an expression that is too slow
class EvaluatorNotPossibleException implements Exception {
  String? msg;
  EvaluatorNotPossibleException([this.msg]);
}
