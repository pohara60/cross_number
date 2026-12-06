import 'package:crossnumber/src/expressions/evaluator.dart';
import 'package:crossnumber/src/models/cell.dart';
import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/evaluation_result.dart';
import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/models/expression_range.dart';
import 'package:crossnumber/src/models/ordering_constraint.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

import 'engine.dart';

/// Propagates one expressable's expression constraints.
///
/// This mirrors the legacy `Solver.solveExpression`: it evaluates the parsed
/// expression trees with the shared evaluator and narrows the owner and every
/// variable that appears in the expressions.
class ExpressionPropagationConstraint extends ScopedConstraint {
  final Expressable expressable;
  final Set<String> _scope;

  ExpressionPropagationConstraint(this.expressable) : _scope = {expressable.id, ...expressable.allVariables};

  @override
  Set<String> get scope => _scope;

  @override
  (bool consistent, bool updated) propagate(EngineProblem problem) {
    if (expressable.expressionTrees.isEmpty) return (true, false);
    return _propagate(problem, expressable);
  }

  static (bool consistent, bool updated) _propagate(EngineProblem problem, Expressable expressable) {
    final range = expressionRange(expressable);
    final solveMin = range.min;
    final solveMax = range.max;

    final evaluator = Evaluator(problem.puzzle)..wideLeftFallback = expressable.useLengthRange;

    // A filtered sum with a small discrete target can be projected exactly
    // without enumerating its cross product.
    final projection = evaluator.evaluateSumProjection(
      expressable,
      min: solveMin,
      max: solveMax,
      previousResults: expressable.possibleValues,
    );
    if (projection != null) {
      return _applyProjection(problem, expressable, projection);
    }

    List<EvaluationFinalResult> results;
    try {
      results = evaluator.evaluate(
        expressable,
        min: solveMin,
        max: solveMax,
        previousResults: expressable.possibleValues,
      );
    } on EvaluatorNotPossibleException {
      // Too many combinations: leave the domains untouched, as the legacy
      // engine does for an individual expression.
      return (true, false);
    }

    final newValues = results.map((result) => result.value).toSet();
    final currentValues = expressable.possibleValues;
    var updated = false;
    // Mirror the legacy update rule: only narrow when the new set is strictly
    // smaller. Equal-size replacements are ignored, which keeps the engines in
    // step on expressions that are evaluated from a partially known state.
    if (currentValues == null || newValues.length < currentValues.length) {
      updated = problem.domains.intersect(expressable, newValues);
    }
    if (expressable.possibleValues?.isEmpty ?? false) {
      return (false, updated);
    }

    // Only propagate variable values from results that are still possible for
    // the owner, matching the legacy solver.
    var usableResults = results;
    final ownerValues = expressable.possibleValues;
    if (ownerValues != null && newValues.length > ownerValues.length) {
      usableResults = results.where((result) => ownerValues.contains(result.value)).toList();
    }

    for (final variableName in expressable.allVariables) {
      final variable = problem.puzzle.getExpressable(variableName);
      final variableValues =
          usableResults.map((result) => result.variableValues[variableName]).whereType<int>().toSet();
      if (variableValues.isEmpty) continue;
      final currentValues = variable.possibleValues;
      if (currentValues == null || variableValues.length < currentValues.length) {
        updated = problem.domains.intersect(variable, variableValues) || updated;
      }
      if (variable.possibleValues?.isEmpty ?? false) {
        return (false, updated);
      }
    }

    return (true, updated);
  }

  static (bool consistent, bool updated) _applyProjection(
    EngineProblem problem,
    Expressable expressable,
    ExpressionProjection projection,
  ) {
    var updated = problem.domains.intersect(expressable, projection.values);
    if (expressable.possibleValues?.isEmpty ?? false) return (false, updated);

    for (final entry in projection.variables.entries) {
      final variable = problem.puzzle.getExpressable(entry.key);
      updated = problem.domains.intersect(variable, entry.value) || updated;
      if (variable.possibleValues?.isEmpty ?? false) return (false, updated);
    }
    return (true, updated);
  }
}

