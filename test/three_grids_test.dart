import 'package:crossnumber/src/expressions/monadic.dart';
import 'package:crossnumber/src/models/puzzle_diagnostics.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/three_grids.dart';

void main() {
  group('Three Grids', () {
    test('SolverV2 finds the unique three-grid solution', () {
      final puzzle = threeGrids();
      final solver = SolverV2(
        puzzle,
        options: const SolveOptions(stopAfterFirstSolution: false),
      );
      solver.initialise();
      final diagnostics = diagnose(puzzle);
      expect(diagnostics.isComplete, isTrue, reason: diagnostics.toString());

      final result = solver.solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.searchUsed, isFalse);
      expect(result.statistics.solutionsFound, 1);
      expect(result.solutions, hasLength(1));
      for (final entry in puzzle.entries.values) {
        expect(result.domains[entry.id], hasLength(1), reason: entry.id);
      }

      expect(result.solutions.single.values, {
        'A.A1': 441,
        'B.A1': 784,
        'C.A1': 225,
        'A.A5': 435,
        'B.A5': 190,
        'C.A5': 231,
        'A.D1': 454,
        'B.D1': 771,
        'C.D1': 212,
        'A.D2': 40,
        'B.D2': 81,
        'C.D2': 26,
        'A.D3': 135,
        'B.D3': 490,
        'C.D3': 531,
      });

      for (final position in ThreeGridsConstraint.positions) {
        final a = puzzle.entries['A.$position']!.answer!;
        final b = puzzle.entries['B.$position']!.answer!;
        final c = puzzle.entries['C.$position']!.answer!;
        expect(isSquare(a + b), isTrue, reason: position);
        expect(ThreeGridsConstraint.triangularSums, contains(a + c), reason: position);
        expect(isPrime(b + c), isTrue, reason: position);
      }
      for (final grid in ['A', 'B', 'C']) {
        expect(isSquare(puzzle.entries['$grid.A1']!.answer!), isTrue);
        expect(isTriangular(puzzle.entries['$grid.A5']!.answer!), isTrue);
      }
    }, timeout: Timeout(Duration(minutes: 2)));

    test('the legacy engine agrees', () {
      final puzzle = threeGrids();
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
      expect(values!['A.A1'], 441);
      expect(values!['B.A1'], 784);
      expect(values!['C.A1'], 225);
      expect(values!['A.D2'], 40);
      expect(values!['B.D2'], 81);
      expect(values!['C.D2'], 26);
      expect(values!['A.A5'], 435);
      expect(values!['C.D3'], 531);
    }, timeout: Timeout(Duration(minutes: 2)));
  });
}
