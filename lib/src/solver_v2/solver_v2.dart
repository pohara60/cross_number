import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver_tracer.dart';

import 'adapter.dart';
import 'engine.dart';

/// Options for [SolverV2].
class SolveOptions {
  /// Whether search may be used after propagation.
  ///
  /// Phase 1 implements propagation only. The flag is kept so callers and the
  /// CLI can already express their intent.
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

  const SolverSolution(this.values);

  factory SolverSolution.fromPuzzle(PuzzleDefinition puzzle) {
    return SolverSolution({
      for (final expressable in puzzle.allExpressables)
        if (expressable.isSolved) expressable.id: expressable.solution!,
    });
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

  /// True when this run performed search. Always false in phase 1.
  final bool searchUsed;

  /// True when search was exhaustive. Always false in phase 1.
  final bool searchComplete;

  /// Solutions found. Phase 1 returns zero or one.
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

  /// Runs the current engine.
  ///
  /// Phase 1 is propagation only: it does not backtrack. If propagation does
  /// not solve the puzzle, the result reports that search would be required.
  SolveResult solve([bool Function()? callback]) {
    statistics.reset();
    final previousCheckAnswer = Expressable.checkAnswer;
    Expressable.checkAnswer = false;

    try {
      final problem = _ensureProblem();
      final consistent = problem.propagate();
      final solved = consistent && problem.checkSolution();

      if (solved) {
        statistics.solutionsFound = 1;
        callback?.call();
        tracer.logSolve('SolverV2: solution found by propagation.');
      } else if (consistent) {
        tracer.logSolve('SolverV2: propagation finished but the puzzle is not solved.');
      } else {
        tracer.logSolve('SolverV2: propagation found an inconsistency.');
      }

      final solutions = solved ? [SolverSolution.fromPuzzle(puzzle)] : const <SolverSolution>[];

      return SolveResult(
        consistent: consistent,
        solved: solved,
        searchUsed: false,
        searchComplete: false,
        solutions: solutions,
        domains: problem.domainSnapshot(),
        statistics: statistics,
        reason: solved
            ? null
            : consistent
                ? 'Propagation reached a fixed point but the puzzle is not fully '
                    'solved. Backtracking search is not implemented yet.'
                : 'Propagation found an inconsistency.',
      );
    } finally {
      Expressable.checkAnswer = previousCheckAnswer;
      statistics.completed = true;
    }
  }
}
