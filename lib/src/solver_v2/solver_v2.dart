import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver_engine.dart';
import 'package:crossnumber/src/solver_tracer.dart';

import 'adapter.dart';
import 'engine.dart';
import 'mapping.dart';

/// Options for [SolverV2].
class SolveOptions {
  /// Whether search may be used when propagation alone does not solve the
  /// puzzle.
  final bool allowBacktracking;

  /// Stop after the first complete solution.
  final bool stopAfterFirstSolution;

  const SolveOptions({
    this.allowBacktracking = true,
    this.stopAfterFirstSolution = true,
  });
}

/// A complete assignment returned by SolverV2.
class SolverSolution {
  /// Every expressable that has a single value, keyed by expressable id.
  final Map<String, int> values;

  /// The clue-to-entry mapping for this solution, keyed by clue id.
  ///
  /// This is empty for puzzles whose clue-to-entry mapping is known in the
  /// puzzle definition.
  final Map<String, String> clueEntries;

  const SolverSolution(this.values, {this.clueEntries = const {}});

  factory SolverSolution.fromPuzzle(PuzzleDefinition puzzle) {
    return SolverSolution(
      {
        for (final expressable in puzzle.allExpressables)
          if (expressable.isSolved) expressable.id: expressable.solution!,
      },
      clueEntries: {
        for (final clue in puzzle.clues.values)
          if (clue.entry != null) clue.id: clue.entry!.id,
      },
    );
  }

  /// Writes this solution back to [puzzle].
  ///
  /// Search restores the puzzle's root domains when it finishes, so the
  /// returned values are the authoritative answer. This helper is for display
  /// and for callers that expect the model to hold the solution, as the legacy
  /// engine leaves it after a successful search.
  void applyToPuzzle(PuzzleDefinition puzzle) {
    for (final entry in values.entries) {
      puzzle.getExpressable(entry.key).possibleValues = {entry.value};
    }
    for (final mapping in clueEntries.entries) {
      final clue = puzzle.clues[mapping.key];
      final entry = puzzle.entries[mapping.value];
      if (clue == null || entry == null) continue;
      clue.entry = entry;
      entry.clueId = clue.id;
    }
  }

  @override
  String toString() => values.entries.map((entry) => '${entry.key}=${entry.value}').join(', ');
}

/// The outcome of one [SolverV2.solve] call.
class SolveResult {
  /// True when propagation reached a fixed point without an inconsistency.
  final bool consistent;

  /// True when propagation produced a complete, valid solution.
  final bool solved;

  /// True when this run used backtracking search.
  final bool searchUsed;

  /// True when search exhausted the tree rather than stopping early.
  final bool searchComplete;

  /// True when this run searched for a clue-to-entry mapping.
  final bool mappingUsed;

  /// Solutions found.
  final List<SolverSolution> solutions;

  /// The final domains, useful for parity tests and diagnostics.
  final Map<String, Set<int>?> domains;

  final V2Statistics statistics;

  /// A human-readable explanation when the run did not find a solution.
  final String? reason;

  const SolveResult({
    required this.consistent,
    required this.solved,
    required this.searchUsed,
    required this.searchComplete,
    this.mappingUsed = false,
    required this.solutions,
    required this.domains,
    required this.statistics,
    this.reason,
  });

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln('Engine: SolverV2');
    buffer.writeln('Consistent: $consistent');
    buffer.writeln('Solved: $solved');
    buffer.writeln('Statistics: $statistics');
    if (reason != null) buffer.writeln('Reason: $reason');
    if (solutions.isNotEmpty) {
      buffer.writeln('Solution: ${solutions.first}');
    }
    return buffer.toString();
  }
}

/// A new propagation and search engine over the existing puzzle model.
///
/// SolverV2 does not duplicate the model, parser, evaluator or grid code. It
/// adapts a [PuzzleDefinition] into an [EngineProblem] and runs the scoped
/// constraints from `constraints.dart`.
class SolverV2 {
  final PuzzleDefinition puzzle;
  final SolverTracer tracer;
  final SolveOptions options;
  final V2Statistics statistics = V2Statistics();

  /// Node cap for the first mapping strategy attempt. If entry priority cannot
  /// find a solution within this many nodes, SolverV2 retries with clue
  /// priority. The value is small enough to avoid long detours and large enough
  /// for the puzzles that entry priority solves directly.
  static const _entryPriorityNodeCap = 2000;

  EngineProblem? _problem;

  SolverV2(
    this.puzzle, {
    this.options = const SolveOptions(),
    SolverTracer? tracer,
    bool traceSolve = false,
    bool traceBacktrace = false,
  }) : tracer = tracer ??
            SolverTracer(
              traceSolve: traceSolve,
              traceBacktrace: traceBacktrace,
            );

  /// Builds and initialises the engine without running propagation.
  ///
  /// This is useful for CLI diagnostics, which should run after puzzle
  /// `initialise` hooks but before solving.
  EngineProblem initialise() {
    puzzle.solverEngine = SolverEngine.v2;
    final previousCheckAnswer = Expressable.checkAnswer;
    Expressable.checkAnswer = false;
    try {
      return _ensureProblem();
    } finally {
      Expressable.checkAnswer = previousCheckAnswer;
    }
  }

  EngineProblem _ensureProblem() {
    return _problem ??= PuzzleDefinitionAdapter(
      puzzle,
      tracer: tracer,
      statistics: statistics,
    ).build();
  }

