import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../../puzzles/allsquare.dart';
import '../../puzzles/ascending_selfies.dart';
import '../../puzzles/primania.dart';
import '../../puzzles/sum_squares.dart';
import '../../puzzles/tetrahedral_die.dart';

/// Parity checks for puzzles whose clue-to-entry mapping is not known in
/// advance.
///
/// `allsquare` also solves quickly with the legacy engine, so it is compared
/// entry-by-entry. The legacy engine does not finish `primania` or
/// `sum_squares` in a reasonable time, so those are checked against the
/// published answers stored in the puzzle files.
void main() {
  group('SolverV2 unknown-mapping puzzle parity', () {
    test('allsquare matches legacy', () {
      final legacyPuzzle = allsquare();
      Map<String, int>? legacyEntries;
      Solver(legacyPuzzle).solve(() {
        legacyEntries = {
          for (final entry in legacyPuzzle.entries.values)
            if (entry.solution != null) entry.id: entry.solution!,
        };
        return false;
      });
      expect(legacyEntries, isNotNull, reason: 'legacy found no solution');
      expect(legacyEntries, hasLength(legacyPuzzle.entries.length));

      final puzzle = allsquare();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.mappingUsed, isTrue);
      final solution = result.solutions.first.values;
      for (final entry in puzzle.entries.values) {
        expect(solution[entry.id], legacyEntries![entry.id], reason: entry.id);
      }
    }, timeout: Timeout(Duration(minutes: 3)));

    test('sum_squares matches the published answers', () {
      final puzzle = sumsquares();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.mappingUsed, isTrue);

      // Entry answers from `setAnswers` in puzzles/sum_squares.dart.
      final solution = result.solutions.first.values;
      const expectedEntries = {
        'A1': 302,
        'D1': 3339,
        'D2': 2355,
        'A3': 467,
        'D3': 491,
        'D4': 654,
        'D5': 78,
        'D6': 974,
        'A7': 3539,
        'A8': 587,
        'A9': 315,
        'D10': 179,
        'A11': 1494,
        'D12': 990,
        'A13': 582,
        'D14': 2646,
        'D15': 2331,
        'A16': 1923,
        'D16': 198,
        'D17': 299,
        'D18': 339,
        'A19': 603,
        'A20': 939,
        'D21': 38,
        'A22': 3483,
        'A23': 899,
        'A24': 651,
      };
      for (final entry in expectedEntries.entries) {
        expect(solution[entry.key], entry.value, reason: entry.key);
      }
    }, timeout: Timeout(Duration(minutes: 3)));

    test('ascending_selfies matches legacy', () {
      final legacyPuzzle = ascendingSelfies();
      Map<String, int>? legacyValues;
      Solver(legacyPuzzle).solve(() {
        legacyValues = {
          for (final expressable in [
            ...legacyPuzzle.variables.values,
            ...legacyPuzzle.clues.values,
            ...legacyPuzzle.entries.values,
          ])
            if (expressable.solution != null) expressable.id: expressable.solution!,
        };
        return false;
      });
      expect(legacyValues, isNotNull, reason: 'legacy found no solution');

      final puzzle = ascendingSelfies();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.mappingUsed, isTrue);

      final solution = result.solutions.first.values;
      for (final expressable in [
        ...puzzle.variables.values,
        ...puzzle.clues.values,
        ...puzzle.entries.values,
      ]) {
        expect(solution[expressable.id], legacyValues![expressable.id], reason: expressable.id);
      }
    }, timeout: Timeout(Duration(minutes: 3)));

    test('tetrahedral_die matches legacy', () {
      final legacyPuzzle = tetrahedralDie();
      Map<String, int>? legacyValues;
      Solver(legacyPuzzle).solve(() {
        legacyValues = {
          for (final expressable in [
            ...legacyPuzzle.clues.values,
            ...legacyPuzzle.entries.values,
          ])
            if (expressable.solution != null) expressable.id: expressable.solution!,
        };
        return false;
      });
      expect(legacyValues, isNotNull, reason: 'legacy found no solution');

      final puzzle = tetrahedralDie();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.mappingUsed, isTrue);

      final solution = result.solutions.first.values;
      for (final expressable in [
        ...puzzle.clues.values,
        ...puzzle.entries.values,
      ]) {
        expect(solution[expressable.id], legacyValues![expressable.id], reason: expressable.id);
      }
    }, timeout: Timeout(Duration(minutes: 3)));

    test('primania matches the published clue values', () {
      final puzzle = primania();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.mappingUsed, isTrue);

      // Clue answers from `setAnswers` in puzzles/primania.dart.
      final solution = result.solutions.first.values;
      const expectedClues = {
        '1D': 11,
        '2D': 919,
        '3D': 19,
        '4D': 773,
        '5D': 23,
        '6D': 673,
        '7D': 37,
        '8D': 613,
        '9D': 41,
        '10D': 587,
        '11D': 79,
        '12D': 317,
        '13D': 97,
        '14D': 311,
        '15D': 73,
        '16D': 523,
      };
      for (final entry in expectedClues.entries) {
        expect(solution[entry.key], entry.value, reason: entry.key);
      }
    }, timeout: Timeout(Duration(minutes: 3)));
  });
}