/// Propagates a set of expressables whose expressions share exactly the same
/// variables.
///
/// The legacy solver evaluates such a group jointly so that one variable
/// assignment has to work for every expressable in the group. Evaluating each
/// member independently loses that correlation.
class ExpressionGroupConstraint extends ScopedConstraint {
  final List<Expressable> expressables;
  final Set<String> _scope;
  late final Set<String> _variables = expressables.expand((expressable) => expressable.allVariables).toSet();

  ExpressionGroupConstraint(this.expressables)
      : _scope = {
          ...expressables.map((expressable) => expressable.id),
          ...expressables.expand((expressable) => expressable.allVariables),
        };

  @override
  Set<String> get scope => _scope;

  /// Above this many variable combinations the joint solve is not worth its
  /// cost. The group falls back to propagating each member independently, which
  /// loses correlation but still prunes every member.
  static const _maxGroupCombinations = 200000;

  @override
  (bool consistent, bool updated) propagate(EngineProblem problem) {
    if (_combinationCount(problem) > _maxGroupCombinations) {
      return _propagateIndividually(problem);
    }

    final combinations = <Map<String, int>>[];
    try {
      final consistent = _solve(problem, expressables, const {}, combinations);
      if (!consistent) return (true, false);
    } on EvaluatorNotPossibleException {
      // Too many combinations to evaluate with the current domains. The legacy
      // solver stops propagation here and falls back to search. Leaving the
      // group untouched lets the scoped engine continue with other constraints
      // and retry once the group's inputs change.
      return _propagateIndividually(problem);
    }

    if (combinations.isEmpty) return (true, false);

    var updated = false;
    for (final expressable in expressables) {
      final values = combinations.map((combination) => combination[expressable.id]).whereType<int>().toSet();
      if (values.isEmpty) continue;
      final currentValues = expressable.possibleValues;
      if (currentValues == null || values.length < currentValues.length) {
        updated = problem.domains.intersect(expressable, values) || updated;
      }
      if (expressable.possibleValues?.isEmpty ?? false) {
        return (false, updated);
      }
    }

    for (final variableName in _variables) {
      final variable = problem.puzzle.getExpressable(variableName);
      final values = combinations.map((combination) => combination[variableName]).whereType<int>().toSet();
      if (values.isEmpty) continue;
      final currentValues = variable.possibleValues;
      if (currentValues == null || values.length < currentValues.length) {
        updated = problem.domains.intersect(variable, values) || updated;
      }
      if (variable.possibleValues?.isEmpty ?? false) {
        return (false, updated);
      }
    }

    return (true, updated);
  }

  /// The size of the variable cross product, capped once it exceeds the limit.
  int _combinationCount(EngineProblem problem) {
    var count = 1;
    for (final name in _variables) {
      final values = problem.domains.lookup(name).possibleValues;
      if (values == null) return _maxGroupCombinations + 1;
      if (values.isEmpty) return _maxGroupCombinations + 1;
      count *= values.length;
      if (count > _maxGroupCombinations) return count;
    }
    return count;
  }

  /// Propagates each member on its own when the joint solve is too large.
  (bool consistent, bool updated) _propagateIndividually(EngineProblem problem) {
    var updated = false;
    for (final expressable in expressables) {
      final (consistent, memberUpdated) = ExpressionPropagationConstraint._propagate(problem, expressable);
      if (!consistent) return (false, true);
      updated = updated || memberUpdated;
    }
    return (true, updated);
  }

  bool _solve(
    EngineProblem problem,
    List<Expressable> remaining,
    Map<String, int> pinnedVariables,
    List<Map<String, int>> combinations,
  ) {
    if (remaining.isEmpty) {
      combinations.add(Map<String, int>.from(pinnedVariables));
      return true;
    }

    final expressable = remaining.first;
    final rest = remaining.sublist(1);
    var evaluator = Evaluator(problem.puzzle);
    if (pinnedVariables.isNotEmpty) {
      evaluator = evaluator.copyWith(pinnedVariables: pinnedVariables);
    }

    final range = expressionRange(expressable);
    evaluator.wideLeftFallback = expressable.useLengthRange;
    final results = evaluator.evaluate(
      expressable,
      min: range.min,
      max: range.max,
      previousResults: expressable.possibleValues,
    );

    var anyConsistent = false;
    for (final result in results) {
      if (expressable.possibleValues?.contains(result.value) ?? true) {
        final nextPinned = <String, int>{
          ...pinnedVariables,
          expressable.id: result.value,
          ...result.variableValues,
        };
        if (_solve(problem, rest, nextPinned, combinations)) {
          anyConsistent = true;
        }
      }
    }
    return anyConsistent;
  }
}

