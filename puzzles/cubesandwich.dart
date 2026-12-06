/*
Cube Sandwich

Usual conventions apply: no duplicate entries and no leading zeros.

Lessons learned
- No additional lessons recorded.
*/

// ignore_for_file: unused_import

import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

PuzzleDefinition cubesandwich() {
  // Cube Sandwich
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

  final puzzle = PuzzleDefinition.fromString(
    name: 'CubeSandwich',
    gridString: gridString.join('\n'),
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'#cube')]),
      'A5': Entry(id: 'A5'),
      'A7': Entry(id: 'A7'),
      'A8': Entry(id: 'A8', constraints: [ExpressionConstraint(r'#cube')]),
      'D1': Entry(id: 'D1', constraints: [ExpressionConstraint(r'#triangular')]),
      'D2': Entry(id: 'D2', constraints: [ExpressionConstraint(r'#square')]),
      'D3': Entry(id: 'D3', constraints: [ExpressionConstraint(r'#triangular')]),
      'D4': Entry(id: 'D4', constraints: [ExpressionConstraint(r'#triangular')]),
      'D6': Entry(id: 'D6', constraints: [ExpressionConstraint(r'$reverse(A5 + A7)')]),
    },
    clues: {},
    variables: {},
  );

  setAnswers(puzzle);
  return puzzle;
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 21952;
  puzzle.entries['A5']!.answer = 36;
  puzzle.entries['A7']!.answer = 25;
  puzzle.entries['A8']!.answer = 19683;
  puzzle.entries['D1']!.answer = 231;
  puzzle.entries['D2']!.answer = 169;
  puzzle.entries['D3']!.answer = 528;
  puzzle.entries['D4']!.answer = 253;
  puzzle.entries['D6']!.answer = 16;
}
