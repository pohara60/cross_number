import 'package:crossnumber/src/expressions/evaluator.dart';
import 'package:crossnumber/src/models/cell.dart';
import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/evaluation_result.dart';
import 'package:crossnumber/src/models/expressable.dart';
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
    final solveMin = expressable.min ?? 1;
    final solveMax = expressable.max ?? 100000;

    final evaluator = Evaluator(problem.puzzle);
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

  @override
  (bool consistent, bool updated) propagate(EngineProblem problem) {
    final combinations = <Map<String, int>>[];
    try {
      final consistent = _solve(problem, expressables, const {}, combinations);
      if (!consistent) return (true, false);
    } on EvaluatorNotPossibleException {
      // Too many combinations to evaluate with the current domains. The legacy
      // solver stops propagation here and falls back to search. Leaving the
      // group untouched lets the scoped engine continue with other constraints
      // and retry once the group's inputs change.
      return (true, false);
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

    final results = evaluator.evaluate(
      expressable,
      min: expressable.min ?? 1,
      max: expressable.max ?? 99999,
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

/// Propagates the link between a clue and the entry it is mapped to.
class ClueEntryConstraint extends ScopedConstraint {
  final Clue clue;
  final Entry entry;
  final Set<String> _scope;

  ClueEntryConstraint(this.clue, this.entry) : _scope = {clue.id, entry.id};

  @override
  Set<String> get scope => _scope;

  @override
  (bool consistent, bool updated) propagate(EngineProblem problem) {
    final clueValues = clue.possibleValues;
    if (clueValues == null) return (true, false);

    var updated = problem.domains.intersect(entry, clueValues);
    if (entry.possibleValues?.isEmpty ?? false) return (false, updated);

    final entryValues = entry.possibleValues;
    if (entryValues == null) return (true, updated);

    updated = problem.domains.intersect(clue, entryValues) || updated;
    if (clue.possibleValues?.isEmpty ?? false) return (false, updated);

    return (true, updated);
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
          if (_skip(left.entry) || _skip(right.entry)) continue;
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

  void onBacktrackingStart(EngineProblem problem) {
    final ids = _ids(problem);
    final before = _snapshot(problem, ids);
    constraint.onBacktrackingStart(problem.puzzle, trace: problem.tracer.trace);
    _sync(problem, ids, before);
  }

  Set<String> _ids(EngineProblem problem) => _scope ?? problem.domains.ids.toSet();

  Map<String, Set<int>?> _snapshot(EngineProblem problem, Set<String> ids) => {
        for (final id in ids)
          id: problem.domains.lookup(id).possibleValues == null
              ? null
              : Set<int>.from(problem.domains.lookup(id).possibleValues!),
      };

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
