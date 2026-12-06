/*
Letters

Letters puzzles use a grid with across and down expressions. The letters are
distinct numbers in the range 1 to 9, and entries cannot start with zero.

Lessons learned
- No additional lessons recorded.
*/

// ignore_for_file: unused_import

import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

PuzzleDefinition letters() {
  // Letters by Nod
  //
  // The letters are distinct numbers in the range 1 to 9. Grid entries cannot
  // start with 0 and all entries are distinct.

  var gridString = [
    '+--+--+--+--+--+--+',
    '|1 :2 |3 |4 :5 |6 |',
    '+:::::::::::::::::+',
    '|  |7 :  :  |8 :  |',
    '+::::::--+::|:::::+',
    '|9 :  :10|  |11:  |',
    '+-----+::|::+-----+',
    '|12:13|  |14:15:16|',
    '+:::::|::+--::::::+',
    '|17:  |18:19:  |  |',
    '+:::::|::::::::|::+',
    '|  |20:  |  |21:  |',
    '+--+--+--+--+--+--+',
  ];

  final values = List.generate(9, (index) => index + 1).toSet();

  final puzzle = PuzzleDefinition.fromString(
    name: 'Letters',
    gridString: gridString.join('\n'),
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'R*(A+P)')]),
      'A4': Entry(id: 'A4', constraints: [ExpressionConstraint(r'D*(U+E)')]),
      'A7': Entry(id: 'A7', constraints: [ExpressionConstraint(r'P*E*E*P*E-R+S+((E-Y+E)/S)')]),
      'A8': Entry(id: 'A8', constraints: [ExpressionConstraint(r'P*U*P*A*S')]),
      'A9': Entry(id: 'A9', constraints: [ExpressionConstraint(r'(S*T-R+A-Y)*E*D')]),
      'A11': Entry(id: 'A11', constraints: [ExpressionConstraint(r'A*S*P')]),
      'A12': Entry(id: 'A12', constraints: [ExpressionConstraint(r'P*U*P*P*Y')]),
      'A14': Entry(id: 'A14', constraints: [ExpressionConstraint(r'S*Y*(R*U+P+S)')]),
      'A17': Entry(id: 'A17', constraints: [ExpressionConstraint(r'Y*E+S')]),
      'A18': Entry(id: 'A18', constraints: [ExpressionConstraint(r'S*(U*S*S*E+D)')]),
      'A20': Entry(id: 'A20', constraints: [ExpressionConstraint(r'T*E+(D/D)*Y')]),
      'A21': Entry(id: 'A21', constraints: [ExpressionConstraint(r'(P*E*P*P/E+R)*E+D')]),
      'D1': Entry(id: 'D1', constraints: [ExpressionConstraint(r'Y*(E+(A+S)*T-S)')]),
      'D2': Entry(id: 'D2', constraints: [ExpressionConstraint(r'S*E*E*S-(P+E+A+R)*S')]),
      'D3': Entry(id: 'D3', constraints: [ExpressionConstraint(r'P*R*Y')]),
      'D4': Entry(id: 'D4', constraints: [ExpressionConstraint(r'Y*A*Y*A+D+A+D-A+S')]),
      'D5': Entry(id: 'D5', constraints: [ExpressionConstraint(r'P*R+Y+E*Y*E')]),
      'D6': Entry(id: 'D6', constraints: [ExpressionConstraint(r'D*A*Y*S-(T+A)*U')]),
      'D10': Entry(id: 'D10', constraints: [ExpressionConstraint(r'Y*E*S*T*E-R*(D+A-Y)-S')]),
      'D12': Entry(id: 'D12', constraints: [ExpressionConstraint(r'E*Y*E-S*P*Y+P*U*D')]),
      'D13': Entry(id: 'D13', constraints: [ExpressionConstraint(r'E*R*R')]),
      'D15': Entry(id: 'D15', constraints: [ExpressionConstraint(r'R*A*T+E*S')]),
      'D16': Entry(id: 'D16', constraints: [ExpressionConstraint(r'D*R*E*Y-T*U+P')]),
      'D19': Entry(id: 'D19', constraints: [ExpressionConstraint(r'R*A*P')]),
    },
    clues: {},
    variables: {
      for (final letter in ['A', 'D', 'E', 'P', 'R', 'S', 'T', 'U', 'Y']) letter: Variable(letter, Set.from(values)),
    },
  );

  setAnswers(puzzle);
  return puzzle;
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 63;
  puzzle.entries['A4']!.answer = 21;
  puzzle.entries['A7']!.answer = 123;
  puzzle.entries['A8']!.answer = 64;
  puzzle.entries['A9']!.answer = 465;
  puzzle.entries['A11']!.answer = 32;
  puzzle.entries['A12']!.answer = 12;
  puzzle.entries['A14']!.answer = 456;
  puzzle.entries['A17']!.answer = 34;
  puzzle.entries['A18']!.answer = 652;
  puzzle.entries['A20']!.answer = 51;
  puzzle.entries['A21']!.answer = 43;
  puzzle.entries['D1']!.answer = 654;
  puzzle.entries['D2']!.answer = 316;
  puzzle.entries['D3']!.answer = 42;
  puzzle.entries['D4']!.answer = 2314;
  puzzle.entries['D5']!.answer = 163;
  puzzle.entries['D6']!.answer = 542;
  puzzle.entries['D10']!.answer = 5361;
  puzzle.entries['D12']!.answer = 132;
  puzzle.entries['D13']!.answer = 245;
  puzzle.entries['D15']!.answer = 524;
  puzzle.entries['D16']!.answer = 613;
  puzzle.entries['D19']!.answer = 56;
}
