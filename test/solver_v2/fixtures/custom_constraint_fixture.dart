import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

/// A puzzle constraint used by the SolverV2 stage fixture.
///
/// It keeps only even values of `A`. The scope is deliberately set so the test
/// also exercises the engine's scoped skipping.
class EvenVariableConstraint extends PuzzleConstraintBase {
  @override
  Set<String> get scope => {'A'};

  @override
  (bool consistent, bool updated) propagate(PuzzleDefinition puzzle, {bool trace = false}) {
    final variable = puzzle.variables['A']!;
    final filtered = variable.possibleValues.where((value) => value.isEven).toSet();
    if (filtered.length == variable.possibleValues.length) {
      return (true, false);
    }
    variable.possibleValues = filtered;
    return (filtered.isNotEmpty, true);
  }

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    return puzzle.variables['A']!.possibleValues.every((value) => value.isEven);
  }
}

/// Stage 7 fixture: custom puzzle constraint lifecycle and scoped propagation.
///
/// With the constraint, `A` is pruned from {1, 2, 3, 4} to {2, 4}. Without it,
/// all four values survive. The difference proves the constraint ran.
PuzzleDefinition customConstraintFixture({bool withConstraint = true}) {
  return PuzzleDefinition(
    name: 'SolverV2 custom constraint fixture',
    grids: {'main': Grid(1, 1)},
    entries: {},
    clues: {
      '1A': Clue('1A', [ExpressionConstraint('A')]),
    },
    variables: {
      'A': Variable('A', {1, 2, 3, 4}),
    },
    puzzleConstraints: withConstraint ? [EvenVariableConstraint()] : const [],
  );
}
