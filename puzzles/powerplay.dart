/*
Power Play

Usual conventions apply: no duplicate entries and no leading zeros.

Lessons learned
- No additional lessons recorded.
*/

// ignore_for_file: unused_import

import 'package:crossnumber/src/expressions/monadic.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

PuzzleDefinition powerplay() {
  // Power Play
  //
  // Usual conventions apply: no duplicate entries and no leading zeros.

  var gridString = [
    '+--+--+--+--+--+',
    '|1 :2 :  :3 :4 |',
    '+::+::+--+::+::+',
    '|5 :  |6 |7 :  |',
    '+::+::+::+::+::+',
    '|8 :  :  :  :  |',
    '+--+--+--+--+--+',
  ];

  registerPowers();

  final puzzle = PuzzleDefinition.fromString(
    name: 'PowerPlay',
    gridString: gridString.join('\n'),
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'#square')]),
      'A5': Entry(id: 'A5', constraints: [ExpressionConstraint(r'#square')]),
      'A7': Entry(id: 'A7', constraints: [ExpressionConstraint(r'#square')]),
      'A8': Entry(id: 'A8', constraints: [ExpressionConstraint(r'$powers D6')]),
      'D1': Entry(id: 'D1', constraints: [ExpressionConstraint(r'#square')]),
      'D2': Entry(id: 'D2', constraints: [ExpressionConstraint(r'#square')]),
      'D3': Entry(id: 'D3', constraints: [ExpressionConstraint(r'#triangular')]),
      'D4': Entry(id: 'D4', constraints: [ExpressionConstraint(r'#triangular')]),
      'D6': Entry(id: 'D6', constraints: [ExpressionConstraint(r'#triangular')]),
    },
    clues: {},
    variables: {},
  );

  setAnswers(puzzle);
  return puzzle;
}

void registerPowers() {
  MonadicFunctionRegistry().registerFunction(
    'powers',
    (values, {int? min, int? max}) {
      final results = <int>[];
      for (final value in values) {
        if (value <= 1) continue;
        var power = value * value;
        while (power <= (max ?? 100000)) {
          if (power >= (min ?? 1)) results.add(power);
          power *= value;
        }
      }
      return results..sort();
    },
    MonadicMaxOp.square,
  );
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 11449;
  puzzle.entries['A5']!.answer = 49;
  puzzle.entries['A7']!.answer = 64;
  puzzle.entries['A8']!.answer = 46656;
  puzzle.entries['D1']!.answer = 144;
  puzzle.entries['D2']!.answer = 196;
  puzzle.entries['D3']!.answer = 465;
  puzzle.entries['D4']!.answer = 946;
  puzzle.entries['D6']!.answer = 36;
}
