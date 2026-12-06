import 'dart:math';
import 'package:collection/collection.dart';
import 'package:crossnumber/src/models/evaluation_result.dart';
import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/models/expression_range.dart';
import 'package:crossnumber/src/models/expressable_group.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/utils/set.dart';
import 'package:crossnumber/src/models/entry.dart'; // Added for SolverState
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/solver_statistics.dart';
import 'package:crossnumber/src/solver_tracer.dart';
import 'package:crossnumber/src/solver_engine.dart';

import 'expressions/evaluator.dart';
import 'grouper.dart';

class SolverState {
  final Map<String, Set<int>?> cluePossibleValues;
  final Map<String, Set<int>?> entryPossibleValues;
  final Map<String, Set<int>> variablePossibleValues;

  SolverState(this.cluePossibleValues, this.entryPossibleValues, this.variablePossibleValues);

  SolverState copy() {
    return SolverState(
      cluePossibleValues.map((key, value) => MapEntry(key, value == null ? null : Set.from(value))),
      entryPossibleValues.map((key, value) => MapEntry(key, value == null ? null : Set.from(value))),
      variablePossibleValues.map((key, value) => MapEntry(key, Set.from(value))),
    );
  }
}

enum MappingStrategy {
  cluePriority,
  entryPriority,
  entryMrv,
}

/// The main solver for cross number puzzles.
///
/// The solver orchestrates the process of solving a puzzle by iteratively
/// applying constraints and propagating the results until a solution is found.
/// It can handle puzzles with both known and unknown mappings between clues
/// and entries.
class Solver {
  /// The puzzle definition to be solved.
  final PuzzleDefinition puzzle;

  /// Allow backtracking
  final bool allowBacktracking;

  /// Tracer for logging and debugging
  final SolverTracer tracer;

  /// Measurements from the most recent call to [solve].
  ///
  /// Statistics are additive; they do not affect the search.
  final SolverStatistics statistics = SolverStatistics();

  /// A flag to track if any updates were made in the last iteration of the solver.
  bool _updated = false;

  /// True when the user callback asked to stop the search.
  bool _stoppedByCallback = false;

  /// A map of variable names to the clues that depend on them.
  final Map<String, List<Clue>> _variableDependencies = {};

  /// Domains observed when each scoped puzzle constraint last ran.
  ///
  /// The map is cleared at the start of every propagation pass so that a
  /// constraint is always evaluated once after an assignment.
  final Map<PuzzleConstraint, Map<String, Set<int>?>> _scopeSnapshots = {};

  final bool useTransitiveGrouping;

  /// Creates a new solver for the given [puzzle].
  Solver(
    this.puzzle, {
    this.allowBacktracking = true,
    this.useTransitiveGrouping = false,
    SolverTracer? tracer,
    // Deprecated flags, use tracer instead
    bool traceSolve = false,
    bool traceBacktrace = false,
  }) : tracer = tracer ?? SolverTracer(traceSolve: traceSolve, traceBacktrace: traceBacktrace) {
    puzzle.solverEngine = SolverEngine.legacy;
    // Initialize clues with possible values based on entry length
    for (var clue in puzzle.clues.values) {
      final entry = puzzle.entries.values.firstWhereOrNull((e) => e.clueId == clue.id);
      if (entry != null) {
        if (entry.length <= 5) {
          clue.possibleValues = List<int>.generate(pow(10, entry.length).toInt() - pow(10, entry.length - 1).toInt(),
              (i) => i + pow(10, entry.length - 1).toInt()).toSet();
        }
      } else {
        // If no entry is found, leave it null to indicate uninitialised
      }
    }

    // Initialize variable dependencies
    for (var clue in puzzle.clues.values) {
      for (final constraint in clue.constraints) {
        if (constraint is ExpressionConstraint) {
          for (final varName in constraint.variables) {
            _variableDependencies.putIfAbsent(varName, () => []).add(clue);
          }
        }
      }
    }

    // Populate the grids
    for (var grid in puzzle.grids.values) {
      grid.populate(puzzle.entries);
    }

    // Enforce puzzle-specific distinct constraints
    for (var constraint in puzzle.puzzleConstraints) {
      constraint.initialise(puzzle, trace: this.tracer.trace);
    }
  }

  SolverState _saveState() {
    final clueValues = <String, Set<int>?>{};
    for (var clue in puzzle.clues.values) {
      clueValues[clue.id] = clue.possibleValues == null ? null : Set.from(clue.possibleValues!);
    }
    final entryValues = <String, Set<int>?>{};
    for (var entry in puzzle.entries.values) {
      entryValues[entry.id] = entry.possibleValues == null ? null : Set.from(entry.possibleValues!);
    }
    final variableValues = <String, Set<int>>{};
    for (var variable in puzzle.variables.values) {
      variableValues[variable.name] = Set.from(variable.possibleValues);
    }
    return SolverState(clueValues, entryValues, variableValues);
  }

  void _restoreState(SolverState state) {
    for (var clue in puzzle.clues.values) {
      var possibleValues = state.cluePossibleValues[clue.id];
      clue.possibleValues = possibleValues == null ? null : Set.from(possibleValues);
    }
    for (var entry in puzzle.entries.values) {
      var possibleValues = state.entryPossibleValues[entry.id];
      if (possibleValues == null) {
        entry.possibleValues = null;
      } else {
        entry.possibleValues = Set.from(possibleValues);
      }
    }
    for (var variable in puzzle.variables.values) {
      variable.possibleValues = Set.from(state.variablePossibleValues[variable.name]!);
    }
  }

  List<Expressable> _backtrackExpressables() {
    // Order expressables for backtracking
    final expressables = puzzle.allExpressables;
    final unsolved = expressables.where((expressable) => expressable.isNotSolved).toList();
    // Order with least possible values first
    unsolved.sort((a, b) => a.possibleValues == null
        ? 1
        : b.possibleValues == null
            ? -1
            : a.possibleValues!.length - b.possibleValues!.length);
    return unsolved;
  }

  int _backtrack(List<Expressable> expressables, expressableIndex, int solutionCount, [bool Function()? callback]) {
    if (_stoppedByCallback) return solutionCount;
    statistics.backtrackingNodes++;
    if (expressableIndex == expressables.length) {
      // Base case: All expressables assigned. Check if it's a valid solution.
      if (isSolutionValid()) {
        tracer.logBacktrace('Backtracking: Solution found!');
        solutionCount++;
        tracer.printSolution(puzzle);
        if (callback != null && !callback()) {
          _stoppedByCallback = true;
          tracer.logBacktrace('Backtracking: Callback returned false.');
          return solutionCount; // Stop if callback returns false
        }
      } else {
        tracer.logBacktrace('Backtracking: Not a valid solution.');
      }
      return solutionCount;
    }

    final currentExpressable = expressables.elementAt(expressableIndex);
    if (currentExpressable.possibleValues == null || currentExpressable.possibleValues!.isEmpty) {
      tracer.logBacktrace('Backtracking: Clue ${currentExpressable.id} has no possible values, backtracking.');
      return solutionCount; // No possible values, backtrack
    }

    final originalPossibleValues = Set<int>.from(currentExpressable.possibleValues!);
    tracer.logBacktrace(
        'Backtracking: Trying expressable ${currentExpressable.id} -> ${originalPossibleValues.length} ${originalPossibleValues.toShortString()}');

    for (final value in originalPossibleValues) {
      statistics.backtrackingValueAssignments++;
      tracer.logBacktrace('Backtracking: Trying value $value for expressable ${currentExpressable.id}');
      final savedState = _saveState(); // Save the current state before trying a value

      // Try assigning the value
      currentExpressable.possibleValues = {value};

      // Solve the expressable with this value, to update variables
      if (currentExpressable.expressionTrees.isNotEmpty) {
        var updatedVariables = <String>[];
        var originalCounts = <String, int?>{};
        solveExpression(currentExpressable, updatedVariables, originalCounts);
        if (tracer.traceBacktrace) {
          tracer.printUpdatedExpressables(puzzle, updatedVariables, originalCounts);
        }
      }

      // For clues update the associated entry's possible values
      if (currentExpressable is Clue) {
        final entry = puzzle.entries.values.firstWhereOrNull((e) => e.clueId == currentExpressable.id);
        if (entry != null) {
          entry.possibleValues = {value};
        }
      }

      bool forcedPropagation = false;
      if (currentExpressable is Entry) {
        // Force propagation of the entry's value
        if (!currentExpressable.forcePropagation) {
          currentExpressable.forcePropagation = true;
          forcedPropagation = true;
        }
      }
      var (consistent, updated) = _propagateConstraints(tracer.traceBacktrace); // Propagate the change
      if (currentExpressable is Entry && forcedPropagation == true) {
        currentExpressable.forcePropagation = false; // Reset the forcePropagation flag
      }
      tracer.logBacktrace('Backtracking: Propagation result: consistent=$consistent, updated=$updated');

      if (consistent) {
        tracer.logBacktrace('Backtracking: Propagation consistent. Recursing...');
        solutionCount = _backtrack(expressables, expressableIndex + 1, solutionCount, callback); // Recurse
      } else {
        tracer.logBacktrace('Backtracking: Propagation inconsistent. Backtracking...');
      }

      _restoreState(savedState); // Undo the assignment and restore state
      if (_stoppedByCallback) break;
    }
    return solutionCount;
  }

