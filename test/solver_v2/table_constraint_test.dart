import 'package:crossnumber/src/models/known_grid_digits_constraint.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../../puzzles/simple_puzzle.dart';

/// Stage 9: a table-driven [KnownGridDigitsConstraint].
///
/// The model expresses the plan's "table constraint" as a grid-digit pattern.
/// It prunes during propagation and validates at the leaf, so it is the
/// reusable form of the leaf-only checks that individual puzzles used to carry.
void main() {
  group('SolverV2 table constraint', () {
    test('prunes entries to the known grid digits', () {
      final legacy = simplePuzzle();
      legacy.puzzleConstraints.add(KnownGridDigitsConstraint('345?'));
      Solver(legacy).solve();

      final puzzle = simplePuzzle();
      puzzle.puzzleConstraints.add(KnownGridDigitsConstraint('345?'));
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(allowBacktracking: false),
      ).solve();

      expect(result.consistent, isTrue);
      expect(puzzle.entries['A1']!.possibleValues, {34});
      expect(puzzle.entries['D1']!.possibleValues, {35});
      expect(puzzle.entries['A1']!.possibleValues, legacy.entries['A1']!.possibleValues);
      expect(puzzle.entries['D1']!.possibleValues, legacy.entries['D1']!.possibleValues);
    });

    test('leaves wildcard cells unconstrained', () {
      final legacy = simplePuzzle();
      legacy.puzzleConstraints.add(KnownGridDigitsConstraint('?4??'));
      Solver(legacy).solve();

      final puzzle = simplePuzzle();
      puzzle.puzzleConstraints.add(KnownGridDigitsConstraint('?4??'));
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(allowBacktracking: false),
      ).solve();

      expect(result.consistent, isTrue);
      expect(puzzle.entries['A1']!.possibleValues, legacy.entries['A1']!.possibleValues);
      expect(puzzle.entries['D1']!.possibleValues, legacy.entries['D1']!.possibleValues);
    });

    test('reports a contradictory digit as inconsistent', () {
      final puzzle = simplePuzzle();
      puzzle.puzzleConstraints.add(KnownGridDigitsConstraint('0???'));
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isFalse);
      expect(result.solved, isFalse);
    });

    test('validates the completed grid', () {
      final puzzle = simplePuzzle();
      final constraint = KnownGridDigitsConstraint('345?');
      puzzle.puzzleConstraints.add(constraint);
      final result = SolverV2(puzzle).solve();

      expect(result.solved, isTrue);
      expect(constraint.checkSolution(puzzle), isTrue);
    });
  });
}
