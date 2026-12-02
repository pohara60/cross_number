import 'package:crossnumber/src/expressions/monadic.dart';
import 'package:crossnumber/src/models/puzzle_diagnostics.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/what_a_year.dart';

void main() {
  group('What a Year', () {
    test('SolverV2 finds the unique property-satisfying grid', () {
      final puzzle = whatAYear();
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
        'A1': 81,
        'A3': 44521,
        'A6': 529,
        'A8': 324,
        'A10': 1681,
        'A11': 36,
        'A12': 10404,
        'A13': 400,
        'A14': 484,
        'D1': 85264,
        'D2': 12100,
        'D4': 40804,
        'D5': 14641,
        'D7': 961,
        'D9': 2304,
      });

      for (final value in result.solutions.single.values.values) {
        expect(isSquare(value), isTrue, reason: '$value');
        expect(isSquare(digitSum(value)), isTrue, reason: '$value');
      }
    }, timeout: Timeout(Duration(minutes: 2)));

    test('the legacy engine agrees', () {
      final puzzle = whatAYear();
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
      expect(values!['A1'], 81);
      expect(values!['A3'], 44521);
      expect(values!['D1'], 85264);
      expect(values!['D5'], 14641);
      expect(values!['D9'], 2304);
    }, timeout: Timeout(Duration(minutes: 2)));
  });
}
