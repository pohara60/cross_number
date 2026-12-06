/*
The Listener Crossword No 4816 Transformation by Elap

Each clue is a normal algebraic expression for the value to be entered, with
the number of digits given in brackets. The 28 letters stand for different
cubes greater than 1 and less than 100,000. The clues contain only letters,
not digits. Sorted by numeric value, the clue letters give a two-part message:
"bY JUsT SPElLING it" explains how to change each grid digit, and
"By HeAd oF WORD" explains how to replace the result. All grid entries are
different and none starts with zero.

Lessons learned
- No additional lessons recorded.
*/

// ignore_for_file: unused_import

import 'dart:math';

import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

PuzzleDefinition transformation() {
  var gridString = [
    '+--+--+--+--+--+--+--+--+',
    '|1 :2 :3 :4 :5 |6 |7 :8 |',
    '+--+::+::+::+::+::+::+::+',
    '|9 :  :  :  |10:  :  :  |',
    '+::+::+::+--+::+::+::+::+',
    '|11:  :  |12:  :  :  |  |',
    '+::+--+::+::+::+::+::+::+',
    '|  |13:  :  :  |14:  :  |',
    '+::+::+--+::+::+--+::+::+',
    '|15:  :16|17:  :18:  |  |',
    '+::+::+::+::+::+::+--+::+',
    '|  |19:  :  :  |20:21:  |',
    '+::+::+::+::+--+::+::+::+',
    '|22:  :  :  |23:  :  :  |',
    '+::+::+::+::+::+::+::+--+',
    '|24:  |  |25:  :  :  :  |',
    '+--+--+--+--+--+--+--+--+',
  ];

  final cubes = <int>{};
  for (var n = 2; n * n * n < 100000; n++) {
    cubes.add(n * n * n);
  }

  final puzzle = PuzzleDefinition.fromString(
    name: 'Transformation',
    gridString: gridString.join('\n'),
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'T+T+W+y')]),
      'A7': Entry(id: 'A7', constraints: [ExpressionConstraint(r'b+b')]),
      'A9': Entry(id: 'A9', constraints: [ExpressionConstraint(r'I+N')]),
      'A10': Entry(id: 'A10', constraints: [ExpressionConstraint(r'E+S+T+T')]),
      'A11': Entry(id: 'A11', constraints: [ExpressionConstraint(r'D-o-o-Y')]),
      'A12': Entry(id: 'A12', constraints: [ExpressionConstraint(r'i+J-E-E')]),
      'A13': Entry(id: 'A13', constraints: [ExpressionConstraint(r'i+s+s-N')]),
      'A14': Entry(id: 'A14', constraints: [ExpressionConstraint(r'd-e-e-P')]),
      'A15': Entry(id: 'A15', constraints: [ExpressionConstraint(r'b+U+U+Y')]),
      'A17': Entry(id: 'A17', constraints: [ExpressionConstraint(r'B-l-l-s')]),
      'A19': Entry(id: 'A19', constraints: [ExpressionConstraint(r'H-E-l')]),
      'A20': Entry(id: 'A20', constraints: [ExpressionConstraint(r'S-U')]),
      'A22': Entry(id: 'A22', constraints: [ExpressionConstraint(r'U+U+y-E')]),
      'A23': Entry(id: 'A23', constraints: [ExpressionConstraint(r'A-G-G')]),
      'A24': Entry(id: 'A24', constraints: [ExpressionConstraint(r'b+J')]),
      'A25': Entry(id: 'A25', constraints: [ExpressionConstraint(r'D-S-Y')]),
      'D2': Entry(id: 'D2', constraints: [ExpressionConstraint(r'U-b')]),
      'D3': Entry(id: 'D3', constraints: [ExpressionConstraint(r'R-O')]),
      'D4': Entry(id: 'D4', constraints: [ExpressionConstraint(r's+s-T')]),
      'D5': Entry(id: 'D5', constraints: [ExpressionConstraint(r'N*s-J')]),
      'D6': Entry(id: 'D6', constraints: [ExpressionConstraint(r'E+L')]),
      'D7': Entry(id: 'D7', constraints: [ExpressionConstraint(r'Y*Y*Y')]),
      'D8': Entry(id: 'D8', constraints: [ExpressionConstraint(r'B*P+o+o')]),
      'D9': Entry(id: 'D9', constraints: [ExpressionConstraint(r'E*t+E+L')]),
      'D12': Entry(id: 'D12', constraints: [ExpressionConstraint(r'b*F+F+S')]),
      'D13': Entry(id: 'D13', constraints: [ExpressionConstraint(r'J*J+e+ B')]),
      'D16': Entry(id: 'D16', constraints: [ExpressionConstraint(r'i+J')]),
      'D18': Entry(id: 'D18', constraints: [ExpressionConstraint(r'B+J+J-E')]),
      'D21': Entry(id: 'D21', constraints: [ExpressionConstraint(r'P+T-s')]),
      'D23': Entry(id: 'D23', constraints: [ExpressionConstraint(r'U-Y')]),
    },
    clues: {},
    variables: {
      for (final letter in [
        'A',
        'b',
        'B',
        'd',
        'D',
        'e',
        'E',
        'F',
        'G',
        'H',
        'i',
        'I',
        'J',
        'l',
        'L',
        'N',
        'o',
        'O',
        'P',
        'R',
        's',
        'S',
        't',
        'T',
        'U',
        'W',
        'y',
        'Y'
      ])
        letter: Variable(letter, Set.from(cubes)),
    },
  );

  for (final entry in puzzle.entries.values) {
    entry.useLengthRange = true;
  }

  setAnswers(puzzle);
  return puzzle;
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 61987;
  puzzle.entries['A7']!.answer = 16;
  puzzle.entries['A9']!.answer = 6119;
  puzzle.entries['A10']!.answer = 2198;
  puzzle.entries['A11']!.answer = 872;
  puzzle.entries['A12']!.answer = 3896;
  puzzle.entries['A13']!.answer = 2889;
  puzzle.entries['A14']!.answer = 789;
  puzzle.entries['A15']!.answer = 285;
  puzzle.entries['A17']!.answer = 6383;
  puzzle.entries['A19']!.answer = 9836;
  puzzle.entries['A20']!.answer = 387;
  puzzle.entries['A22']!.answer = 9898;
  puzzle.entries['A23']!.answer = 9857;
  puzzle.entries['A24']!.answer = 72;
  puzzle.entries['A25']!.answer = 78968;
  puzzle.entries['D2']!.answer = 117;
  puzzle.entries['D3']!.answer = 9128;
  puzzle.entries['D4']!.answer = 89;
  puzzle.entries['D5']!.answer = 728936;
  puzzle.entries['D6']!.answer = 3197;
  puzzle.entries['D7']!.answer = 19683;
  puzzle.entries['D8']!.answer = 6829877;
  puzzle.entries['D9']!.answer = 6862197;
  puzzle.entries['D12']!.answer = 386387;
  puzzle.entries['D13']!.answer = 28982;
  puzzle.entries['D16']!.answer = 5896;
  puzzle.entries['D18']!.answer = 8389;
  puzzle.entries['D21']!.answer = 856;
  puzzle.entries['D23']!.answer = 98;
}
