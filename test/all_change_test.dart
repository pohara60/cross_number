import 'package:crossnumber/src/models/puzzle_diagnostics.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:test/test.dart';

import '../puzzles/all_change.dart';

void main() {
  group('All Change (all_change)', () {
    test('solves without the generated placeholder constraint', () {
      final puzzle = allChange();
      final diagnostics = diagnose(puzzle);
      expect(diagnostics.isComplete, isTrue, reason: diagnostics.toString());

      final solver = Solver(puzzle)..solve();

      expect(solver.statistics.backtrackingUsed, isFalse);
      expect(puzzle.entries['A1']!.solution, 2817);
      expect(puzzle.entries['A5']!.solution, 98);
      expect(puzzle.entries['A7']!.solution, 562);
      expect(puzzle.entries['D1']!.solution, 256);
      expect(puzzle.entries['D2']!.solution, 125);
      expect(puzzle.entries['D19']!.solution, 251);
    });
  });
}
