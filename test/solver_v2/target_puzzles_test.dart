import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../../puzzles/abcd.dart';
import '../../puzzles/all_square.dart';
import '../../puzzles/asp.dart';
import '../../puzzles/simple_puzzle.dart';

void main() {
  group('SolverV2 target puzzle parity', () {
    test('simple_puzzle', () {
      final legacy = simplePuzzle();
      Solver(legacy, allowBacktracking: false).solve();

      final puzzle = simplePuzzle();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue);
      expect(result.solved, isTrue);
      expect(puzzle.variables['A']!.solution, 17);
      expect(puzzle.entries['A1']!.solution, 34);
      expect(puzzle.entries['D1']!.solution, 35);
      _expectSameDomains(legacy, puzzle);
    });

    test('abcd', () {
      final legacy = abcd();
      Solver(legacy, allowBacktracking: false).solve();

      final puzzle = abcd();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue);
      expect(result.solved, isTrue);
      expect(puzzle.variables['A']!.solution, 17);
      expect(puzzle.variables['B']!.solution, 19);
      expect(puzzle.variables['C']!.solution, 23);
      expect(puzzle.variables['D']!.solution, 181);
      expect(puzzle.entries['A1']!.solution, 4554);
      expect(puzzle.entries['A4']!.solution, 51);
      _expectSameDomains(legacy, puzzle);
    });

    test('all_square', () {
      final legacy = all_square();
      Solver(legacy, allowBacktracking: false).solve();

      final puzzle = all_square();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue);
      expect(result.solved, isTrue);
      expect(puzzle.entries['A1']!.solution, 2817);
      expect(puzzle.entries['A5']!.solution, 98);
      expect(puzzle.entries['A7']!.solution, 562);
      expect(puzzle.entries['D1']!.solution, 256);
      expect(puzzle.entries['D2']!.solution, 125);
      expect(puzzle.entries['D19']!.solution, 251);
      _expectSameDomains(legacy, puzzle);
    });

    test('asp', () {
      final legacy = asp();
      Solver(legacy, allowBacktracking: false).solve();

      final puzzle = asp();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue);
      expect(result.solved, isTrue);
      expect(puzzle.entries['A1']!.solution, 21);
      expect(puzzle.entries['A2']!.solution, 44);
      expect(puzzle.entries['A4']!.solution, 329);
      expect(puzzle.entries['A7']!.solution, 231);
      expect(puzzle.entries['D1']!.solution, 239);
      expect(puzzle.entries['D2']!.solution, 49);
      expect(puzzle.entries['D10']!.solution, 38);
      _expectSameDomains(legacy, puzzle);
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
