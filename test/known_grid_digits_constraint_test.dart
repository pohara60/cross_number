import 'package:crossnumber/src/models/known_grid_digits_constraint.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:test/test.dart';

import '../puzzles/simple_puzzle.dart';

void main() {
  group('KnownGridDigitsConstraint', () {
    test('prunes entries to the known grid digits', () {
      final puzzle = simplePuzzle();
      puzzle.puzzleConstraints.add(KnownGridDigitsConstraint('345?'));
      Solver(puzzle);

      expect(puzzle.entries['A1']!.possibleValues, {34});
      expect(puzzle.entries['D1']!.possibleValues, {35});
    });

    test('leaves wildcard cells unconstrained', () {
      final puzzle = simplePuzzle();
      puzzle.puzzleConstraints.add(KnownGridDigitsConstraint('?4??'));
      Solver(puzzle);

      expect(puzzle.entries['A1']!.possibleValues!.every((value) => value % 10 == 4), isTrue);
      expect(puzzle.entries['D1']!.possibleValues!.length, greaterThan(1));
    });

    test('reports an inconsistent digit as an empty domain', () {
      final puzzle = simplePuzzle();
      puzzle.puzzleConstraints.add(KnownGridDigitsConstraint('0???'));
      Solver(puzzle);

      expect(puzzle.entries['A1']!.possibleValues, isEmpty);
    });

    test('validates the completed grid', () {
      final puzzle = simplePuzzle();
      final constraint = KnownGridDigitsConstraint('345?');
      puzzle.puzzleConstraints.add(constraint);
      Solver(puzzle).solve();

      expect(constraint.checkSolution(puzzle), isTrue);
    });
  });
}