/// Narrows [clue] and [entry] so that every remaining clue value maps to a
/// remaining entry value.
///
/// A `null` [mappingFunction] means the clue value is the entry value.
(bool consistent, bool updated) applyClueEntryMapping(
  EngineProblem problem,
  Clue clue,
  Entry entry,
  MappingFunction? mappingFunction,
) {
  final clueValues = clue.possibleValues;
  if (clueValues == null) return (true, false);

  final mappedClueValues = mappingFunction == null ? clueValues : clueValues.map(mappingFunction).toSet();

  var updated = false;
  final entryValues = entry.possibleValues;
  if (entryValues == null) {
    // The entry is not constrained yet. Initialise it from the clue, keeping
    // only values with the entry's digit length.
    final allowed = mappedClueValues.where((value) => value.toString().length == entry.length).toSet();
    if (allowed.isEmpty) return (false, false);
    updated = problem.domains.set(entry, allowed);
  } else {
    final allowed = mappedClueValues.where(entryValues.contains).toSet();
    if (allowed.isEmpty) return (false, false);
    updated = problem.domains.intersect(entry, allowed);
  }
  if (entry.possibleValues?.isEmpty ?? false) return (false, updated);

  final entryAllowed = entry.possibleValues!;
  final clueAllowed = mappingFunction == null
      ? clueValues.where(entryAllowed.contains).toSet()
      : clueValues.where((value) => entryAllowed.contains(mappingFunction(value))).toSet();
  if (clueAllowed.isEmpty) return (false, updated);

  updated = problem.domains.intersect(clue, clueAllowed) || updated;
  if (clue.possibleValues?.isEmpty ?? false) return (false, updated);

  return (true, updated);
}

/// Validates that a solved clue and entry agree under the mapping function.
bool checkClueEntryMapping(Clue clue, Entry entry, MappingFunction? mappingFunction) {
  final clueValues = clue.possibleValues;
  final entryValues = entry.possibleValues;
  if (clueValues == null || entryValues == null) return true;
  if (clueValues.length != 1 || entryValues.length != 1) return true;
  final mapped = mappingFunction == null ? clueValues.single : mappingFunction(clueValues.single);
  return mapped == entryValues.single;
}

/// Propagates the link between a clue and a statically mapped entry.
class ClueEntryConstraint extends ScopedConstraint {
  final Clue clue;
  final Entry entry;
  final MappingFunction? mappingFunction;
  final Set<String> _scope;

  ClueEntryConstraint(this.clue, this.entry, {this.mappingFunction}) : _scope = {clue.id, entry.id};

  @override
  Set<String> get scope => _scope;

  @override
  (bool consistent, bool updated) propagate(EngineProblem problem) =>
      applyClueEntryMapping(problem, clue, entry, mappingFunction);

  @override
  bool check(EngineProblem problem) => checkClueEntryMapping(clue, entry, mappingFunction);
}

/// Propagates a clue-to-entry link that is decided during the mapping search.
///
/// The constraint is inert unless [clue] is currently mapped to [entry]. The
/// mapping solver installs one for every structurally compatible pair, so a
/// mapping chosen in one branch propagates in both directions for the whole
/// branch, including the inner value search.
class ConditionalClueEntryConstraint extends ScopedConstraint {
  final Clue clue;
  final Entry entry;
  final MappingFunction? mappingFunction;
  final Set<String> _scope;

  ConditionalClueEntryConstraint(this.clue, this.entry, this.mappingFunction) : _scope = {clue.id, entry.id};

  @override
  Set<String> get scope => _scope;

  bool get _isMapped => clue.entry?.id == entry.id;

  @override
  (bool consistent, bool updated) propagate(EngineProblem problem) {
    if (!_isMapped) return (true, false);
    return applyClueEntryMapping(problem, clue, entry, mappingFunction);
  }

  @override
  bool check(EngineProblem problem) {
    if (!_isMapped) return true;
    return checkClueEntryMapping(clue, entry, mappingFunction);
  }
}