  bool isSolutionValid() {
    return puzzle.isSolutionValid();
  }

  /// Solves the puzzle.
  ///
  /// This method will delegate to the appropriate solving strategy based on
  /// whether the clue-to-entry mapping is known.
  ///
  /// When [strategy] is omitted, a bijection (equal clue and entry counts) uses
  /// the MRV mapping order and other puzzles use entry priority.
  ///
  /// [callback] is called once for every **validated** solution. Return `true`
  /// to keep searching or `false` to stop after the recorded solution.
  /// Validation belongs in [PuzzleConstraint.checkSolution]; the callback never
  /// sees an invalid leaf.
  void solve([bool Function()? callback, MappingStrategy? strategy]) {
    statistics.reset();
    _stoppedByCallback = false;
    final mappingStrategy = strategy ??
        (puzzle.clues.length == puzzle.entries.length ? MappingStrategy.entryMrv : MappingStrategy.entryPriority);
    final previousCheckAnswer = Expressable.checkAnswer;
    try {
      if (puzzle.mappingIsKnown) {
        _solveKnownMapping(callback, allowBacktracking);
      } else {
        _solveUnknownMapping(callback, mappingStrategy);
      }
    } finally {
      // Backtracking disables answer checking for speed. Restore the caller's
      // setting so a later puzzle in the same process still gets the fail-fast
      // assertion from setAnswers.
      Expressable.checkAnswer = previousCheckAnswer;
      statistics.completed = true;
    }
  }

  void _solveKnownMapping([bool Function()? callback, bool valueBacktracking = true]) {
    tracer.logSolve('Solving puzzle with known mapping...');
    final stopwatch = Stopwatch()..start();

    // Calculate groups once
    final List<List<Expressable>> expressableGroups;
    if (useTransitiveGrouping) {
      final grouper = TransitiveExpressableGrouper();
      expressableGroups = grouper.findGroups(puzzle, tracer.trace);
    } else {
      final clueGroups = puzzle.findExpressableGroups();
      if (tracer.trace) {
        tracer.logSolve('Found ${clueGroups.length} clue groups:');
        for (final group in clueGroups) {
          tracer.logSolve('  Group: ${group.expressables.join(', ')}');
        }
      }
      expressableGroups = clueGroups.map((g) => g.expressables.map((c) => puzzle.expressables[c]!).toList()).toList();
    }

    int iteration = 0;
    var consistent = true;
    var updated = false;
    do {
      iteration++;
      if (tracer.trace) tracer.logSolve('Iteration $iteration');
      _updated = false;

      // Solve groups
      for (var group in expressableGroups) {
        (consistent, updated) = solveExpressableGroup(group);
        if (!consistent) break;
        if (updated) _updated = true;
      }

      // Solve expressables not in groups
      if (tracer.trace) tracer.logSolve('  Solving expressables...');
      (consistent, updated) = _solveExpressables(expressableGroups);
      if (consistent) {
        if (updated) _updated = true;
        (consistent, updated) = _propagateConstraints(tracer.trace);
        if (consistent) {
          if (updated) _updated = true;
        }
      }
      if (!consistent) {
        // If propagation leads to inconsistency, this path is invalid.
        // In the context of _solveKnownMapping, this means the initial state
        // was inconsistent, or a previous step made it inconsistent.
        // Here, we just break the loop as no further progress can be made.
        _updated = false; // Stop iterating if inconsistent
      }
    } while (_updated);

    // If solution not exact, start backtracking
    stopwatch.stop();
    statistics.propagationTime = stopwatch.elapsed;
    statistics.propagationIterations = iteration;
    if (isSolutionValid()) {
      statistics.solutionsFound = 1;
      tracer.printPuzzle(puzzle);
      tracer.log('Solve time: ${stopwatch.elapsedMilliseconds}ms');
      if (callback != null && !callback()) {
        _stoppedByCallback = true;
        return;
      }
    } else if (!valueBacktracking) {
      tracer.printPuzzle(puzzle);
      tracer.log('Solve time: ${stopwatch.elapsedMilliseconds}ms');
      tracer.log('Solution not complete, backtracking disabled');
    } else {
      tracer.printPuzzle(puzzle);
      tracer.log('Solve time: ${stopwatch.elapsedMilliseconds}ms');
      tracer.log('Solution not complete, backtracking');

      // Disable answer checking during backtracking
      Expressable.checkAnswer = false;
      var originalTrace = tracer.trace;
      tracer.trace = tracer.traceBacktrace; // Use tracer.logBacktrace for backtracking
      stopwatch.reset();
      stopwatch.start();
      statistics.backtrackingUsed = true;
      var expressables = _backtrackExpressables();
      var solutionCount = _backtrack(expressables, 0, 0, callback);
      if (solutionCount == 0) {
        tracer.log("Backtracking: no solutions found.");
      } else {
        tracer.log("Backtracking: $solutionCount solutions found.");
      }
      stopwatch.stop();
      statistics.backtrackingTime = stopwatch.elapsed;
      statistics.solutionsFound = solutionCount;
      tracer.log('Backtracking time: ${stopwatch.elapsedMilliseconds}ms');
      tracer.trace = originalTrace;
    }
  }

  (bool consistent, bool updated) _solveExpressables(List<List<Expressable>>? groups) {
    var updated = false;
    final groupedExpressableIds = groups?.expand((g) => g.map((e) => e.id)).toSet() ?? <String>{};

    for (var expressable in puzzle.expressables.values) {
      if (groupedExpressableIds.contains(expressable.id)) {
        continue; // Skip expressables already in groups
      }
      final updatedVariables = <String>[];
      var originalCounts = <String, int?>{};
      var (consistent, changed) = solveExpression(expressable, updatedVariables, originalCounts);
      if (!consistent) {
        if (tracer.trace) {
          tracer.logSolve(
              '    Inconsistency: _solveExpressables detected inconsistency after solving expression for ${expressable.id}.');
        }
        return (false, true);
      }
      if (changed) {
        updated = true;
        if (tracer.trace) {
          tracer.printUpdatedExpressable(expressable, expressable.possibleValues?.length);
          tracer.printUpdatedExpressables(puzzle, updatedVariables, originalCounts);
        }
      }
    }
    return (true, updated);
  }

