import 'package:crossnumber/src/expressions/evaluator.dart';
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
import 'fixtures/search_fixture.dart';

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
      final result = _solvePropagation(puzzle);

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
      final result = _solvePropagation(puzzle);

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
      final result = _solvePropagation(puzzle);

      expect(result.consistent, isTrue);
      expect(puzzle.variables['A']!.possibleValues, {2, 4});
      expect(puzzle.clues['1A']!.possibleValues, {2, 4});
      _expectSameDomains(legacy, puzzle);

      // The disabled variant proves the constraint is what did the pruning.
      final without = customConstraintFixture(withConstraint: false);
      _solvePropagation(without);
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

    test('checks published answers during propagation', () {
      final previous = Expressable.checkAnswer;
      addTearDown(() => Expressable.checkAnswer = previous);
      Expressable.checkAnswer = true;

      final puzzle = expressionFixture();
      puzzle.clues['1A']!.answer = 999;

      expect(
        () => SolverV2(puzzle).solve(),
        throwsA(isA<EvaluatorException>()),
      );
    });
  });

  group('SolverV2 search fixture', () {
    test('propagation alone leaves the puzzle ambiguous', () {
      final puzzle = searchFixture();
      final result = _solvePropagation(puzzle);

      expect(result.consistent, isTrue);
      expect(result.solved, isFalse);
      expect(result.searchUsed, isFalse);
      expect(result.reason, contains('backtracking is disabled'));
      expect(puzzle.variables['A']!.possibleValues, {1, 2});
      expect(puzzle.variables['B']!.possibleValues, {2, 3});
    });

    test('search finds the unique leaf-constrained solution', () {
      final puzzle = searchFixture(requireSum: true);
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue);
      expect(result.solved, isTrue);
      expect(result.searchUsed, isTrue);
      expect(result.searchComplete, isFalse);
      expect(result.solutions, hasLength(1));

      final solution = result.solutions.single.values;
      expect(solution['A'], 1);
      expect(solution['B'], 3);
      expect(solution['1A'], 13);
      expect(solution['A1'], 13);

      expect(result.statistics.backtrackingUsed, isTrue);
      expect(result.statistics.backtrackingNodes, greaterThan(0));
      expect(result.statistics.backtrackingValueAssignments, greaterThan(0));
      expect(result.statistics.maxSearchDepth, greaterThan(0));
      expect(result.statistics.solutionsFound, 1);
    });

    test('applyToPuzzle puts the searched solution back on the model', () {
      final puzzle = searchFixture(requireSum: true);
      final result = SolverV2(puzzle).solve();

      // Search undoes its assignments, so the model is back at the root state.
      expect(puzzle.variables['A']!.solution, isNull);
      expect(puzzle.entries['A1']!.solution, isNull);

      result.solutions.single.applyToPuzzle(puzzle);

      expect(puzzle.variables['A']!.solution, 1);
      expect(puzzle.variables['B']!.solution, 3);
      expect(puzzle.clues['1A']!.solution, 13);
      expect(puzzle.entries['A1']!.solution, 13);
    });

    test('exhaustive search enumerates every solution', () {
      final puzzle = searchFixture();
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve();

      expect(result.solved, isTrue);
      expect(result.searchComplete, isTrue);
      expect(result.statistics.solutionsFound, 3);
      expect(result.solutions, hasLength(3));

      final pairs = {
        for (final solution in result.solutions) (a: solution.values['A'], b: solution.values['B']),
      };
      expect(pairs, {(a: 1, b: 2), (a: 1, b: 3), (a: 2, b: 3)});
    });

    test('callback can stop an exhaustive search early', () {
      var callbacks = 0;
      final result = SolverV2(
        searchFixture(),
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve(() {
        callbacks++;
        return false;
      });

      expect(callbacks, 1);
      expect(result.solutions, hasLength(1));
      expect(result.searchComplete, isFalse);
    });

    test('solution counts match the legacy solver', () {
      var legacyCount = 0;
      Solver(searchFixture()).solve(() {
        legacyCount++;
        return true;
      });
      final v2 = SolverV2(
        searchFixture(),
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve();
      expect(v2.solutions, hasLength(legacyCount));

      int? legacyA;
      int? legacyB;
      var legacyUniqueCount = 0;
      final legacyUnique = searchFixture(requireSum: true);
      Solver(legacyUnique).solve(() {
        legacyUniqueCount++;
        legacyA = legacyUnique.variables['A']!.solution;
        legacyB = legacyUnique.variables['B']!.solution;
        return true;
      });
      expect(legacyUniqueCount, 1);

      final v2Unique = SolverV2(searchFixture(requireSum: true)).solve();
      expect(v2Unique.solutions, hasLength(legacyUniqueCount));
      expect(v2Unique.solutions.single.values['A'], legacyA);
      expect(v2Unique.solutions.single.values['B'], legacyB);
    });
  });
}

PuzzleDefinition _solveLegacy(PuzzleDefinition puzzle) {
  Solver(puzzle, allowBacktracking: false).solve();
  return puzzle;
}

SolveResult _solvePropagation(PuzzleDefinition puzzle) {
  return SolverV2(puzzle, options: const SolveOptions(allowBacktracking: false)).solve();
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