/// Propagates the digit equality at one grid cell.
///
/// A cell can contain an across entry and a down or up entry. Every pair of
/// entries at the cell must agree on the digit at that cell.
class GridIntersectionConstraint extends ScopedConstraint {
  final List<({Entry entry, int index})> parts;
  final Set<String> _scope;

  GridIntersectionConstraint(this.parts)
      : assert(parts.length >= 2),
        _scope = {for (final part in parts) part.entry.id};

  @override
  Set<String> get scope => _scope;

  @override
  (bool consistent, bool updated) propagate(EngineProblem problem) {
    var updated = false;
    var changedInPass = true;
    while (changedInPass) {
      changedInPass = false;
      for (var i = 0; i < parts.length; i++) {
        for (var j = i + 1; j < parts.length; j++) {
          final left = parts[i];
          final right = parts[j];
          // Skip only when both entries are inactive. If either side has a
          // clue, an expression, or is being assigned by search, the other side
          // must still agree at this cell.
          if (_skip(left.entry) && _skip(right.entry)) continue;
          if (left.entry.possibleValues == null || right.entry.possibleValues == null) {
            continue;
          }

          final (leftConsistent, leftUpdated) = _prune(problem, left.entry, left.index, right.entry, right.index);
          if (!leftConsistent) return (false, true);
          if (leftUpdated) {
            updated = true;
            changedInPass = true;
          }

          final (rightConsistent, rightUpdated) = _prune(problem, right.entry, right.index, left.entry, left.index);
          if (!rightConsistent) return (false, true);
          if (rightUpdated) {
            updated = true;
            changedInPass = true;
          }
        }
      }
    }
    return (true, updated);
  }

  /// Validates that every pair of solved entries agrees at this cell.
  ///
  /// Unclued entries are skipped during propagation, so a leaf could otherwise
  /// accept entries that disagree at a shared digit.
  @override
  bool check(EngineProblem problem) {
    for (var i = 0; i < parts.length; i++) {
      for (var j = i + 1; j < parts.length; j++) {
        final left = parts[i];
        final right = parts[j];
        final leftValues = left.entry.possibleValues;
        final rightValues = right.entry.possibleValues;
        if (leftValues == null || rightValues == null) return false;
        if (leftValues.length != 1 || rightValues.length != 1) return false;
        if (_digitAt(leftValues.single, left.index) != _digitAt(rightValues.single, right.index)) {
          return false;
        }
      }
    }
    return true;
  }

  /// Keeps values of [target] whose digit is present in [other]'s domain.
  static (bool consistent, bool updated) _prune(
    EngineProblem problem,
    Entry target,
    int targetIndex,
    Entry other,
    int otherIndex,
  ) {
    final otherValues = other.possibleValues;
    if (otherValues == null) return (true, false);
    final otherDigits = <String>{
      for (final value in otherValues) _digitAt(value, otherIndex),
    };

    final targetValues = target.possibleValues;
    if (targetValues == null) return (true, false);
    final filtered = <int>{
      for (final value in targetValues)
        if (otherDigits.contains(_digitAt(value, targetIndex))) value,
    };
    final updated = problem.domains.set(target, filtered);
    return (filtered.isNotEmpty, updated);
  }

  static bool _skip(Entry entry) => entry.clueId == null && entry.expressionTrees.isEmpty && !entry.forcePropagation;

  static String _digitAt(int value, int index) {
    final text = value.toString();
    if (index < 0 || index >= text.length) return '';
    return text[index];
  }
}

/// Enforces all-different for one group of expressables.
///
/// It ports the legacy logic, including the "N expressables with N values"
/// rule and removal of already-solved values.
class AllDifferentConstraint extends ScopedConstraint {
  final List<Expressable> expressables;
  final String description;
  final Set<String> _scope;

  /// Domains above this size are left alone by the solved-values rule.
  /// Removing a couple of values from a wide domain is not worth copying the
  /// whole set on every propagation pass.
  static const _largeDomainThreshold = 64;

  AllDifferentConstraint(this.expressables, this.description)
      : _scope = {for (final expressable in expressables) expressable.id};

  @override
  Set<String> get scope => _scope;