  (bool consistent, bool updated) solveExpression(
      Expressable expressable, List<String> updatedVariables, Map<String, int?> originalCounts) {
    var updated = false;

    // If no expression, then nothing to do
    if (expressable.expressionTrees.isEmpty) return (true, false);

    // If solved then do not re-evaluate
    // if (expressable.possibleValues != null &&
    //     expressable.possibleValues!.length == 1) {
    //   return (true, false);
    // }

    // If possibleValues is null, derive the range from the entry/clue length
    // instead of using a fixed 1..99999 window.
    final range = expressionRange(expressable);
    final solveMin = range.min;
    final solveMax = range.max;

    final evaluator = Evaluator(puzzle)..wideLeftFallback = expressable.useLengthRange;

    var results = <EvaluationFinalResult>[];
    try {
      results =
          evaluator.evaluate(expressable, min: solveMin, max: solveMax, previousResults: expressable.possibleValues);
    } on EvaluatorNotPossibleException catch (e) {
      if (tracer.trace) {
        tracer.logSolve('    Expression for ${expressable.id} could not be evaluated: ${e.msg}');
      }
      return (true, false);
    }

    final newPossibleValues = results.map((r) => r.value).toSet();
    var possibleValues = _updatePossibleValues(expressable.possibleValues, newPossibleValues);
    if (possibleValues.isEmpty) {
      if (tracer.trace) {
        tracer.logSolve('    Expression for ${expressable.id} has no possible values after evaluation');
      }
      return (false, false); // Inconsistency
    }
    if (expressable.possibleValues != possibleValues) {
      expressable.possibleValues = possibleValues;
      updated = true;
    }

    // Reduce results to only those that match the possible values
    if (possibleValues.length < newPossibleValues.length) {
      results = results.where((r) => expressable.possibleValues!.contains(r.value)).toList();
    }

    // Update variables
    if (_updateVariablesFromResults(expressable.allVariables, results, updated, updatedVariables, originalCounts)) {
      updated = true;
    }
    return (true, updated);
  }

  Set<int> _updatePossibleValues(Set<int>? possibleValues, Set<int> newPossibleValues) {
    if (possibleValues == null) {
      possibleValues = newPossibleValues;
    } else {
      final oldPossibleValuesLength = possibleValues.length;
      if (newPossibleValues.length < oldPossibleValuesLength) {
        possibleValues = possibleValues.intersection(newPossibleValues);
      }
    }
    return possibleValues;
  }

  bool _updateVariablesFromResults(List<String> variables, List<EvaluationFinalResult> results, bool updated,
      List<String> updatedVariables, Map<String, int?> originalCounts) {
    var variableValues = results.map((r) => r.variableValues).toList();
    return _updateVariables(variables, variableValues, updated, updatedVariables, originalCounts);
  }

  bool _updateVariables(List<String> variables, List<Map<String, int>> results, bool updated,
      List<String> updatedVariables, Map<String, int?> originalCounts) {
    for (var variableName in variables) {
      var expressable = puzzle.getExpressable(variableName);

      final newVariableValues =
          results.map((r) => r[variableName]).where((v) => v != null).map((v) => v as int).toSet();
      if (newVariableValues.isEmpty) continue;
      var originalCount = expressable.possibleValues?.length;
      var possibleValues = _updatePossibleValues(expressable.possibleValues, newVariableValues);
      if (expressable.possibleValues != possibleValues) {
        expressable.possibleValues = possibleValues;
        updated = true;
        updatedVariables.add(variableName);
        originalCounts[variableName] = originalCount;
      }
    }
    return updated;
  }

  (bool, bool) solveClueGroup(ExpressableGroup group) {
    var expressables = group.expressables.map((e) => puzzle.clues[e]!).toList();
    return solveExpressableGroup(expressables);
  }

  (bool, bool) solveExpressableGroup(List<Expressable> group) {
    if (tracer.trace) {
      tracer.logSolve('  Solving group with expressables: ${group.map((e) => e.id).join(', ')}');
    }

    var updated = false;
    final validCombinations = <Map<String, int>>[];
    try {
      var consistent = _solveExpressableGroup(group, {}, validCombinations);
      if (consistent && validCombinations.isNotEmpty) {
        // Update expressable values
        for (var expressable in group) {
          final newPossibleValues = validCombinations
              .map((combination) => combination[expressable.id])
              .where((value) => value != null)
              .map((v) => v as int)
              .toSet();
          if (newPossibleValues.isNotEmpty &&
              (expressable.possibleValues == null || newPossibleValues.length < expressable.possibleValues!.length)) {
            final originalCount = expressable.possibleValues?.length;
            expressable.possibleValues = newPossibleValues;
            updated = true;
            if (tracer.trace) {
              tracer.printUpdatedExpressable(expressable, originalCount);
            }
          }
        }

        // Update variables
        var variables = group.expand((e) => e.allVariables).toSet().toList();
        var updateVariables = <String>[];
        var originalCounts = <String, int?>{};
        if (_updateVariables(variables, validCombinations, updated, updateVariables, originalCounts)) {
          updated = true;
        }
        if (tracer.trace) {
          tracer.printUpdatedExpressables(puzzle, updateVariables, originalCounts);
        }
      }
      return (consistent, updated);
    } on EvaluatorNotPossibleException {
      // Message already printed where it occurred
      return (false, updated);
    }
  }

  bool _solveExpressableGroup(
      List<Expressable> expressables, Map<String, int> pinnedVariables, List<Map<String, int>> validCombinations) {
    if (expressables.isEmpty) {
      validCombinations.add(pinnedVariables);
      return true;
    }

    final expressable = expressables.first;
    final remainingExpressables = expressables.sublist(1);
    var evaluator = Evaluator(puzzle);
    if (pinnedVariables.isNotEmpty) {
      evaluator = evaluator.copyWith(pinnedVariables: pinnedVariables);
    }

    var results = <EvaluationFinalResult>[];
    try {
      final range = expressionRange(expressable);
      evaluator.wideLeftFallback = expressable.useLengthRange;
      results =
          evaluator.evaluate(expressable, min: range.min, max: range.max, previousResults: expressable.possibleValues);
    } on EvaluatorNotPossibleException catch (e) {
      if (tracer.trace) {
        tracer.logSolve('    Expression for ${expressable.id} could not be evaluated: ${e.msg}');
      }
      rethrow;
    }

    var anyConsistent = false;
    for (var result in results) {
      if (expressable.possibleValues?.contains(result.value) ?? true) {
        final newPinnedVariables = {...pinnedVariables, expressable.id: result.value, ...result.variableValues};
        var consistent = _solveExpressableGroup(remainingExpressables, newPinnedVariables, validCombinations);
        if (consistent) {
          anyConsistent = true;
        }
      }
    }
    return anyConsistent;
  }

  (bool consistent, bool updated) _enforceDistinctValues(bool trace) {
    bool changed = false;
    bool consistent = true;
    bool updated = false;

    var loopChanged = true;
    while (loopChanged) {
      loopChanged = false;

      // Enforce distinct clue values
      if (puzzle.distinctConstraint.allClues) {
        (consistent, updated) = _enforceDistinctValuesForExpressable(
          puzzle,
          puzzle.clues.values,
          trace,
        );
      }
      if (updated) loopChanged = changed = true;
      if (!consistent) {
        if (trace) {
          tracer.logSolve('    Inconsistency: _enforceDistinctValuesForExpressable (clues) returned inconsistent.');
        }
        return (false, changed);
      }

      // Enforce distinct variable values
      if (puzzle.distinctConstraint.allVariables) {
        (consistent, updated) = _enforceDistinctValuesForExpressable(
          puzzle,
          puzzle.variables.values,
          trace,
        );
      }
      if (updated) loopChanged = changed = true;
      if (!consistent) {
        if (trace) {
          tracer.logSolve('    Inconsistency: _enforceDistinctValuesForExpressable (variables) returned inconsistent.');
        }
        return (false, changed);
      }

      // Enforce distinct entry values - necessary when not mapped to clues
      if (puzzle.distinctConstraint.allEntries) {
        (consistent, updated) = _enforceDistinctValuesForExpressable(
          puzzle,
          puzzle.entries.values,
          trace,
        );
      }
      if (updated) loopChanged = changed = true;
      if (!consistent) {
        if (trace) {
          tracer.logSolve('    Inconsistency: _enforceDistinctValuesForExpressable (entries) returned inconsistent.');
        }
        return (false, changed);
      }

      // Enforce puzzle-specific distinct constraints
      for (var constraint in puzzle.puzzleConstraints) {
        var (consistent, updated) = constraint.enforceDistinct(puzzle, trace: trace);
        if (updated) loopChanged = changed = true;
        if (!consistent) {
          if (trace) {
            tracer.logSolve('    Inconsistency: Puzzle-specific distinct constraint returned inconsistent.');
          }
          return (false, changed);
        }
      }
    }

    return (true, changed);
  }

