import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/distinct_constraint.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

/// Stage 3 fixture: all-different propagation.
///
/// Clues 2A and 3A both have the domain {4, 5}, so they must consume those two
/// values between them. The N-values-for-N-expressables rule therefore removes
/// 4 and 5 from 4A, leaving {6}. The two-clue permutation is intentionally
/// left unresolved so the test can see the exact pruning.
PuzzleDefinition distinctFixture() {
  return PuzzleDefinition(
    name: 'SolverV2 distinct fixture',
    grids: {'main': Grid(1, 1)},
    entries: {},
    clues: {
      '1A': Clue('1A', [ExpressionConstraint('A')]),
      '2A': Clue('2A', [ExpressionConstraint('B')]),
      '3A': Clue('3A', [ExpressionConstraint('B')]),
      '4A': Clue('4A', [ExpressionConstraint('C')]),
    },
    variables: {
      'A': Variable('A', {1}),
      'B': Variable('B', {4, 5}),
      'C': Variable('C', {4, 5, 6}),
    },
    distinctConstraint: DistinctConstraint(
      allClues: true,
      allEntries: false,
      allVariables: false,
    ),
  );
}
