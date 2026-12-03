import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/ordering_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

/// Stage 4 fixture: forward/backward ordering propagation.
///
/// Initially both clues are {1, 2, 3}. With 1A < 2A the forward pass removes 1
/// from 2A and the backward pass removes 3 from 1A. The final domains are
/// {1, 2} and {2, 3}; the variables follow through their expressions.
PuzzleDefinition orderingFixture() {
  return PuzzleDefinition(
    name: 'SolverV2 ordering fixture',
    grids: {'main': Grid(1, 1)},
    entries: {},
    clues: {
      '1A': Clue('1A', [ExpressionConstraint('A')]),
      '2A': Clue('2A', [ExpressionConstraint('B')]),
    },
    variables: {
      'A': Variable('A', {1, 2, 3}),
      'B': Variable('B', {1, 2, 3}),
    },
    orderingConstraints: [
      OrderingConstraint(ids: ['1A', '2A']),
    ],
  );
}