  (bool consistent, bool updated) _enforceDistinctValuesForExpressable(
      PuzzleDefinition puzzle, Iterable<Expressable> expressables, bool trace) {
    var updated = false;
    var consistent = true;

    // Find expressables with more than one possible value and less than 5
    final unsolved = expressables.where((expressable) => expressable.isNotSolved).toList();
    final consider = unsolved.where((expressable) => expressable.possibleValues!.length < 5);

    // Group unsolved expressables by their possible values
    final valueGroups = <String, Map<String, dynamic>>{};
    for (var expressable in consider) {
      final key = expressable.possibleValues!.toList()..sort();
      final keyString = key.join(',');
      valueGroups.putIfAbsent(
          keyString, () => {'values': expressable.possibleValues!, 'expressables': <Expressable>[]});
      valueGroups[keyString]!['expressables'].add(expressable);
    }

    // Look for groups of size N with N values
    for (var entry in valueGroups.entries) {
      final possibleValues = entry.value['values'] as Set<int>;
      final group = entry.value['expressables'] as List<Expressable>;
      final n = possibleValues.length;
      if (n > 1 && n == group.length) {
        // Found a group of N expressables with N values.
        // Remove these values from all other expressables.
        bool traced = false;
        for (var expressable in unsolved) {
          if (!group.contains(expressable)) {
            final originalCount = expressable.possibleValues!.length;
            if (expressable.possibleValues!.any((v) => possibleValues.contains(v))) {
              expressable.possibleValues =
                  expressable.possibleValues!.where((v) => !possibleValues.contains(v)).toSet();
              updated = true;
              if (trace) {
                if (!traced) {
                  traced = true;
                  print('    Found group of $n expressables (${group.map((e) => e.id).join(', ')}) with $n values');
                }
                tracer.printUpdatedExpressable(expressable, originalCount);
              }
              if (expressable.possibleValues!.isEmpty) {
                consistent = false;
                break;
              }
            }
          }
        }
      }
      if (!consistent) break;
    }

    // Original logic for solved expressables (N=1)
    final solvedExpressables = expressables.where((expressable) => expressable.isSolved).toList();
    if (solvedExpressables.isNotEmpty) {
      final solvedExpressableValues = solvedExpressables.map((clue) => clue.possibleValues!.single).toSet();
      if (solvedExpressableValues.length < solvedExpressables.length) {
        return (false, true); // Inconsistency
      }

      for (var expressable in expressables) {
        if (expressable.possibleValues == null) {
          continue; // Skip if expressable has no values yet
        }
        if (expressable.isNotSolved) {
          if (expressable.possibleValues!.any((v) => solvedExpressableValues.contains(v))) {
            final originalCount = expressable.possibleValues!.length;
            expressable.possibleValues =
                expressable.possibleValues!.where((v) => !solvedExpressableValues.contains(v)).toSet();
            updated = true;
            if (trace) {
              tracer.printUpdatedExpressable(expressable, originalCount);
            }
            if (expressable.possibleValues!.isEmpty) {
              consistent = false;
              break;
            }
          }
        }
      }
    }

    return (consistent, updated);
  }

  /// Returns true when a scoped constraint has already seen the current
  /// domains and can be skipped for this pass.
  bool _scopeUnchanged(PuzzleConstraint constraint) {
    final scope = constraint.scope;
    if (scope == null) {
      _scopeSnapshots.remove(constraint);
      return false;
    }
    final current = <String, Set<int>?>{};
    for (final id in scope) {
      final values = puzzle.getExpressable(id).possibleValues;
      current[id] = values == null ? null : Set<int>.from(values);
    }
    final previous = _scopeSnapshots[constraint];
    _scopeSnapshots[constraint] = current;
    if (previous == null || previous.length != current.length) return false;
    const setEquality = SetEquality<int>();
    for (final id in current.keys) {
      if (!setEquality.equals(previous[id], current[id])) return false;
    }
    return true;
  }