  @override
  (bool consistent, bool updated) propagate(EngineProblem problem) {
    var updated = false;
    var changedInPass = true;
    while (changedInPass) {
      changedInPass = false;

      final unsolved = expressables.where((expressable) => expressable.isNotSolved).toList();

      // N expressables that share exactly N values consume those values.
      final consider = unsolved.where((expressable) => expressable.possibleValues!.length < 5);
      final valueGroups = <String, ({Set<int> values, List<Expressable> group})>{};
      for (final expressable in consider) {
        final values = expressable.possibleValues!;
        final key = (values.toList()..sort()).join(',');
        valueGroups.putIfAbsent(
          key,
          () => (values: values, group: <Expressable>[]),
        );
        valueGroups[key]!.group.add(expressable);
      }

      for (final entry in valueGroups.values) {
        final n = entry.values.length;
        if (n <= 1 || n != entry.group.length) continue;

        for (final expressable in unsolved) {
          if (entry.group.contains(expressable)) continue;
          if (!expressable.possibleValues!.any(entry.values.contains)) continue;
          final changed = problem.domains.removeAll(expressable, entry.values);
          if (changed) {
            updated = true;
            changedInPass = true;
          }
          if (expressable.possibleValues!.isEmpty) return (false, updated);
        }
      }

      // Solved values cannot appear anywhere else in the group.
      final solved = expressables.where((expressable) => expressable.isSolved).toList();
      if (solved.isNotEmpty) {
        final solvedValues = solved.map((expressable) => expressable.possibleValues!.single).toSet();
        if (solvedValues.length < solved.length) return (false, updated);

        for (final expressable in expressables) {
          if (!expressable.isNotSolved) continue;
          if (!expressable.possibleValues!.any(solvedValues.contains)) continue;
          // Removing a handful of values from a very large domain is not worth
          // copying the whole set during every propagation pass.
          if (expressable.possibleValues!.length > _largeDomainThreshold) continue;
          final changed = problem.domains.removeAll(expressable, solvedValues);
          if (changed) {
            updated = true;
            changedInPass = true;
          }
          if (expressable.possibleValues!.isEmpty) return (false, updated);
        }
      }
    }

    return (true, updated);
  }
}

/// Propagates an ordering constraint with forward and backward passes.
class OrderingPropagationConstraint extends ScopedConstraint {
  final List<Expressable> expressables;
  final Set<String> _scope;

  OrderingPropagationConstraint(this.expressables) : _scope = {for (final expressable in expressables) expressable.id};

  @override
  Set<String> get scope => _scope;

  @override
  (bool consistent, bool updated) propagate(EngineProblem problem) {
    var updated = false;
    var changedInPass = true;
    while (changedInPass) {
      changedInPass = false;

      // Forward pass: values must be strictly increasing.
      var previousMin = -1;
      for (final expressable in expressables) {
        final values = expressable.possibleValues;
        if (values == null || values.isEmpty) continue;
        final currentMin = values.reduce((a, b) => a < b ? a : b);
        if (previousMin >= 0 && currentMin <= previousMin) {
          final changed = problem.domains.retainWhere(expressable, (value) => value > previousMin);
          if (changed) {
            updated = true;
            changedInPass = true;
          }
          if (expressable.possibleValues!.isEmpty) return (false, updated);
        }
        previousMin = expressable.possibleValues!.reduce((a, b) => a < b ? a : b);
      }

      // Backward pass.
      var nextMax = 1000000;
      for (final expressable in expressables.reversed) {
        final values = expressable.possibleValues;
        if (values == null || values.isEmpty) continue;
        final currentMax = values.reduce((a, b) => a > b ? a : b);
        if (nextMax < 1000000 && currentMax >= nextMax) {
          final changed = problem.domains.retainWhere(expressable, (value) => value < nextMax);
          if (changed) {
            updated = true;
            changedInPass = true;
          }
          if (expressable.possibleValues!.isEmpty) return (false, updated);
        }
        nextMax = expressable.possibleValues!.reduce((a, b) => a > b ? a : b);
      }
    }
    return (true, updated);
  }
}

/// Adapts an existing [PuzzleConstraint] to the scoped constraint model.
///
/// Puzzle constraints receive the live [PuzzleDefinition] and may write
/// domains directly. The adapter snapshots the domains before each call and
/// records the differences on the trail.
class PuzzleConstraintAdapter extends ScopedConstraint {
  final PuzzleConstraint constraint;
  final Set<String>? _scope;

