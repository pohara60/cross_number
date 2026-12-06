/*
ABCDE by Nod

A, B, C, D and E are five primes such that A < B < C < D < E. The normal
rules of algebra apply, all entries are distinct and no entry starts with zero.

Lessons learned
- The puzzle solves without a variable ordering constraint.
- It solves faster when the ordering constraint is enabled.
*/

// ignore_for_file: unused_import

import 'dart:math';

import 'package:crossnumber/src/expressions/generators.dart';
import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/ordering_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

PuzzleDefinition abcde() {
  // ABCDE by Nod
  //
  // A, B, C, D and E are five primes such that A < B < C < D < E. The normal
  // rules of algebra apply, all entries are distinct and no entry starts with
  // zero.

  var gridString = [
    '+--+--+--+--+--+--+--+',
    '|1 :  :2 :3 |4 |5 :6 |',
    '+::+--+::+::+::+::+::+',
    '|7 :8 :  |9 :  |10:  |',
    '+--+::+::+::+::+::+::+',
    '|11:  :  :  |12:  |  |',
    '+--+::+--+--+::+--+::+',
    '|13:  :14:  |15:16:  |',
    '+::+--+::+--+--+::+--+',
    '|  |17:  |18:19:  :  |',
    '+::+::+::+::+::+::+--+',
    '|20:  |21:  |22:  :23|',
    '+::+::+::+::+::+--+::+',
    '|24:  |  |25:  :  :  |',
    '+--+--+--+--+--+--+--+',
  ];

  final variableValues = getPrimeValues(2, 1097);

  final puzzle = PuzzleDefinition.fromString(
    name: 'ABCDE',
    gridString: gridString.join('\n'),
    orderingConstraints: [OrderingConstraint(allVariables: true)],
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'A*B + B*D')]),
      'A5': Entry(id: 'A5', constraints: [ExpressionConstraint(r'B + C')]),
      'A7': Entry(id: 'A7', constraints: [ExpressionConstraint(r'D - C')]),
      'A9': Entry(id: 'A9', constraints: [ExpressionConstraint(r'A*B - E')]),
      'A10': Entry(id: 'A10', constraints: [ExpressionConstraint(r'B + B')]),
      'A11': Entry(id: 'A11', constraints: [ExpressionConstraint(r'C*D - A')]),
      'A12': Entry(id: 'A12', constraints: [ExpressionConstraint(r'A + B')]),
      'A13': Entry(id: 'A13', constraints: [ExpressionConstraint(r'A + C*D')]),
      'A15': Entry(id: 'A15', constraints: [ExpressionConstraint(r'E + E')]),
      'A17': Entry(id: 'A17', constraints: [ExpressionConstraint(r'B + C - A')]),
      'A18': Entry(id: 'A18', constraints: [ExpressionConstraint(r'B*D - C')]),
      'A20': Entry(id: 'A20', constraints: [ExpressionConstraint(r'C + C + C')]),
      'A21': Entry(id: 'A21', constraints: [ExpressionConstraint(r'A + A + A')]),
      'A22': Entry(id: 'A22', constraints: [ExpressionConstraint(r'C + D - A')]),
      'A24': Entry(id: 'A24', constraints: [ExpressionConstraint(r'B + B + B')]),
      'A25': Entry(id: 'A25', constraints: [ExpressionConstraint(r'B*E - D')]),
      'D1': Entry(id: 'D1', constraints: [ExpressionConstraint(r'C')]),
      'D2': Entry(id: 'D2', constraints: [ExpressionConstraint(r'C + D')]),
      'D3': Entry(id: 'D3', constraints: [ExpressionConstraint(r'D + B*C')]),
      'D4': Entry(id: 'D4', constraints: [ExpressionConstraint(r'B*D + C*D')]),
      'D5': Entry(id: 'D5', constraints: [ExpressionConstraint(r'D + A*B')]),
      'D6': Entry(id: 'D6', constraints: [ExpressionConstraint(r'B + C*D')]),
      'D8': Entry(id: 'D8', constraints: [ExpressionConstraint(r'A + D')]),
      'D13': Entry(id: 'D13', constraints: [ExpressionConstraint(r'C*D - B')]),
      'D14': Entry(id: 'D14', constraints: [ExpressionConstraint(r'E + B*D')]),
      'D16': Entry(id: 'D16', constraints: [ExpressionConstraint(r'B*C - A')]),
      'D17': Entry(id: 'D17', constraints: [ExpressionConstraint(r'C + E - B')]),
      'D18': Entry(id: 'D18', constraints: [ExpressionConstraint(r'A + E - C')]),
      'D19': Entry(id: 'D19', constraints: [ExpressionConstraint(r'E - A')]),
      'D23': Entry(id: 'D23', constraints: [ExpressionConstraint(r'A + A')]),
    },
    clues: {},
    variables: {
      for (final letter in ['A', 'B', 'C', 'D', 'E']) letter: Variable(letter, Set.from(variableValues)),
    },
  );

  setAnswers(puzzle);
  return puzzle;
}

Set<int> getPrimeValues(int min, int max) {
  final generator = GeneratorRegistry().get('prime') as PrimeGenerator;
  return generator.getValues(min, max).toSet();
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 3818;
  puzzle.entries['A5']!.answer = 54;
  puzzle.entries['A7']!.answer = 118;
  puzzle.entries['A9']!.answer = 60;
  puzzle.entries['A10']!.answer = 46;
  puzzle.entries['A11']!.answer = 4602;
  puzzle.entries['A12']!.answer = 40;
  puzzle.entries['A13']!.answer = 4636;
  puzzle.entries['A15']!.answer = 662;
  puzzle.entries['A17']!.answer = 37;
  puzzle.entries['A18']!.answer = 3396;
  puzzle.entries['A20']!.answer = 93;
  puzzle.entries['A21']!.answer = 51;
  puzzle.entries['A22']!.answer = 163;
  puzzle.entries['A24']!.answer = 69;
  puzzle.entries['A25']!.answer = 7464;
  puzzle.entries['D1']!.answer = 31;
  puzzle.entries['D2']!.answer = 180;
  puzzle.entries['D3']!.answer = 862;
  puzzle.entries['D4']!.answer = 8046;
  puzzle.entries['D5']!.answer = 540;
  puzzle.entries['D6']!.answer = 4642;
  puzzle.entries['D8']!.answer = 166;
  puzzle.entries['D13']!.answer = 4596;
  puzzle.entries['D14']!.answer = 3758;
  puzzle.entries['D16']!.answer = 696;
  puzzle.entries['D17']!.answer = 339;
  puzzle.entries['D18']!.answer = 317;
  puzzle.entries['D19']!.answer = 314;
  puzzle.entries['D23']!.answer = 34;
}