  (bool consistent, bool updated) _propagateConstraints(bool trace) {
    bool changed = false;
    bool localChanged;
    _scopeSnapshots.clear();
    do {
      localChanged = false;
      if (trace) print('  Propagating constraints...');

      // Enforce ordering constraints
      var (orderingConsistent, orderingUpdated) = _enforceOrderingConstraints(trace);
      if (!orderingConsistent) return (false, true);
      if (orderingUpdated) localChanged = true;

      // Propagate puzzle-specific constraints
      for (var constraint in puzzle.puzzleConstraints) {
        if (_scopeUnchanged(constraint)) {
          if (trace) {
            print('    Skipping ${constraint.runtimeType}: scope unchanged');
          }
          continue;
        }
        var (consistent, updated) = constraint.propagate(puzzle, trace: trace);
        if (!consistent) return (false, true);
        if (updated) {
          localChanged = true;
        }
      }

      // Propagate clue values to entries
      for (var entry in puzzle.entries.values) {
        if (entry.clueId != null) {
          final clue = puzzle.clues[entry.clueId!];
          if (clue != null) {
            if (clue.possibleValues == null) {
              continue; // Skip if clue has no values yet
            }
            final originalCount = clue.possibleValues!.length;
            entry.possibleValues ??= Set.from(clue.possibleValues!);
            entry.possibleValues = entry.possibleValues!.where((value) => clue.possibleValues!.contains(value)).toSet();
            if (entry.possibleValues!.length < originalCount) {
              localChanged = true;
              if (trace) {
                print(
                    '    Entry ${entry.id}: $originalCount -> ${entry.possibleValues!.length} ${entry.possibleValues!.toShortString()}');
              }
            }
            if (entry.possibleValues!.isEmpty) {
              if (trace) {
                print('    Inconsistency: Clue ${clue.id} leads to empty entry ${entry.id} possible values.');
              }
              return (false, true); // Inconsistency
            }
          }
        }
      }

      // Cache to avoid repeated toString calls
      final haveEntryValueStrings = <Entry, bool>{};
      final valueStrings = <int, String>{};
      String getValueString(Entry entry, int value) {
        if (!haveEntryValueStrings.containsKey(entry)) {
          haveEntryValueStrings[entry] = true;
          for (var v in entry.possibleValues ?? {}) {
            if (!valueStrings.containsKey(v)) {
              valueStrings[v] = v.toString();
            }
          }
        }
        return valueStrings[value]!;
      }

      // Enforce grid constraints
      for (var grid in puzzle.grids.values) {
        for (int r = 0; r < grid.rows; r++) {
          for (int c = 0; c < grid.cols; c++) {
            final cell = grid.cells[r][c];
            if (cell.acrossEntry != null && cell.downEntry != null) {
              final acrossEntry = cell.acrossEntry!;
              if (acrossEntry.skipGridPropagation || acrossEntry.possibleValues == null) continue;
              final downEntry = cell.downEntry!;
              if (downEntry.skipGridPropagation || downEntry.possibleValues == null) continue;
              // checkCellEntry(grid, acrossEntry);
              // checkCellEntry(grid, downEntry);
              final acrossDigitIndex = c - acrossEntry.col;
              final downDigitIndex = r - downEntry.row;

              bool crossChanged;
              do {
                crossChanged = false;
                final acrossValues = acrossEntry.possibleValues!;
                final downValues = downEntry.possibleValues!;

                final newAcrossValues = <int>{};
                for (final acrossValue in acrossValues) {
                  final acrossDigit = getValueString(acrossEntry, acrossValue)[acrossDigitIndex];
                  if (downValues
                      .any((downValue) => getValueString(downEntry, downValue)[downDigitIndex] == acrossDigit)) {
                    newAcrossValues.add(acrossValue);
                  }
                }

                if (newAcrossValues.length < acrossValues.length) {
                  acrossEntry.possibleValues = newAcrossValues;
                  if (acrossEntry.possibleValues!.isEmpty) {
                    if (trace) {
                      print(
                          '    Inconsistency: Grid constraint for acrossEntry ${acrossEntry.id} leads to empty possible values (across-down intersection).');
                    }
                    return (false, true); // Inconsistency
                  }
                  localChanged = true;
                  crossChanged = true;
                  if (trace) {
                    tracer.printUpdatedEntry(acrossEntry, acrossValues.length);
                  }
                }

                final newDownValues = <int>{};
                for (final downValue in downValues) {
                  final downDigit = getValueString(downEntry, downValue)[downDigitIndex];
                  if (acrossEntry.possibleValues!
                      .any((acrossValue) => getValueString(acrossEntry, acrossValue)[acrossDigitIndex] == downDigit)) {
                    newDownValues.add(downValue);
                  }
                }

                if (newDownValues.length < downValues.length) {
                  downEntry.possibleValues = newDownValues;
                  if (downEntry.possibleValues!.isEmpty) {
                    if (trace) {
                      print(
                          '    Inconsistency: Grid constraint for downEntry ${downEntry.id} leads to empty possible values (across-down intersection).');
                    }
                    return (false, true); // Inconsistency
                  }
                  localChanged = true;
                  crossChanged = true;
                  if (trace) {
                    tracer.printUpdatedEntry(downEntry, downValues.length);
                  }
                }
              } while (crossChanged);
            }
            if (cell.acrossEntry != null && cell.upEntry != null) {
              final acrossEntry = cell.acrossEntry!;
              if (acrossEntry.skipGridPropagation || acrossEntry.possibleValues == null) continue;
              final upEntry = cell.upEntry!;
              if (upEntry.skipGridPropagation || upEntry.possibleValues == null) continue;
              // checkCellEntry(grid, acrossEntry);
              // checkCellEntry(grid, upEntry);
              final acrossDigitIndex = c - acrossEntry.col;
              final upDigitIndex = upEntry.row - r;

              bool crossChanged;
              do {
                crossChanged = false;
                final acrossValues = acrossEntry.possibleValues!;
                final upValues = upEntry.possibleValues!;

                final newAcrossValues = <int>{};
                for (final acrossValue in acrossValues) {
                  final acrossDigit = getValueString(acrossEntry, acrossValue)[acrossDigitIndex];
                  if (upValues.any((upValue) => getValueString(upEntry, upValue)[upDigitIndex] == acrossDigit)) {
                    newAcrossValues.add(acrossValue);
                  }
                }

                if (newAcrossValues.length < acrossValues.length) {
                  acrossEntry.possibleValues = newAcrossValues;
                  if (acrossEntry.possibleValues!.isEmpty) {
                    return (false, true); // Inconsistency
                  }
                  localChanged = true;
                  crossChanged = true;
                  if (trace) {
                    tracer.printUpdatedEntry(acrossEntry, acrossValues.length);
                  }
                }

                final newUpValues = <int>{};
                for (final upValue in upValues) {
                  final upDigit = getValueString(upEntry, upValue)[upDigitIndex];
                  if (acrossEntry.possibleValues!
                      .any((acrossValue) => getValueString(acrossEntry, acrossValue)[acrossDigitIndex] == upDigit)) {
                    newUpValues.add(upValue);
                  }
                }

                if (newUpValues.length < upValues.length) {
                  upEntry.possibleValues = newUpValues;
                  if (upEntry.possibleValues!.isEmpty) {
                    return (false, true); // Inconsistency
                  }
                  localChanged = true;
                  crossChanged = true;
                  if (trace) {
                    tracer.printUpdatedEntry(upEntry, upValues.length);
                  }
                }
              } while (crossChanged);
            }
          }
        }
      }

      // Propagate entry values back to clues
      for (var entry in puzzle.entries.values) {
        if (entry.clueId != null) {
          final clue = puzzle.clues[entry.clueId!];
          if (clue != null) {
            if (clue.possibleValues == null || entry.possibleValues == null) {
              continue; // Skip if clue has no values yet
            }
            final originalSize = clue.possibleValues!.length;
            clue.possibleValues = clue.possibleValues!.where((value) => entry.possibleValues!.contains(value)).toSet();
            if (clue.possibleValues!.isEmpty) {
              if (trace) {
                print('    Inconsistency: Entry ${entry.id} leads to empty clue ${clue.id} possible values.');
              }
              return (false, true); // Inconsistency
            }
            if (clue.possibleValues!.length < originalSize) {
              localChanged = true;
              if (trace) {
                tracer.printUpdatedClue(clue, originalSize);
              }
            }
          }
        }
      }

      // Update variables from clue values
      // for (var clue in puzzle.clues.values) {
      //   if (clue.possibleValues == null) {
      //     continue; // Skip if clue has no values yet
      //   }
      //   if (clue.updateVariables(puzzle, trace: trace)) {
      //     localChanged = true;
      //   }
      //   if (clue.possibleValues!.isEmpty) {
      //     return (false, true); // Inconsistency after variable update
      //   }
      // }

      // Re-solve expressions
      var (consistent, changed) = _solveExpressables(null);
      if (changed) localChanged = true;
      if (!consistent) {
        if (trace) {
          print('    Inconsistency: _solveExpressables returned inconsistent after re-solve.');
        }
        return (false, true); // Inconsistency after re-solve
      }

      // Enforce distinct values
      var (distinctConsistent, distinctUpdated) = _enforceDistinctValues(trace);
      if (!distinctConsistent) return (false, true);
      if (distinctUpdated) localChanged = true;

      if (localChanged) changed = true;
    } while (localChanged);
    return (true, changed);
  }

  (bool consistent, bool updated) _enforceOrderingConstraints(bool trace) {
    var updated = false;
    for (var constraint in puzzle.orderingConstraints) {
      var expressables = <Expressable>[];
      if (constraint.allClues) {
        expressables = puzzle.clues.values.toList();
      } else if (constraint.allVariables) {
        expressables = puzzle.variables.values.toList();
      } else {
        expressables = constraint.ids!.map((id) => puzzle.getExpressable(id)).toList();
      }

      var oldCounts = {for (var e in expressables) e.id: e.possibleValues?.length};

      bool changedInPass;
      do {
        changedInPass = false;

        // Forward pass
        var prevMin = -1;
        for (var expressable in expressables) {
          if (expressable.possibleValues == null || expressable.possibleValues!.isEmpty) {
            continue;
          }
          var currentMin = expressable.possibleValues!.reduce(min);
          if (prevMin >= 0 && currentMin <= prevMin) {
            final originalLength = expressable.possibleValues!.length;
            expressable.possibleValues = expressable.possibleValues!.where((v) => v > prevMin).toSet();
            if (expressable.possibleValues!.isEmpty) {
              if (trace) {
                print(
                    '    Inconsistency: Ordering constraint for ${expressable.id} leads to empty possible values (forward pass).');
              }
              return (false, true);
            }
            if (expressable.possibleValues!.length < originalLength) {
              updated = true;
              changedInPass = true;
            }
          }
          if (expressable.possibleValues!.isEmpty) {
            if (trace) {
              print(
                  '    Inconsistency: Ordering constraint for ${expressable.id} leads to empty possible values (forward pass, after min check).');
            }
            return (false, true);
          }
          prevMin = expressable.possibleValues!.reduce(min);
        }

        // Backward pass
        var nextMax = 1000000; // Arbitrarily large
        for (var expressable in expressables.reversed) {
          if (expressable.possibleValues == null || expressable.possibleValues!.isEmpty) {
            continue;
          }
          var currentMax = expressable.possibleValues!.reduce(max);
          if (nextMax < 1000000 && currentMax >= nextMax) {
            final originalLength = expressable.possibleValues!.length;
            expressable.possibleValues = expressable.possibleValues!.where((v) => v < nextMax).toSet();
            if (expressable.possibleValues!.isEmpty) {
              if (trace) {
                print(
                    '    Inconsistency: Ordering constraint for ${expressable.id} leads to empty possible values (backward pass).');
              }
              return (false, true);
            }
            if (expressable.possibleValues!.length < originalLength) {
              updated = true;
              changedInPass = true;
            }
          }
          if (expressable.possibleValues!.isEmpty) {
            if (trace) {
              print(
                  '    Inconsistency: Ordering constraint for ${expressable.id} leads to empty possible values (backward pass, after max check).');
            }
            return (false, true);
          }
          nextMax = expressable.possibleValues!.reduce(max);
        }
      } while (changedInPass);

      if (updated && trace) {
        for (var expressable in expressables) {
          var oldLength = oldCounts[expressable.id];
          if (oldLength != null &&
              expressable.possibleValues != null &&
              expressable.possibleValues!.length < oldLength) {
            tracer.printUpdatedExpressable(expressable, oldLength);
          }
        }
      }
    }
    return (true, updated);
  }

