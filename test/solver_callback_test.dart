import 'package:crossnumber/src/solver.dart';
import 'package:test/test.dart';

import 'solver_v2/fixtures/search_fixture.dart';

void main() {
  group('Solver callback semantics', () {
    test('false stops after the first validated solution', () {
      var calls = 0;
      Map<String, int>? values;
      final puzzle = searchFixture();
      final solver = Solver(puzzle);

      solver.solve(() {
        calls++;
        values = {
          for (final variable in puzzle.variables.values)
            if (variable.solution != null) variable.id: variable.solution!,
        };
        return false;
      });

      expect(calls, 1);
      expect(solver.statistics.solutionsFound, 1);
      expect(values, isNotNull);
    });

    test('true enumerates every validated solution', () {
      var calls = 0;
      final solver = Solver(searchFixture());

      solver.solve(() {
        calls++;
        return true;
      });

      expect(calls, 3);
      expect(solver.statistics.solutionsFound, 3);
    });

    test('puzzle constraints reject leaves before the callback', () {
      var calls = 0;
      final solver = Solver(searchFixture(requireSum: true));

      solver.solve(() {
        calls++;
        return true;
      });

      expect(calls, 1);
      expect(solver.statistics.solutionsFound, 1);
    });
  });
}
