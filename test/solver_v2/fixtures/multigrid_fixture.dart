import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

/// Stage 8 fixture: two grids with a cross-grid reference.
///
/// Both grids have the same layout and one two-digit across entry. The left
/// grid derives its value from the variables; the right grid references the
/// left grid's entry:
///
///     L.A1 = 10*X + Y = 34
///     R.A1 = L.A1 + 2 = 36
///
/// With [crossGrid] false the right grid has no expression, so propagation
/// cannot finish and the fixture proves the cross-grid constraint does work.
PuzzleDefinition multigridFixture({bool crossGrid = true}) {
  final gridString = [
    '+--+--+',
    '|1 :  |',
    '+--+--+',
  ].join('\n');

  return PuzzleDefinition.fromString(
    name: 'SolverV2 multigrid fixture',
    gridString: gridString,
    gridNames: ['L', 'R'],
    entries: {
      'L.A1': Entry(
        id: 'L.A1',
        constraints: [ExpressionConstraint('10*X+Y')],
      ),
      'R.A1': Entry(
        id: 'R.A1',
        constraints: crossGrid ? [ExpressionConstraint('L.A1+2')] : const [],
      ),
    },
    clues: {},
    variables: {
      'X': Variable('X', {3}),
      'Y': Variable('Y', {4}),
    },
  );
}