  void _solveUnknownMapping([bool Function()? callback, MappingStrategy strategy = MappingStrategy.cluePriority]) {
    tracer.logSolve('Solving puzzle with unknown mapping...');

    // First, solve as much as possible without any mappings
    _solveKnownMapping(callback, false);
    if (_stoppedByCallback) return;

    // Get unmapped clues and available entries
    final unmappedClues = puzzle.clues.values.where((c) => c.entry == null).toList();
    final availableEntries = puzzle.entries.values.where((e) => e.clueId == null).toList();

    tracer.logBacktrace('Backtracking mappings: ${unmappedClues.length} clues, ${availableEntries.length} entries');

    // Start backtracking to find a valid mapping
    Expressable.checkAnswer = false;
    tracer.trace = tracer.traceBacktrace; // Use tracer.logBacktrace for backtracking
    var solutionCount = 0;
    final stopwatch = Stopwatch()..start();
    if (unmappedClues.isNotEmpty && availableEntries.isNotEmpty) {
      statistics.mappingBacktrackingUsed = true;
    }

    // Invoke any backtracking constraint logic
    var updated = false;
    for (var constraint in puzzle.puzzleConstraints) {
      constraint.onBacktrackingStart(puzzle, trace: tracer.traceBacktrace);
      updated = true;
    }
    if (updated) {
      var (consistent, _) = _propagateConstraints(tracer.traceBacktrace);
      if (!consistent) {
        print('Backtracking mappings:     onBacktrackingStart is ${consistent ? 'consistent' : 'inconsistent'}');
        return;
      }
    }
    switch (strategy) {
      case MappingStrategy.cluePriority:
        Map<Clue, List<Entry>> cluePossibleEntries = puzzle.getPossibleEntriesForClues(unmappedClues, availableEntries);
        final unmappedCluesSorted = cluePossibleEntries.keys.toList();
        solutionCount = _solveWithBacktrackingByClue(
            unmappedCluesSorted, availableEntries, cluePossibleEntries, solutionCount, callback);
        break;
      case MappingStrategy.entryPriority:
        final entryGroups = _groupEntriesByIntersection(availableEntries);
        Map<Entry, List<Clue>> entryPossibleClues = puzzle.getPossibleCluesForEntries(unmappedClues, availableEntries);
        solutionCount = _solveWithBacktrackingByEntry(
            entryGroups, 0, 0, unmappedClues, entryPossibleClues, solutionCount, callback);
        break;
      case MappingStrategy.entryMrv:
        Map<Entry, List<Clue>> entryPossibleClues = puzzle.getPossibleCluesForEntries(unmappedClues, availableEntries);
        solutionCount = _solveWithBacktrackingByEntryMrv(
            availableEntries, unmappedClues, entryPossibleClues, solutionCount, callback);
        break;
    }

    stopwatch.stop();
    statistics.mappingBacktrackingTime = stopwatch.elapsed;
    statistics.mappingSolutionsFound = solutionCount;
    print('Backtracking time: ${stopwatch.elapsedMilliseconds}ms');
    if (solutionCount > 0) {
      print('Backtracking mappings: $solutionCount solution(s) found!');
    } else {
      tracer.logBacktrace('Backtracking mappings: No solution found.');
    }
  }

  List<List<Entry>> _groupEntriesByIntersection(List<Entry> entries) {
    final adj = <Entry, List<Entry>>{};
    for (var e1 in entries) {
      adj[e1] = [];
      for (var e2 in entries) {
        if (e1 != e2 && e1.intersects(e2)) {
          adj[e1]!.add(e2);
        }
      }
    }

    final groups = <List<Entry>>[];
    final visited = <Entry>{};

    void findGroup(Entry entry, List<Entry> currentGroup) {
      visited.add(entry);
      currentGroup.add(entry);
      if (adj[entry] == null) return; // No neighbors, unlikely!
      var neighbors = adj[entry]!;
      for (var neighbour in neighbors) {
        if (!visited.contains(neighbour)) {
          // Do not follow links to entries with only one other intersection
          var neighbourNeighbors = adj[neighbour]!.where((n) => n != entry).toList();
          var neighbourNeighboursNeighbours = neighbourNeighbors.expand((e) => adj[e]!).toList();
          var overlap = neighbourNeighboursNeighbours.firstWhereOrNull((n) => n != neighbour && neighbors.contains(n));
          if (overlap == null) {
            continue;
          }
          // Skip entries with 2 or fewer intersections to avoid chains
          if (adj[neighbour]!.length <= 2) continue;
          findGroup(neighbour, currentGroup);
        }
      }
    }

    for (var entry in entries) {
      if (!visited.contains(entry)) {
        final newGroup = <Entry>[];
        findGroup(entry, newGroup);
        groups.add(newGroup);
      }
    }

    // Sort groups by size descending
    groups.sort((a, b) => b.length.compareTo(a.length));
    return groups;
  }

