import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/onesumamuse.dart';

void main() {
  group('OneSumAmuse clue reverse pairs', () {
    test('SolverV2 finds exactly one solution satisfying the reverse pairs', () {
      final puzzle = onesumamuse();
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.searchComplete, isTrue, reason: result.reason);
      expect(result.solutions, hasLength(1));
      expect(
        OneSumAmuseConstraint.pairsMatchValues(result.solutions.single.values),
        isTrue,
      );
    }, timeout: Timeout(Duration(minutes: 2)));

    test('the legacy engine finds exactly one solution satisfying the reverse pairs', () {
      final puzzle = onesumamuse();
      final solver = Solver(puzzle);
      Map<String, int>? values;
      var count = 0;

      solver.solve(() {
        count++;
        values = {
          for (final entry in puzzle.entries.values)
            if (entry.solution != null) entry.id: entry.solution!,
        };
        return true;
      });

      expect(count, 1);
      expect(solver.statistics.solutionsFound, 1);
      expect(values, isNotNull);
      expect(OneSumAmuseConstraint.pairsMatchValues(values!), isTrue);
    }, timeout: Timeout(Duration(minutes: 2)));

    test('the pair check rejects a wrong reverse', () {
      final values = <String, int>{
        'e': 978,
        'G': 456,
        'L': 231,
        'b': 132,
        'H': 89,
        'j': 790,
        'C': 271,
        'B': 938,
        'J': 839,
        'M': 897,
        'c': 725,
        'h': 312,
        'E': 350,
        'f': 359,
        'F': 18,
        'D': 672,
        'g': 817,
        'K': 718,
      };
      expect(OneSumAmuseConstraint.pairsMatchValues(values), isTrue);

      values['e'] = 123;
      expect(OneSumAmuseConstraint.pairsMatchValues(values), isFalse);
    });
  });
}
