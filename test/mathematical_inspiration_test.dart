import 'package:crossnumber/src/models/puzzle_diagnostics.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:test/test.dart';

import '../puzzles/mathematical_inspiration.dart';

void main() {
  group('MathematicalInspiration', () {
    test('solves and validates the observed final message', () {
      final puzzle = mathematicalInspiration();
      final diagnostics = diagnose(puzzle);
      expect(diagnostics.isComplete, isTrue, reason: diagnostics.toString());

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
      expect(found['A1'], 191);
      expect(found['A10'], 82);
      expect(found['D4'], 912);
      expect(found['D7'], 219);
    });
  });
}