  /// Legacy MRV mapping search.
  ///
  /// Picks the unmapped entry with the fewest compatible clue values, using the
  /// current grid digit domains. This mirrors SolverV2's `entryMrv` strategy and
  /// keeps the legacy engine usable on jigsaw-style puzzles such as `splits`.
  int _solveWithBacktrackingByEntryMrv(
    List<Entry> entries,
    List<Clue> availableClues,
    Map<Entry, List<Clue>> entryPossibleClues,
    int solutionCount,
    bool Function()? callback,
  ) {
    if (_stoppedByCallback) return solutionCount;
    statistics.mappingBacktrackingNodes++;
    final unmappedEntries = entries.where((entry) => entry.clueId == null).toList();
    if (unmappedEntries.isEmpty || availableClues.isEmpty) {
      if (isSolutionValid()) {
        tracer.logBacktrace('Backtracking: Solution found!');
        solutionCount++;
        tracer.printSolution(puzzle);
        print(
            'Clue mapping: ${puzzle.clues.values.where((clue) => clue.entry != null).map((clue) => '${clue.id}->${clue.entry!.id}').join(', ')}');
        if (callback != null && !callback()) {
          _stoppedByCallback = true;
          tracer.logBacktrace('Backtracking: Callback returned false.');
          return solutionCount;
        }
      } else {
        // The mapping is complete but some entries (for example huge-domain
        // clues) still need values. Solve them with the known-mapping engine.
        _solveKnownMapping(() {
          solutionCount++;
          return callback?.call() ?? true;
        }, true);
      }
      return solutionCount;
    }

    Entry? chosenEntry;
    List<Clue>? chosenClues;
    var chosenOptions = 0;
    var chosenDegree = 0;

    for (final entry in unmappedEntries) {
      final candidates = <Clue>[];
      var options = 0;
      for (final clue in entryPossibleClues[entry] ?? const <Clue>[]) {
        if (!availableClues.contains(clue)) continue;
        final values = _legacyCompatibleValues(clue, entry);
        if (values == null) {
          candidates.add(clue);
          options += 1 << 20;
          continue;
        }
        if (values.isEmpty) continue;
        candidates.add(clue);
        options += values.length;
      }
      if (candidates.isEmpty) return solutionCount;
      final degree = entries.where((other) => other != entry && entry.intersects(other)).length;
      final better = chosenEntry == null ||
          options < chosenOptions ||
          (options == chosenOptions && degree > chosenDegree) ||
          (options == chosenOptions && degree == chosenDegree && entry.id.compareTo(chosenEntry.id) < 0);
      if (better) {
        chosenEntry = entry;
        chosenClues = candidates;
        chosenOptions = options;
        chosenDegree = degree;
      }
    }

    final entry = chosenEntry!;
    for (final clue in chosenClues!) {
      final clueValues = clue.possibleValues;
      if (clueValues == null || clueValues.isEmpty) continue;

      entry.clueId = clue.id;
      clue.entry = entry;
      try {
        if (clueValues.length > _legacyStructuralThreshold) {
          // Narrow a huge domain structurally and let the value search decide.
          final mappedValues = clueValues
              .map((value) => puzzle.mappingFunction == null ? value : puzzle.mappingFunction!(value))
              .where((value) => value.toString().length == entry.length)
              .where((value) => entry.possibleValues == null || entry.possibleValues!.contains(value))
              .toSet();
          if (mappedValues.isEmpty) continue;
          final previousClueValues = clue.possibleValues;
          final previousEntryValues = entry.possibleValues;
          clue.possibleValues = Set.from(clueValues);
          entry.possibleValues = mappedValues;
          try {
            solutionCount = _solveWithBacktrackingByEntryMrv(
              entries,
              availableClues.where((candidate) => candidate != clue).toList(),
              entryPossibleClues,
              solutionCount,
              callback,
            );
          } finally {
            clue.possibleValues = previousClueValues;
            entry.possibleValues = previousEntryValues;
          }
          if (_stoppedByCallback) break;
        } else {
          for (final value in clueValues) {
            final entryValue = puzzle.mappingFunction == null ? value : puzzle.mappingFunction!(value);
            if (entryValue.toString().length != entry.length) continue;
            if (entry.possibleValues != null && !entry.possibleValues!.contains(entryValue)) continue;
            if (!_legacyValueCompatible(entry, entryValue)) continue;

            final previousClueValues = clue.possibleValues;
            final previousEntryValues = entry.possibleValues;
            clue.possibleValues = {value};
            entry.possibleValues = {entryValue};
            try {
              solutionCount = _solveWithBacktrackingByEntryMrv(
                entries,
                availableClues.where((candidate) => candidate != clue).toList(),
                entryPossibleClues,
                solutionCount,
                callback,
              );
            } finally {
              clue.possibleValues = previousClueValues;
              entry.possibleValues = previousEntryValues;
            }
            if (_stoppedByCallback) break;
          }
        }
      } finally {
        entry.clueId = null;
        clue.entry = null;
      }
      if (_stoppedByCallback) break;
    }

    return solutionCount;
  }

  static const _legacyStructuralThreshold = 64;

  /// Compatible clue values for [entry]. Null means the clue domain is huge and
  /// should be narrowed structurally.
  List<int>? _legacyCompatibleValues(Clue clue, Entry entry) {
    final values = clue.possibleValues;
    if (values == null) return const [];
    if (values.length > _legacyStructuralThreshold) return null;
    final result = <int>[];
    for (final value in values) {
      final entryValue = puzzle.mappingFunction == null ? value : puzzle.mappingFunction!(value);
      if (entryValue.toString().length != entry.length) continue;
      if (entry.possibleValues != null && !entry.possibleValues!.contains(entryValue)) continue;
      if (!_legacyValueCompatible(entry, entryValue)) continue;
      result.add(value);
    }
    return result;
  }

  /// Cheap digit-domain forward check against every intersecting entry.
  bool _legacyValueCompatible(Entry entry, int value) {
    final grid = _legacyGridFor(entry);
    if (grid == null) return true;
    final text = value.toString();
    for (var index = 0; index < entry.length && index < text.length; index++) {
      final digit = text.codeUnitAt(index) - 48;
      final (row, col) = _legacyCellOf(entry, index);
      if (row < 0 || row >= grid.rows || col < 0 || col >= grid.cols) continue;
      final cell = grid.cells[row][col];
      final Entry? other;
      final int otherIndex;
      switch (entry.orientation) {
        case EntryOrientation.across:
          other = cell.downEntry ?? cell.upEntry;
          otherIndex = cell.downEntry != null ? cell.downIndex : cell.upIndex;
        case EntryOrientation.down:
        case EntryOrientation.up:
          other = cell.acrossEntry;
          otherIndex = cell.acrossIndex;
      }
      if (other == null || other.id == entry.id) continue;
      final otherValues = other.possibleValues;
      if (otherValues == null || otherValues.isEmpty) continue;
      final compatible = otherValues.any((otherValue) {
        final otherText = otherValue.toString();
        return otherIndex >= 0 && otherIndex < otherText.length && otherText.codeUnitAt(otherIndex) - 48 == digit;
      });
      if (!compatible) return false;
    }
    return true;
  }

  static (int, int) _legacyCellOf(Entry entry, int index) {
    return switch (entry.orientation) {
      EntryOrientation.across => (entry.row, entry.col + index),
      EntryOrientation.down => (entry.row + index, entry.col),
      EntryOrientation.up => (entry.row - index, entry.col),
    };
  }

  Grid? _legacyGridFor(Entry entry) {
    for (final grid in puzzle.grids.values) {
      if (entry.row < 0 || entry.row >= grid.rows || entry.col < 0 || entry.col >= grid.cols) continue;
      final cell = grid.cells[entry.row][entry.col];
      final resident = switch (entry.orientation) {
        EntryOrientation.across => cell.acrossEntry,
        EntryOrientation.down => cell.downEntry,
        EntryOrientation.up => cell.upEntry,
      };
      if (resident?.id == entry.id) return grid;
    }
    return null;
  }