  /// Runs the engine.
  ///
  /// Propagation runs first. If it does not produce a complete solution,
  /// backtracking search runs when [SolveOptions.allowBacktracking] is true.
  ///
  /// [callback] is called once per solution and may return false to stop the
  /// search early.
  SolveResult solve([bool Function()? callback]) {
    statistics.reset();
    puzzle.solverEngine = SolverEngine.v2;
    final previousCheckAnswer = Expressable.checkAnswer;

    try {
      final problem = _ensureProblem();
      final consistent = problem.propagate();

      var searchUsed = false;
      var searchComplete = false;
      var mappingUsed = false;
      var solutions = <SolverSolution>[];
      String? reason;

      final hasUnmappedClues = puzzle.clues.values.any((clue) => clue.entry == null);

      if (!consistent) {
        reason = 'Propagation found an inconsistency.';
        tracer.logSolve('SolverV2: propagation found an inconsistency.');
      } else if (!puzzle.mappingIsKnown && hasUnmappedClues) {
        // Unknown clue-to-entry mapping. The mapping search owns both the
        // mapping and the value assignments, so it runs before the plain
        // solution check even when propagation solved every entry.
        mappingUsed = true;
        tracer.logSolve('SolverV2: starting clue-to-entry mapping search.');
        Expressable.checkAnswer = false;

        // Apply the puzzle's mapping-start hooks once. Both strategy attempts
        // share the resulting state.
        final startMark = problem.domains.trail.mark;
        final startConsistent = problem.notifyBacktrackingStart();
        final rootMark = problem.domains.trail.mark;

        if (!startConsistent) {
          problem.domains.undoTo(startMark);
          reason = 'Mapping initialisation found an inconsistency.';
          tracer.logSolve('SolverV2: mapping initialisation found an inconsistency.');
        } else {
          final accept = callback == null ? null : (MappingSolution _) => callback();

          // Equal clue/entry counts are a bijection and benefit from the
          // most-constrained-entry order. The other puzzles keep entry priority,
          // which handles surplus clues; clue priority is the fallback when the
          // first attempt reaches its node cap.
          final equalCounts = puzzle.clues.length == puzzle.entries.length;
          final nodeCap = options.stopAfterFirstSolution ? _entryPriorityNodeCap : null;
          var outcome = MappingSolver(
            problem,
            strategy: equalCounts ? MappingStrategy.entryMrv : MappingStrategy.entryPriority,
            stopAfterFirst: options.stopAfterFirstSolution,
            accept: accept,
            maxNodes: nodeCap,
            notifyStart: false,
          ).solve();

          if (outcome.solutions.isEmpty && outcome.nodeLimitReached) {
            problem.domains.undoTo(rootMark);
            tracer.logSolve('SolverV2: mapping cap reached, retrying with clue priority.');
            outcome = MappingSolver(
              problem,
              strategy: MappingStrategy.cluePriority,
              stopAfterFirst: options.stopAfterFirstSolution,
              accept: accept,
              notifyStart: false,
            ).solve();
          }

          searchComplete = outcome.complete;
          solutions = [
            for (final mapping in outcome.solutions) SolverSolution(mapping.values, clueEntries: mapping.clueEntries),
          ];
          if (solutions.isEmpty) {
            reason = 'Mapping search exhausted all branches without finding a solution.';
            tracer.logSolve('SolverV2: mapping search found no solution.');
          } else {
            tracer.logSolve('SolverV2: mapping search found ${solutions.length} solution(s).');
          }
        }
        Expressable.checkAnswer = previousCheckAnswer;
      } else if (problem.checkSolution()) {
        statistics.solutionsFound = 1;
        solutions = [SolverSolution.fromPuzzle(puzzle)];
        callback?.call();
        tracer.logSolve('SolverV2: solution found by propagation.');
      } else if (options.allowBacktracking) {
        searchUsed = true;
        tracer.logSolve('SolverV2: propagation incomplete, starting search.');
        Expressable.checkAnswer = false;
        final outcome = problem.search(
          stopAfterFirst: options.stopAfterFirstSolution,
          accept: callback,
        );
        searchComplete = outcome.complete;
        solutions = [for (final values in outcome.solutions) SolverSolution(values)];
        if (solutions.isEmpty) {
          reason = 'Search exhausted all branches without finding a solution.';
          tracer.logSolve('SolverV2: search found no solution.');
        } else {
          tracer.logSolve('SolverV2: search found ${solutions.length} solution(s).');
        }
        Expressable.checkAnswer = previousCheckAnswer;
      } else {
        reason = 'Propagation reached a fixed point but the puzzle is not fully '
            'solved and backtracking is disabled.';
        tracer.logSolve('SolverV2: propagation finished but the puzzle is not solved.');
      }

      searchUsed = searchUsed || statistics.backtrackingUsed;

      return SolveResult(
        consistent: consistent,
        solved: solutions.isNotEmpty,
        searchUsed: searchUsed,
        searchComplete: searchComplete,
        mappingUsed: mappingUsed,
        solutions: solutions,
        domains: problem.domainSnapshot(),
        statistics: statistics,
        reason: reason,
      );
    } finally {
      Expressable.checkAnswer = previousCheckAnswer;
      statistics.completed = true;
    }
  }
}
