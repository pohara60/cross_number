import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:test/test.dart';

import '../puzzles/simple_puzzle.dart';

class _CountingConstraint extends PuzzleConstraintBase {
  final Set<String>? scopeIds;
  int calls = 0;

  _CountingConstraint([this.scopeIds]);

  @override
  Set<String>? get scope => scopeIds;

  @override
  (bool, bool) propagate(PuzzleDefinition puzzle, {bool trace = false}) {
    calls++;
    return (true, false);
  }
}

void main() {
  group('Scoped constraints', () {
    test('a scoped constraint is skipped when its scope does not change', () {
      final puzzle = simplePuzzle();
      puzzle.variables['Z'] = Variable('Z', {1, 2, 3});
      final global = _CountingConstraint();
      final scoped = _CountingConstraint({'Z'});
      puzzle.puzzleConstraints.addAll([global, scoped]);

      Solver(puzzle).solve();

      expect(scoped.calls, greaterThan(0));
      expect(global.calls, greaterThan(scoped.calls));
    });
  });
}
