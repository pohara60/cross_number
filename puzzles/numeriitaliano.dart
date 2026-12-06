/*
Numeri in Italiano by Moog

The letters represent the numbers 1 to 13 inclusive in some order, with the
same letter representing the same number throughout. The square-root sign
applies to the letter immediately after it. No entry starts with zero and all
entries are distinct.

Lessons learned
- Parentheses are needed for exponents, for example (O^T)(T^O).
*/

// ignore_for_file: unused_import

import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

PuzzleDefinition numeriItaliano() {
  // Numeri in Italiano by Moog
  //
  // The letters represent the numbers 1 to 13 inclusive in some order. The
  // square-root sign applies to the letter immediately after it. No entry
  // starts with zero and all entries are distinct.

  var gridString = [
    '+--+--+--+--+--+',
    '|1 :2 |3 :4 :5 |',
    '+--+::+--+::+::+',
    '|6 |7 :  :  |  |',
    '+::+::+--+--+::+',
    '|8 :  :  :9 :  |',
    '+::+--+--+::+::+',
    '|  |10:  :  |  |',
    '+::+::+--+::+--+',
    '|11:  :  |12:  |',
    '+--+--+--+--+--+',
  ];

  final values = List.generate(13, (index) => index + 1).toSet();

  final puzzle = PuzzleDefinition.fromString(
    name: 'NumeriItaliano',
    gridString: gridString.join('\n'),
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'U*N*O')]),
      'A3': Entry(id: 'A3', constraints: [ExpressionConstraint(r'T^R - $squareroot E')]),
      'A7': Entry(id: 'A7', constraints: [ExpressionConstraint(r'S*E + T + T + E')]),
      'A8': Entry(id: 'A8', constraints: [ExpressionConstraint(r'(O^T)*(T^O)')]),
      'A10': Entry(id: 'A10', constraints: [ExpressionConstraint(r'D*(I+E)*C + I')]),
      'A11': Entry(id: 'A11', constraints: [ExpressionConstraint(r'(U*(N^D)+I)*C*I')]),
      'A12': Entry(id: 'A12', constraints: [ExpressionConstraint(r'D*O + D + I*C - I')]),
      'D2': Entry(id: 'D2', constraints: [ExpressionConstraint(r'D*U*E')]),
      'D4': Entry(id: 'D4', constraints: [ExpressionConstraint(r'Q*U + A + T - T + R - O')]),
      'D5': Entry(id: 'D5', constraints: [ExpressionConstraint(r'C*I*N*Q*U*E')]),
      'D6': Entry(id: 'D6', constraints: [ExpressionConstraint(r'S*E*I')]),
      'D9': Entry(id: 'D9', constraints: [ExpressionConstraint(r'(-N+O)*V*E')]),
      'D10': Entry(id: 'D10', constraints: [ExpressionConstraint(r'D*I - ($squareroot E)*C + I')]),
    },
    clues: {},
    variables: {
      for (final letter in ['A', 'C', 'D', 'E', 'I', 'N', 'O', 'Q', 'R', 'S', 'T', 'U', 'V'])
        letter: Variable(letter, Set.from(values)),
    },
  );

  setAnswers(puzzle);
  return puzzle;
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 32;
  puzzle.entries['A3']!.answer = 125;
  puzzle.entries['A7']!.answer = 121;
  puzzle.entries['A8']!.answer = 16384;
  puzzle.entries['A10']!.answer = 611;
  puzzle.entries['A11']!.answer = 825;
  puzzle.entries['A12']!.answer = 98;
  puzzle.entries['D2']!.answer = 216;
  puzzle.entries['D4']!.answer = 21;
  puzzle.entries['D5']!.answer = 5940;
  puzzle.entries['D6']!.answer = 1188;
  puzzle.entries['D9']!.answer = 819;
  puzzle.entries['D10']!.answer = 62;
}
