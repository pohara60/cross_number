import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_statistics.dart';
import 'package:test/test.dart';

import '../puzzles/puzzle2.dart';
import '../puzzles/simple_puzzle.dart';

void main() {
  group('SolverStatistics', () {
    test('records a propagation-only solve', () {
      final puzzle = simplePuzzle();
      final solver = Solver(puzzle)..solve();

      final statistics = solver.statistics;
      expect(statistics.completed, isTrue);
      expect(statistics.propagationIterations, greaterThan(0));
      expect(statistics.solutionsFound, 1);
      expect(statistics.backtrackingUsed, isFalse);
      expect(statistics.backtrackingNodes, 0);
      expect(statistics.backtrackingValueAssignments, 0);
    });

    test('records a backtracking solve', () {
      final puzzle = puzzle2();
      final solver = Solver(puzzle)..solve();

      final statistics = solver.statistics;
      expect(statistics.completed, isTrue);
      expect(statistics.backtrackingUsed, isTrue);
      expect(statistics.backtrackingNodes, greaterThan(0));
      expect(statistics.backtrackingValueAssignments, greaterThan(0));
      expect(statistics.solutionsFound, 8);
    });

    test('resets statistics on each solve', () {
      final puzzle = simplePuzzle();
      final solver = Solver(puzzle);
      solver.solve();
      final firstIterations = solver.statistics.propagationIterations;

      solver.solve();
      // The puzzle is already solved, so the second run converges in one pass.
      // The important property is that the counters were reset, not summed.
      expect(solver.statistics.propagationIterations, greaterThan(0));
      expect(solver.statistics.propagationIterations, lessThanOrEqualTo(firstIterations));
      expect(solver.statistics.completed, isTrue);
    });

    test('restores the answer-check flag after backtracking', () {
      Expressable.checkAnswer = true;
      final solver = Solver(puzzle2());
      solver.solve();
      expect(Expressable.checkAnswer, isTrue);
    });

    test('reset clears every counter', () {
      final statistics = SolverStatistics()
        ..propagationIterations = 4
        ..backtrackingNodes = 10
        ..solutionsFound = 2
        ..completed = true;

      statistics.reset();

      expect(statistics.propagationIterations, 0);
      expect(statistics.backtrackingNodes, 0);
      expect(statistics.solutionsFound, 0);
      expect(statistics.completed, isFalse);
    });
  });
}
