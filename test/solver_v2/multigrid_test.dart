import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import 'fixtures/multigrid_fixture.dart';
import 'fixtures/reverse_table_fixture.dart';

void main() {
  group('SolverV2 stage 8: multiple grids', () {
    test('cross-grid references propagate and solve', () {
      final legacy = multigridFixture();
      Solver(legacy, allowBacktracking: false).solve();

      final puzzle = multigridFixture();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(puzzle.entries['L.A1']!.solution, 34);
      expect(puzzle.entries['R.A1']!.solution, 36);
      expect(puzzle.variables['X']!.solution, 3);
      expect(puzzle.variables['Y']!.solution, 4);
      _expectSameDomains(legacy, puzzle);
    });

    test('without the cross-grid constraints propagation is incomplete', () {
      final puzzle = multigridFixture(crossGrid: false);
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(allowBacktracking: false),
      ).solve();

      expect(result.consistent, isTrue);
      expect(result.solved, isFalse);
      expect(result.reason, contains('backtracking is disabled'));
      expect(puzzle.entries['L.A1']!.solution, 34);
      expect(puzzle.entries['R.A1']!.solution, isNull);
    });

    test('the solution count is one', () {
      final result = SolverV2(
        multigridFixture(),
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve();

      expect(result.solved, isTrue);
      // Propagation solves this fixture outright, so search never runs.
      expect(result.searchUsed, isFalse);
      expect(result.solutions, hasLength(1));
      expect(result.statistics.solutionsFound, 1);
    });
  });

  group('SolverV2 stage 9: table and reverse', () {
    test('a registered function and the reverse operator solve', () {
      final legacy = reverseTableFixture();
      Solver(legacy, allowBacktracking: false).solve();

      final puzzle = reverseTableFixture();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(puzzle.entries['A1']!.solution, 128);
      expect(puzzle.entries['A2']!.solution, 821);
      _expectSameDomains(legacy, puzzle);
    });

    test('without the reverse constraint propagation is incomplete', () {
      final puzzle = reverseTableFixture(reverse: false);
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(allowBacktracking: false),
      ).solve();

      expect(result.consistent, isTrue);
      expect(result.solved, isFalse);
      expect(puzzle.entries['A1']!.solution, 128);
      expect(puzzle.entries['A2']!.solution, isNull);
    });

    test('the solution count is one', () {
      final result = SolverV2(
        reverseTableFixture(),
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve();

      expect(result.solved, isTrue);
      // Propagation solves this fixture outright, so search never runs.
      expect(result.searchUsed, isFalse);
      expect(result.solutions, hasLength(1));
      expect(result.statistics.solutionsFound, 1);
    });
  });
}

void _expectSameDomains(PuzzleDefinition legacy, PuzzleDefinition v2Puzzle) {
  for (final expressable in legacy.allExpressables) {
    final expected = expressable.possibleValues == null ? null : Set<int>.from(expressable.possibleValues!);
    final actual = v2Puzzle.getExpressable(expressable.id).possibleValues;
    expect(actual, expected, reason: expressable.id);
  }
}
