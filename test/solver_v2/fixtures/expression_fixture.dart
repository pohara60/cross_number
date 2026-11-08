import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

/// Stage 1 fixture: expression propagation, variable correlation and a
/// unique answer.
///
/// The two clues share `A`, so `PuzzleDefinition.findExpressableGroups` puts
/// them in one group. The equation only holds when `A` is 3.
PuzzleDefinition expressionFixture() {
  return PuzzleDefinition(
    name: 'SolverV2 expression fixture',
    grids: {'main': Grid(1, 1)},
    entries: {},
    clues: {
      '1A': Clue('1A', [ExpressionConstraint('A * A = A + 6')]),
      '2A': Clue('2A', [ExpressionConstraint('A + 100')]),
    },
    variables: {
      'A': Variable('A', {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}),
    },
  );
}
