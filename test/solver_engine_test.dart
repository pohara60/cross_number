import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_engine.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/borderseries.dart';
import '../puzzles/simple_puzzle.dart';

void main() {
  group('solver engine selection', () {
    test('puzzles start with the legacy engine by default', () {
      final puzzle = simplePuzzle();

      expect(puzzle.solverEngine, SolverEngine.legacy);
      expect(puzzle.isV2, isFalse);
    });

    test('the legacy solver sets its engine before initialising constraints', () {
      final puzzle = simplePuzzle();

      Solver(puzzle);

      expect(puzzle.solverEngine, SolverEngine.legacy);
      expect(puzzle.isV2, isFalse);
    });

    test('SolverV2 sets its engine before initialising constraints', () {
      final puzzle = simplePuzzle();

      SolverV2(puzzle).initialise();

      expect(puzzle.solverEngine, SolverEngine.v2);
      expect(puzzle.isV2, isTrue);
    });

    test('each engine updates the flag on its own puzzle instance', () {
      final legacyPuzzle = simplePuzzle();
      Solver(legacyPuzzle).solve();
      expect(legacyPuzzle.solverEngine, SolverEngine.legacy);

      final v2Puzzle = simplePuzzle();
      SolverV2(v2Puzzle).solve();
      expect(v2Puzzle.solverEngine, SolverEngine.v2);
    });

    test('engine-specific constraint behaviour tests the engine', () {
      final previousCheckAnswer = Expressable.checkAnswer;
      Expressable.checkAnswer = false;
      addTearDown(() => Expressable.checkAnswer = previousCheckAnswer);

      // A1 has an extra value that cannot start an arithmetic progression.
      // SolverV2 prunes it; the legacy path keeps the original increasing-min
      // behaviour and leaves it alone.
      final v2Puzzle = borderseries();
      v2Puzzle.solverEngine = SolverEngine.v2;
      v2Puzzle.entries['A1']!.possibleValues = {1, 5};
      v2Puzzle.entries['D6']!.possibleValues = {2};
      v2Puzzle.entries['A11']!.possibleValues = {3};
      v2Puzzle.entries['D3']!.possibleValues = {4};

      BorderSeriesConstraint().propagate(v2Puzzle);
      expect(v2Puzzle.entries['A1']!.possibleValues, {1});

      final legacyPuzzle = borderseries();
      legacyPuzzle.solverEngine = SolverEngine.legacy;
      legacyPuzzle.entries['A1']!.possibleValues = {1, 5};
      legacyPuzzle.entries['D6']!.possibleValues = {2};
      legacyPuzzle.entries['A11']!.possibleValues = {3};
      legacyPuzzle.entries['D3']!.possibleValues = {4};

      BorderSeriesConstraint().propagate(legacyPuzzle);
      expect(legacyPuzzle.entries['A1']!.possibleValues, {1, 5});
    });
  });
}
