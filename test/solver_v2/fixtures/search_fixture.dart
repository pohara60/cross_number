import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/ordering_constraint.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

/// A leaf-only constraint used by the search fixture.
///
/// It deliberately does no propagation. Search must assign `A` and `B` before
/// the constraint can decide whether the branch is a solution.
class SumEqualsConstraint extends PuzzleConstraintBase {
  final int total;

  SumEqualsConstraint(this.total);

  @override
  Set<String> get scope => {'A', 'B'};

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    final a = puzzle.variables['A']!.solution;
    final b = puzzle.variables['B']!.solution;
    return a != null && b != null && a + b == total;
  }
}

/// Stage 5 fixture: generic backtracking search.
///
/// Propagation leaves `A` as {1, 2} and `B` as {2, 3} because of the ordering
/// constraint. With [requireSum] the leaf-only sum constraint makes `A = 1`,
/// `B = 3` the unique solution. Without it the ordering admits three solutions:
/// (1, 2), (1, 3) and (2, 3), which exercises exhaustive search and solution
/// counting.
PuzzleDefinition searchFixture({bool requireSum = false}) {
  return PuzzleDefinition(
    name: 'SolverV2 search fixture',
    grids: {'main': Grid(1, 2)},
    entries: {
      'A1': Entry(
        id: 'A1',
        row: 0,
        col: 0,
        length: 2,
        orientation: EntryOrientation.across,
        clueId: '1A',
      ),
    },
    clues: {
      '1A': Clue('1A', [ExpressionConstraint('10 * A + B')]),
    },
    variables: {
      'A': Variable('A', {1, 2, 3}),
      'B': Variable('B', {1, 2, 3}),
    },
    orderingConstraints: [
      OrderingConstraint(ids: ['A', 'B']),
    ],
    puzzleConstraints: requireSum ? [SumEqualsConstraint(4)] : const [],
  );
}
