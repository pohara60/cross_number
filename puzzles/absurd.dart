/*
Absurd by Nod

Letters in the clues stand for 11 distinct prime numbers below 100. The clue
a, b, c, d gives the entry (a + sqrt(b)) * (c - sqrt(d)). Entries are distinct
and do not start with zero.

Lessons learned
- Added the Absurd puzzle; the difference-of-squares simplification is used
  directly in the entries.
*/

// ignore_for_file: unused_import

import 'package:crossnumber/src/expressions/generators.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

PuzzleDefinition absurd() {
  // Absurd by Nod
  //
  // Letters in the clues stand for 11 distinct prime numbers below 100. The
  // clue a, b, c, d gives the entry (a + sqrt(b)) * (c - sqrt(d)). Entries are
  // distinct and do not start with zero.

  var gridString = [
    '+--+--+--+--+--+',
    '|1 :2 |3 :4 :5 |',
    '+::+::+--+::+::+',
    '|6 :  :7 :  |  |',
    '+::+--+::+::+--+',
    '|  |8 :  :  |9 |',
    '+--+::+::+--+::+',
    '|10|11:  :12:  |',
    '+::+::+--+::+::+',
    '|13:  :  |14:  |',
    '+--+--+--+--+--+',
  ];

  final primeGenerator = GeneratorRegistry().get('prime') as PrimeGenerator;
  final primes = primeGenerator.getValues(2, 97).toSet();

  final puzzle = PuzzleDefinition.fromString(
    name: 'Absurd',
    gridString: gridString.join('\n'),
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'H*H - D')]),
      'A3': Entry(id: 'A3', constraints: [ExpressionConstraint(r'D*D - I')]),
      'A6': Entry(id: 'A6', constraints: [ExpressionConstraint(r'F*F - F')]),
      'A8': Entry(id: 'A8', constraints: [ExpressionConstraint(r'J*J - K')]),
      'A11': Entry(id: 'A11', constraints: [ExpressionConstraint(r'K*K - J')]),
      'A13': Entry(id: 'A13', constraints: [ExpressionConstraint(r'J*J - D')]),
      'A14': Entry(id: 'A14', constraints: [ExpressionConstraint(r'H*H - H')]),
      'D1': Entry(id: 'D1', constraints: [ExpressionConstraint(r'B*B - B')]),
      'D2': Entry(id: 'D2', constraints: [ExpressionConstraint(r'A*A - E')]),
      'D4': Entry(id: 'D4', constraints: [ExpressionConstraint(r'B*B - K')]),
      'D5': Entry(id: 'D5', constraints: [ExpressionConstraint(r'A*A - I')]),
      'D7': Entry(id: 'D7', constraints: [ExpressionConstraint(r'D*D - G')]),
      'D8': Entry(id: 'D8', constraints: [ExpressionConstraint(r'J*J - J')]),
      'D9': Entry(id: 'D9', constraints: [ExpressionConstraint(r'D*D - F')]),
      'D10': Entry(id: 'D10', constraints: [ExpressionConstraint(r'H*H - C')]),
      'D12': Entry(id: 'D12', constraints: [ExpressionConstraint(r'A*A - F')]),
    },
    clues: {},
    variables: {
      for (final letter in ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K'])
        letter: Variable(letter, Set.from(primes)),
    },
  );

  setAnswers(puzzle);
  return puzzle;
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 32;
  puzzle.entries['A3']!.answer = 236;
  puzzle.entries['A6']!.answer = 4422;
  puzzle.entries['A8']!.answer = 800;
  puzzle.entries['A11']!.answer = 1652;
  puzzle.entries['A13']!.answer = 824;
  puzzle.entries['A14']!.answer = 42;
  puzzle.entries['D1']!.answer = 342;
  puzzle.entries['D2']!.answer = 24;
  puzzle.entries['D4']!.answer = 320;
  puzzle.entries['D5']!.answer = 68;
  puzzle.entries['D7']!.answer = 206;
  puzzle.entries['D8']!.answer = 812;
  puzzle.entries['D9']!.answer = 222;
  puzzle.entries['D10']!.answer = 18;
  puzzle.entries['D12']!.answer = 54;
}
