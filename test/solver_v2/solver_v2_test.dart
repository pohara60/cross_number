import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import 'fixtures/custom_constraint_fixture.dart';
import 'fixtures/distinct_fixture.dart';
import 'fixtures/expression_fixture.dart';
import 'fixtures/grid_fixture.dart';
import 'fixtures/ordering_fixture.dart';

void main() {
  group('SolverV2 propagation fixtures', () {
    test('expression fixture solves and matches legacy', () {
      final legacy = _solveLegacy(expressionFixture());
      final puzzle = expressionFixture();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue);
      expect(result.solved, isTrue);
      expect(result.statistics.propagationIterations, greaterThan(0));
      expect(puzzle.variables['A']!.possibleValues, {3});
      expect(puzzle.clues['1A']!.possibleValues, {9});
      expect(puzzle.clues['2A']!.possibleValues, {103});
      _expectSameDomains(legacy, puzzle);
    });

    test('grid fixture prunes through an across/down intersection', () {
      final legacy = _solveLegacy(gridFixture());
      final puzzle = gridFixture();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue);
      expect(result.solved, isTrue);
      expect(puzzle.variables['A']!.possibleValues, {19});
      expect(puzzle.entries['A1']!.solution, 57);
      expect(puzzle.entries['D1']!.solution, 53);
      _expectSameDomains(legacy, puzzle);
    });

    test('distinct fixture applies the N-values rule', () {
      final legacy = _solveLegacy(distinctFixture());
      final puzzle = distinctFixture();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue);
      expect(puzzle.clues['1A']!.possibleValues, {1});
      expect(puzzle.clues['2A']!.possibleValues, {4, 5});
      expect(puzzle.clues['3A']!.possibleValues, {4, 5});
      expect(puzzle.clues['4A']!.possibleValues, {6});
      expect(puzzle.variables['C']!.possibleValues, {6});
      _expectSameDomains(legacy, puzzle);
    });

    test('ordering fixture applies forward and backward passes', () {
      final legacy = _solveLegacy(orderingFixture());
      final puzzle = orderingFixture();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue);
      expect(puzzle.clues['1A']!.possibleValues, {1, 2});
      expect(puzzle.clues['2A']!.possibleValues, {2, 3});
      expect(puzzle.variables['A']!.possibleValues, {1, 2});
      expect(puzzle.variables['B']!.possibleValues, {2, 3});
      _expectSameDomains(legacy, puzzle);
    });

    test('custom puzzle constraint runs and matches legacy', () {
      final legacy = _solveLegacy(customConstraintFixture());
      final puzzle = customConstraintFixture();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue);
      expect(puzzle.variables['A']!.possibleValues, {2, 4});
      expect(puzzle.clues['1A']!.possibleValues, {2, 4});
      _expectSameDomains(legacy, puzzle);

      // The disabled variant proves the constraint is what did the pruning.
      final without = customConstraintFixture(withConstraint: false);
      SolverV2(without).solve();
      expect(without.variables['A']!.possibleValues, {1, 2, 3, 4});
    });

    test('restores Expressable.checkAnswer after solving', () {
      final previous = Expressable.checkAnswer;
      addTearDown(() => Expressable.checkAnswer = previous);

      Expressable.checkAnswer = true;
      SolverV2(expressionFixture()).solve();
      expect(Expressable.checkAnswer, isTrue);

      Expressable.checkAnswer = false;
      SolverV2(expressionFixture()).solve();
      expect(Expressable.checkAnswer, isFalse);
    });
  });
}

PuzzleDefinition _solveLegacy(PuzzleDefinition puzzle) {
  Solver(puzzle, allowBacktracking: false).solve();
  return puzzle;
}

void _expectSameDomains(PuzzleDefinition legacy, PuzzleDefinition v2Puzzle) {
  final legacyDomains = _domains(legacy);
  final v2Domains = _domains(v2Puzzle);
  for (final entry in legacyDomains.entries) {
    expect(v2Domains[entry.key], entry.value, reason: entry.key);
  }
}

Map<String, Set<int>?> _domains(PuzzleDefinition puzzle) {
  return {
    for (final expressable in puzzle.allExpressables)
      expressable.id: expressable.possibleValues == null ? null : Set<int>.from(expressable.possibleValues!),
  };
}
