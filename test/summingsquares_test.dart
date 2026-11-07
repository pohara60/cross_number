import 'package:crossnumber/src/solver.dart';
import 'package:test/test.dart';

import '../puzzles/summingsquares.dart';

void main() {
  group('SummingSquares', () {
    test('should solve the completed model exactly once', () {
      final puzzle = summingsquares();
      final solver = Solver(puzzle);
      var solveCount = 0;
      final found = <String, int>{};

      bool callback() {
        solveCount++;
        expect(puzzle.isSolutionValid(), isTrue);
        for (final entry in puzzle.entries.values) {
          found[entry.id] = entry.solution!;
        }
        return true;
      }

      solver.solve(callback);

      expect(solveCount, 1);

      // A1, A6, D1, D2 and D4 are the five 3-digit entries.
      expect(found['A1'], 324);
      expect(found['A6'], 121);
      expect(found['D1'], 361);
      expect(found['D2'], 441);
      expect(found['D4'], 169);

      // A3 and A7 are unclued but derived from D2 and D1.
      expect(found['A3'], 21);
      expect(found['A7'], 19);

      // 5ac is the total of the five 3-digit entries.
      expect(found['A5'], 1416);
    });
  });
}
