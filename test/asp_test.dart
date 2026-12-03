import 'package:crossnumber/src/models/puzzle_diagnostics.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:test/test.dart';

import '../puzzles/asp.dart';

void main() {
  group('ASP', () {
    test('solves without the generated placeholder constraint', () {
      final puzzle = asp();
      final diagnostics = diagnose(puzzle);
      expect(diagnostics.isComplete, isTrue, reason: diagnostics.toString());

      final solver = Solver(puzzle)..solve();

      expect(solver.statistics.backtrackingUsed, isFalse);
      expect(puzzle.entries['A1']!.solution, 21);
      expect(puzzle.entries['A2']!.solution, 44);
      expect(puzzle.entries['A4']!.solution, 329);
      expect(puzzle.entries['A7']!.solution, 231);
      expect(puzzle.entries['D1']!.solution, 239);
      expect(puzzle.entries['D2']!.solution, 49);
      expect(puzzle.entries['D10']!.solution, 38);
    });
  });
}
