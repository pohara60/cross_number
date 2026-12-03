import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/nren_n.dart';

void main() {
  group('NrenN', () {
    test('SolverV2 finds the unique solution', () {
      final puzzle = nrenN();
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.statistics.solutionsFound, 1);
      expect(result.solutions, hasLength(1));

      final values = result.solutions.single.values;
      const letters = <String, int>{
        'A': 17,
        'B': 79,
        'C': 2,
        'D': 11,
        'E': 3,
        'F': 37,
        'G': 29,
        'H': 5,
      };
      for (final MapEntry(key: id, value: answer) in letters.entries) {
        expect(values[id], answer, reason: id);
      }
      expect(letters.values.toSet(), hasLength(8));
      for (final value in letters.values) {
        expect(_isPrime(value), isTrue, reason: '$value');
      }

      const entries = <String, int>{
        'A1': 1936,
        'A5': 176,
        'A7': 786,
        'A8': 2668,
        'A10': 3025,
        'A11': 165,
        'A12': 12321,
        'A15': 827,
        'A17': 3640,
        'A19': 4606,
        'A20': 665,
        'A21': 121,
        'A22': 3627,
        'D2': 9801,
        'D3': 362,
        'D4': 625,
        'D5': 1612,
        'D6': 766,
        'D7': 73984,
        'D9': 85405,
        'D13': 2701,
        'D14': 1462,
        'D16': 262,
        'D17': 363,
        'D18': 666,
      };
      for (final MapEntry(key: id, value: answer) in entries.entries) {
        expect(values[id], answer, reason: id);
      }

      // Spot-check the two transformations.
      expect(_reverse(44) * 44, 1936); // 1ac
      expect(_reverse(181) + 181, 362); // 3dn
      expect(_reverse(37) * 37, 2701); // 13dn
    }, timeout: Timeout(Duration(minutes: 2)));

    test('the legacy engine agrees', () {
      final puzzle = nrenN();
      Map<String, int>? values;
      var count = 0;

      Solver(puzzle).solve(() {
        count++;
        values = {
          for (final entry in puzzle.entries.values)
            if (entry.solution != null) entry.id: entry.solution!,
        };
        return true;
      });

      expect(count, 1);
      expect(values, isNotNull);
      expect(values!['A1'], 1936);
      expect(values!['A12'], 12321);
      expect(values!['D7'], 73984);
      expect(values!['D9'], 85405);
      expect(values!['D18'], 666);
    }, timeout: Timeout(Duration(minutes: 2)));
  });
}

bool _isPrime(int value) {
  if (value < 2) return false;
  for (var divisor = 2; divisor * divisor <= value; divisor++) {
    if (value % divisor == 0) return false;
  }
  return true;
}

int _reverse(int value) => int.parse(value.toString().split('').reversed.join());
