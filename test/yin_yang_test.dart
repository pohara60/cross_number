import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/yin_yang.dart';

void main() {
  group('Yin Yang', () {
    test('SolverV2 finds the published solution and the Yin/Yang shading', () {
      final puzzle = yinYang();
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.searchComplete, isTrue, reason: result.reason);
      expect(result.solutions, hasLength(1));

      const expected = <String, int>{
        'A1': 13,
        'A3': 16,
        'A5': 22,
        'A7': 941,
        'A8': 130,
        'A10': 400,
        'A11': 20,
        'A12': 31,
        'A13': 191,
        'A15': 322,
        'A17': 444,
        'A20': 79,
        'A21': 17,
        'A22': 73,
        'D1': 19,
        'D2': 34,
        'D3': 110,
        'D4': 610,
        'D5': 23,
        'D6': 2000,
        'D9': 7337,
        'D10': 41,
        'D11': 21,
        'D13': 121,
        'D14': 947,
        'D16': 29,
        'D18': 47,
        'D19': 43,
      };
      expect(result.solutions.single.values, expected);

      result.solutions.single.applyToPuzzle(puzzle);
      final constraint = puzzle.puzzleConstraints.whereType<YinYangConstraint>().single;
      expect(constraint.checkSolution(puzzle), isTrue);

      // Even digits form one orthogonally connected region and so do the odd
      // digits, and every 2x2 block contains both parities.
      const shading = [
        '111000',
        '101110',
        '100000',
        '111110',
        '100000',
        '111111',
      ];
      final grid = puzzle.grids['main']!;
      for (var row = 0; row < grid.rows; row++) {
        for (var col = 0; col < grid.cols; col++) {
          final cell = grid.cells[row][col];
          final entry = cell.acrossEntry ?? cell.downEntry!;
          final index = entry == cell.acrossEntry ? cell.acrossIndex : cell.downIndex;
          final digit = int.parse(entry.solution!.toString()[index]);
          expect(digit.isOdd, shading[row][col] == '1', reason: 'cell ($row,$col)');
        }
      }
    }, timeout: Timeout(Duration(minutes: 3)));

    test('the legacy engine agrees', () {
      final puzzle = yinYang();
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
      expect(values!['A1'], 13);
      expect(values!['A8'], 130);
      expect(values!['A10'], 400);
      expect(values!['D9'], 7337);
      expect(values!['D14'], 947);
    }, timeout: Timeout(Duration(minutes: 3)));
  });
}
