import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

void main() {
  test('six-digit expression results are not capped at 99999', () {
    final puzzle = PuzzleDefinition.fromString(
      name: 'six-digit expression',
      gridString: [
        '+--+--+--+--+--+--+',
        '|1 :  :  :  :  :  |',
        '+--+--+--+--+--+--+',
      ].join('\n'),
      entries: {
        'A1': Entry(
          id: 'A1',
          constraints: [ExpressionConstraint(r'N*s-J')],
        ),
      },
      clues: {},
      variables: {
        'N': Variable('N', {3375}),
        's': Variable('s', {216}),
        'J': Variable('J', {64}),
      },
    );
    puzzle.entries['A1']!.useLengthRange = true;
    puzzle.entries['A1']!.answer = 728936;

    final result = SolverV2(puzzle).solve();

    expect(result.consistent, isTrue, reason: result.reason);
    expect(result.solved, isTrue, reason: result.reason);
    expect(result.solutions.first.values['A1'], 728936);
  });
}