  int _solveWithBacktrackingByEntry(
    List<List<Entry>> entryGroups,
    int groupIndex,
    int entryIndex,
    List<Clue> availableClues,
    Map<Entry, List<Clue>> entryPossibleClues,
    int solutionCount,
    bool Function()? callback,
  ) {
    if (_stoppedByCallback) return solutionCount;
    statistics.mappingBacktrackingNodes++;
    if (groupIndex == entryGroups.length) {
      // Base case: All entries have been mapped
      if (isSolutionValid()) {
        tracer.logBacktrace('Backtracking: Solution found!');
        solutionCount++;
        tracer.printSolution(puzzle);
        print(
            'Clue mapping: ${puzzle.clues.values.where((c) => c.entry != null).map((clue) => '${clue.id}->${clue.entry!.id}').join(', ')}');
        if (callback != null && !callback()) {
          _stoppedByCallback = true;
          tracer.logBacktrace('Backtracking: Callback returned false.');
          return solutionCount;
        }
      } else {
        tracer.logBacktrace('Backtracking: Not a valid solution.');
      }
      return solutionCount;
    }

    final currentGroup = entryGroups[groupIndex];
    final currentEntry = currentGroup[entryIndex];

    if (entryPossibleClues[currentEntry] == null) {
      int nextEntryIndex = entryIndex + 1;
      int nextGroupIndex = groupIndex;
      if (nextEntryIndex == currentGroup.length) {
        nextGroupIndex++;
        nextEntryIndex = 0;
      }
      solutionCount = _solveWithBacktrackingByEntry(
          entryGroups, nextGroupIndex, nextEntryIndex, availableClues, entryPossibleClues, solutionCount, callback);
    } else {
      final matchingClues = entryPossibleClues[currentEntry]!.where((clue) => availableClues.contains(clue)).toList();

      tracer.logBacktrace(
          'Backtracking mappings: Trying to map entry ${currentEntry.id} to one of ${matchingClues.length} clues');

      for (final clue in matchingClues) {
        // Map entry to clue
        currentEntry.clueId = clue.id;
        clue.entry = currentEntry;

        // Reduce possible values
        // final intersection =
        //     clue.possibleValues!.intersection(currentEntry.possibleValues);
        // if (intersection.isEmpty) {
        //   currentEntry.clueId = null;
        //   clue.entry = null;
        //   continue;
        // }

        for (final value in clue.possibleValues!) {
          // Check if value is compatible with other set entries
          var entryValue = value;
          if (puzzle.mappingFunction != null) entryValue = puzzle.mappingFunction!(value);
          var consistent = currentEntry.possibleValues == null || currentEntry.possibleValues!.contains(entryValue);
          if (consistent) {
            consistent = puzzle.grids.values.first.isEntryValueCompatibleSolvedEntries(currentEntry, entryValue);
          }
          if (!consistent) {
            tracer.logBacktrace(
                'Backtracking mappings:   Value $value for clue ${clue.id} is not compatible with other entries');

            continue;
          }

          final savedState = _saveState();
          clue.possibleValues = {value};
          currentEntry.possibleValues = {entryValue};
          tracer.logBacktrace('Backtracking mappings:   Trying clue ${clue.id} value $value');

          // var (consistent, _) = _propagateConstraints(tracer.logBacktrace);
          // if (tracer.logBacktrace) {
          //   print(
          //       'Backtracking mappings:     Propagation is ${consistent ? 'consistent' : 'inconsistent'}');
          // }

          if (consistent) {
            final remainingClues = availableClues.where((c) => c != clue).toList();
            int nextEntryIndex = entryIndex + 1;
            int nextGroupIndex = groupIndex;
            if (nextEntryIndex == currentGroup.length) {
              nextGroupIndex++;
              nextEntryIndex = 0;
            }
            solutionCount = _solveWithBacktrackingByEntry(entryGroups, nextGroupIndex, nextEntryIndex, remainingClues,
                entryPossibleClues, solutionCount, callback);
          }

          // Backtrack values
          _restoreState(savedState);
          if (_stoppedByCallback) break;
        }

        // Backtrack mapping
        currentEntry.clueId = null;
        clue.entry = null;
        if (_stoppedByCallback) break;
      }
    }

    return solutionCount;
  }

  /// The recursive backtracking function for solving puzzles with unknown mappings.
  ///
  /// This function tries to map each clue to an available entry and then
  /// recursively calls itself to map the next clue. If a dead end is reached,
  /// it backtracks and tries a different mapping.
  int _solveWithBacktrackingByClue(
    List<Clue> unmappedClues,
    List<Entry> availableEntries,
    Map<Clue, List<Entry>> cluePossibleEntries,
    int solutionCount,
    bool Function()? callback,
  ) {
    if (_stoppedByCallback) return solutionCount;
    statistics.mappingBacktrackingNodes++;
    if (unmappedClues.isEmpty) {
      // Base case: All expressables assigned. Check if it's a valid solution.
      // All clues have been mapped, now try to solve the puzzle.
      // _solveKnownMapping(callback);
      if (isSolutionValid()) {
        tracer.logBacktrace('Backtracking: Solution found!');
        solutionCount++;
        tracer.printSolution(puzzle);
        // Print mapping
        print('Clue mapping: ${puzzle.clues.values.map((clue) => '${clue.id}->${clue.entry?.id}').join(', ')}');
        if (callback != null && !callback()) {
          _stoppedByCallback = true;
          tracer.logBacktrace('Backtracking: Callback returned false.');
          return solutionCount; // Stop if callback returns false
        }
      } else {
        tracer.logBacktrace('Backtracking: Not a valid solution.');
      }
      return solutionCount;
    }

    final currentClue = unmappedClues.first;
    final remainingClues = unmappedClues.sublist(1);

    final matchingEntries =
        cluePossibleEntries[currentClue]!.where((entry) => availableEntries.contains(entry)).toList();

    tracer.logBacktrace(
        'Backtracking mappings: Trying to map clue ${currentClue.id} to one of ${matchingEntries.length} entries');

    for (final entry in matchingEntries) {
      tracer.logBacktrace('Backtracking mappings:   Trying entry ${entry.id}');

      // final savedState = _saveState();

      // Try mapping the current clue to this entry
      entry.clueId = currentClue.id;
      currentClue.entry = entry;

      // Update clue's possible values based on entry length
      // if (currentClue.length == null) {
      //   final min = pow(10, entry.length - 1).toInt();
      //   final max = pow(10, entry.length).toInt() - 1;
      //   if (currentClue.possibleValues != null) {
      //     var originalCount = currentClue.possibleValues!.length;
      //     currentClue.possibleValues = currentClue.possibleValues!
      //         .where((v) => v >= min && v <= max)
      //         .toSet();
      //     if (tracer.logBacktrace) {
      //       print(
      //           'Backtracking mappings:     Clue ${currentClue.id} values reduced from $originalCount to ${currentClue.possibleValues!.length}');
      //     }
      //     if (currentClue.possibleValues!.isEmpty) {
      //       // This mapping is not possible, backtrack
      //       _restoreState(savedState);
      //       entry.clueId = null;
      //       currentClue.entry = null;
      //       continue;
      //     }
      //   }
      // }

      // New check:
      // final intersection =
      //     currentClue.possibleValues!.intersection(entry.possibleValues);
      // if (intersection.isEmpty) {
      //   // This mapping is not possible, backtrack
      //   _restoreState(savedState);
      //   entry.clueId = null;
      //   currentClue.entry = null;
      //   continue;
      // }
      // currentClue.possibleValues = intersection;
      // entry.possibleValues = Set.from(intersection);

      for (final value in currentClue.possibleValues!) {
        var entryValue = puzzle.mappingFunction == null ? value : puzzle.mappingFunction!(value);
        // Check if value is compatible with other set entries
        var consistent = puzzle.grids.values.first.isEntryValueCompatibleSolvedEntries(entry, entryValue);
        if (!consistent) {
          tracer.logBacktrace(
              'Backtracking mappings:   Value $value for clue ${currentClue.id} is not compatible with other entries');
          continue;
        }

        final savedState = _saveState();
        currentClue.possibleValues = {value};
        entry.possibleValues = {entryValue};
        tracer.logBacktrace('Backtracking mappings:   Trying clue ${currentClue.id} value $value');

        // // Propagate constraints
        // var (consistent, _) = _propagateConstraints(tracer.logBacktrace);
        // if (tracer.logBacktrace) {
        //   print(
        //       'Backtracking mappings:     Propagation is ${consistent ? 'consistent' : 'inconsistent'}');
        // }

        if (consistent) {
          final remainingEntries = availableEntries.where((e) => e != entry).toList();
          solutionCount = _solveWithBacktrackingByClue(
              remainingClues, remainingEntries, cluePossibleEntries, solutionCount, callback);
        }

        // Backtrack values
        _restoreState(savedState);
        if (_stoppedByCallback) break;
      }

      // Backtrack mapping
      entry.clueId = null;
      currentClue.entry = null;
      if (_stoppedByCallback) break;
    }

    return solutionCount;
  }

  void checkCellEntry(Grid grid, Entry entry) {
    // Check that the cell entry is a puzzle entry, i.e. not stale
    var entryId = entry.id;
    if (!puzzle.entries.containsKey(entryId)) {
      throw PuzzleException('Cell entry $entryId not in puzzle entries');
    }
  }
}
