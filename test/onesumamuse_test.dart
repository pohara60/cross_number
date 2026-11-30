import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/onesumamuse.dart';

void main() {
  group('OneSumAmuse clue reverse pairs', () {
    test('SolverV2 solves and satisfies the reverse pairs', () {
      final puzzle = onesumamuse();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(
        OneSumAmuseConstraint.pairsMatchValues(result.solutions.first.values),
        isTrue,
      );
    }, timeout: Timeout(Duration(minutes: 2)));

    test('legacy solves and satisfies the reverse pairs', () {
      final puzzle = onesumamuse();
      Map<String, int>? values;
      Solver(puzzle).solve(() {
        values = {
          for (final entry in puzzle.entries.values)
            if (entry.solution != null) entry.id: entry.solution!,
        };
        return false;
      });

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
