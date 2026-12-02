import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/tetrahedral_die.dart';

void main() {
  group('Tetrahedral Die', () {
    test('partitions use the three allowed shapes', () {
      expect(partitionValues(2211), {44, 88, 105});
      expect(partitionValues(4444), {1408});
      expect(partitionValues(1344), {416, 440, 578});
    });

    test('SolverV2 finds the unique mapping and the published answers', () {
      final puzzle = tetrahedralDie();
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.searchComplete, isTrue, reason: result.reason);
      expect(result.mappingUsed, isTrue);
      expect(result.solutions, hasLength(1));

      final solution = result.solutions.single;
      expect(solution.clueEntries, {
        'A': 'D6',
        'B': 'D14',
        'C': 'D11',
        'D': 'D1',
        'E': 'A7',
        'F': 'D2',
        'G': 'A16',
        'H': 'A9',
        'I': 'A8',
        'J': 'D10',
        'K': 'D12',
        'L': 'A15',
        'M': 'D3',
        'N': 'A3',
        'O': 'A1',
        'P': 'A11',
        'Q': 'D4',
        'R': 'A13',
        'S': 'D7',
        'T': 'A5',
      });
      expect(solution.values, {
        'A': 44,
        'B': 70,
        'C': 84,
        'D': 88,
        'E': 104,
        'F': 210,
        'G': 300,
        'H': 344,
        'I': 410,
        'J': 430,
        'K': 440,
        'L': 620,
        'M': 704,
        'N': 731,
        'O': 825,
        'P': 840,
        'Q': 1100,
        'R': 1344,
        'S': 1376,
        'T': 1408,
        'A1': 825,
        'D1': 88,
        'D2': 210,
        'A3': 731,
        'D3': 704,
        'D4': 1100,
        'A5': 1408,
        'D6': 44,
        'A7': 104,
        'D7': 1376,
        'A8': 410,
        'A9': 344,
        'D10': 430,
        'A11': 840,
        'D11': 84,
        'D12': 440,
        'A13': 1344,
        'D14': 70,
        'A15': 620,
        'A16': 300,
      });

      solution.applyToPuzzle(puzzle);
      final constraint = puzzle.puzzleConstraints.whereType<TetrahedralDieConstraint>().single;
      expect(constraint.checkSolution(puzzle), isTrue);
      expect(partitionValues(puzzle.entries['A13']!.solution!), contains(440));
    }, timeout: Timeout(Duration(minutes: 3)));

    test('the legacy engine agrees', () {
      final puzzle = tetrahedralDie();
      Map<String, int>? values;
      var count = 0;

      Solver(puzzle).solve(() {
        count++;
        values = {
          for (final expressable in [...puzzle.clues.values, ...puzzle.entries.values])
            if (expressable.solution != null) expressable.id: expressable.solution!,
        };
        return true;
      });

      expect(count, 1);
      expect(values, isNotNull);
      expect(values!['K'], 440);
      expect(values!['T'], 1408);
      expect(values!['A5'], 1408);
      expect(values!['A13'], 1344);
      expect(values!['D12'], 440);
    }, timeout: Timeout(Duration(minutes: 3)));
  });
}
