import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/ascending_selfies.dart';

void main() {
  group('Ascending Selfies', () {
    test('SolverV2 finds the unique grid solution and the letter message', () {
      final puzzle = ascendingSelfies();
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.mappingUsed, isTrue);
      expect(result.solutions, hasLength(1));

      final solution = result.solutions.single;
      const letterValues = <String, int>{
        'A': 12,
        'B': 1,
        'C': 6,
        'D': 15,
        'E': 14,
        'G': 16,
        'H': 17,
        'I': 3,
        'K': 5,
        'L': 7,
        'M': 9,
        'N': 4,
        'O': 18,
        'P': 10,
        'R': 2,
        'S': 19,
        'T': 20,
        'U': 8,
        'V': 13,
        'W': 11,
      };
      for (final MapEntry(key: id, value: value) in letterValues.entries) {
        expect(solution.values[id], value, reason: id);
      }

      final lettersByValue = {
        for (final MapEntry(key: id, value: value) in letterValues.entries) value: id,
      };
      expect([for (var value = 1; value <= 20; value++) lettersByValue[value]].join(), 'BRINKCLUMPWAVEDGHOST');

      const clueValues = <String, int>{
        'C1': 11,
        'C2': 18,
        'C3': 47,
        'C4': 48,
        'C5': 52,
        'C6': 60,
        'C7': 68,
        'C8': 72,
        'C9': 78,
        'C10': 80,
        'C11': 108,
        'C12': 144,
        'C13': 210,
        'C14': 446,
        'C15': 456,
        'C16': 468,
        'C17': 480,
        'C18': 600,
        'C19': 741,
        'C20': 988,
        'C21': 2744,
        'C22': 4374,
        'C23': 16384,
        'C24': 16408,
      };
      for (final MapEntry(key: id, value: value) in clueValues.entries) {
        expect(solution.values[id], value, reason: id);
      }

      const entryValues = <String, int>{
        'A1': 11,
        'A3': 456,
        'A6': 468,
        'A7': 210,
        'A9': 4374,
        'A12': 60,
        'A13': 78,
        'A14': 2744,
        'A16': 446,
        'A18': 108,
        'A19': 988,
        'A20': 80,
        'D1': 144,
        'D2': 16384,
        'D3': 48,
        'D4': 52,
        'D5': 600,
        'D8': 16408,
        'D10': 72,
        'D11': 47,
        'D13': 741,
        'D15': 480,
        'D17': 68,
        'D18': 18,
      };
      for (final MapEntry(key: id, value: value) in entryValues.entries) {
        expect(solution.values[id], value, reason: id);
      }

      expect(solution.clueEntries, {
        'C1': 'A1',
        'C2': 'D18',
        'C3': 'D11',
        'C4': 'D3',
        'C5': 'D4',
        'C6': 'A12',
        'C7': 'D17',
        'C8': 'D10',
        'C9': 'A13',
        'C10': 'A20',
        'C11': 'A18',
        'C12': 'D1',
        'C13': 'A7',
        'C14': 'A16',
        'C15': 'A3',
        'C16': 'A6',
        'C17': 'D15',
        'C18': 'D5',
        'C19': 'D13',
        'C20': 'A19',
        'C21': 'A14',
        'C22': 'A9',
        'C23': 'D2',
        'C24': 'D8',
      });
    }, timeout: Timeout(Duration(minutes: 2)));

    test('the legacy engine agrees', () {
      final puzzle = ascendingSelfies();
      Map<String, int>? values;
      var count = 0;

      Solver(puzzle).solve(() {
        count++;
        values = {
          for (final expressable in [
            ...puzzle.variables.values,
            ...puzzle.clues.values,
            ...puzzle.entries.values,
          ])
            if (expressable.solution != null) expressable.id: expressable.solution!,
        };
        return true;
      });

      expect(count, 1);
      expect(values, isNotNull);
      expect(values!['B'], 1);
      expect(values!['U'], 8);
      expect(values!['C23'], 16384);
      expect(values!['C24'], 16408);
      expect(values!['D2'], 16384);
      expect(values!['D8'], 16408);
      expect(values!['A1'], 11);
      expect(values!['A20'], 80);
    }, timeout: Timeout(Duration(minutes: 2)));
  });
}