  PuzzleConstraintAdapter(this.constraint) : _scope = constraint.scope;

  @override
  Set<String>? get scope => _scope;

  @override
  void initialise(EngineProblem problem) {
    final ids = _ids(problem);
    final before = _snapshot(problem, ids);
    constraint.initialise(problem.puzzle, trace: problem.tracer.trace);
    _sync(problem, ids, before);
  }

  @override
  (bool consistent, bool updated) propagate(EngineProblem problem) {
    final ids = _ids(problem);
    final before = _snapshot(problem, ids);

    final (propagateConsistent, propagateUpdated) = constraint.propagate(problem.puzzle, trace: problem.tracer.trace);
    var changed = _sync(problem, ids, before);
    if (!propagateConsistent) return (false, changed);

    final beforeDistinct = _snapshot(problem, ids);
    final (distinctConsistent, distinctUpdated) =
        constraint.enforceDistinct(problem.puzzle, trace: problem.tracer.trace);
    changed = _sync(problem, ids, beforeDistinct) || changed;

    return (
      distinctConsistent && !_hasEmptyDomain(problem, ids),
      changed || propagateUpdated || distinctUpdated,
    );
  }

  @override
  bool check(EngineProblem problem) => constraint.checkSolution(problem.puzzle, trace: problem.tracer.trace);

  @override
  void onBacktrackingStart(EngineProblem problem) {
    final ids = _ids(problem);
    final before = _snapshot(problem, ids);
    constraint.onBacktrackingStart(problem.puzzle, trace: problem.tracer.trace);
    _sync(problem, ids, before);
  }

  Set<String> _ids(EngineProblem problem) => _scope ?? problem.domains.ids.toSet();

  Map<String, Set<int>?> _snapshot(EngineProblem problem, Set<String> ids) => {
        for (final id in ids) id: _snapshotDomain(problem.domains.lookup(id).possibleValues),
      };

  /// Domains above this size are stored by reference rather than copied.
  ///
  /// The puzzle constraints that mutate domains in place operate on small
  /// domains (the largest is the 900-value domain used by two-squares).
  /// Domains larger than this are consistently replaced with a new set, so the
  /// reference is enough to detect a change and the trail can copy the old set
  /// only when the domain actually changed. Copying every large domain on every
  /// propagation pass dominates the run time on puzzles with wide domains.
  static const _copyThreshold = 2000;

  static Set<int>? _snapshotDomain(Set<int>? values) {
    if (values == null) return null;
    if (values.length > _copyThreshold) return values;
    return Set<int>.from(values);
  }

  bool _sync(EngineProblem problem, Set<String> ids, Map<String, Set<int>?> before) {
    var changed = false;
    for (final id in ids) {
      final expressable = problem.domains.lookup(id);
      changed = problem.domains.sync(expressable, before[id]) || changed;
    }
    return changed;
  }

  bool _hasEmptyDomain(EngineProblem problem, Set<String> ids) {
    for (final id in ids) {
      if (problem.domains.lookup(id).possibleValues?.isEmpty ?? false) return true;
    }
    return false;
  }
}

Set<String> idsOf(Iterable<Expressable> expressables) => {for (final expressable in expressables) expressable.id};

/// Builds a [GridIntersectionConstraint] from a populated cell.
GridIntersectionConstraint? gridIntersectionForCell(Cell cell) {
  final parts = <({Entry entry, int index})>[
    if (cell.acrossEntry != null) (entry: cell.acrossEntry!, index: cell.acrossIndex),
    if (cell.downEntry != null) (entry: cell.downEntry!, index: cell.downIndex),
    if (cell.upEntry != null) (entry: cell.upEntry!, index: cell.upIndex),
  ];
  if (parts.length < 2) return null;
  return GridIntersectionConstraint(parts);
}

/// Builds the expressable list for an [OrderingConstraint].
List<Expressable> orderingExpressables(PuzzleDefinition puzzle, OrderingConstraint constraint) {
  if (constraint.allClues) return puzzle.clues.values.toList();
  if (constraint.allVariables) return puzzle.variables.values.toList();
  return constraint.ids!.map(puzzle.getExpressable).toList();
}
