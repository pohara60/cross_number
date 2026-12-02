/*
# NrenN Puzzle Solver

## Puzzle

NrenN by Nod
Crossnumber Quarterly Issue 34, page 10

Entries are either clue answers multiplied by their reverse or clue answers added
to their reverse. For example, if the answer to 1ac = 23 then the entry at 1ac is
736 or 55, if the answer to 3dn = 7 then the entry at 3dn = 49 or 14. Letters in
the clues stand for eight distinct prime numbers below 100 to be determined.
Normal rules of algebra apply, there are no leading zeros in answers or entries
and entries are distinct.

```+--+--+--+--+--+--+--+
|1 :2 :3 :4 |5 :6 :  |
+--+::+::+::+::+::+--+
|7 :  :  |8 :  :  :9 |
+::+::+::+::+::+::+::+
|10:  :  :  |11:  :  |
+::+::+--+--+::+--+::+
|  |12:13:  :  :14|  |
+::+--+::+--+--+::+::+
|15:16:  |17:18:  :  |
+::+::+::+::+::+::+::+
|19:  :  :  |20:  :  |
+--+::+::+::+::+::+--+
|21:  :  |22:  :  :  |
+--+--+--+--+--+--+--+

Across
1  CCD        [4]    5  B          [3]    7  BC + F     [3]
8  G          [4]    10 DH         [4]    11 E + F + G  [3]
12 EF         [5]    15 DH + EF    [3]    17 A + C + F  [4]
19 A + E + G  [4]    20 AD - E     [3]    21 G          [3]
22 C + F      [4]

Down
2  A + B + E       [4]    3  H(B - F) - G  [3]    4  AH + B    [3]
5  G - E           [4]    6  FH            [3]    7  A(D + H)  [5]
9  H(C + G)        [5]    13 F             [4]    14 AC       [4]
16 ACE + G         [3]    17 D(A - H)      [3]    18 H(G - C)  [3]
```

## Solution

```
```

## Lessons Learned

- Each entry is a transformation of an algebraic answer: answer plus its
  reverse, or answer times its reverse. The entry length selects the transform.
- A puzzle-local `$nren` monadic does the transformation and filters by the
  entry's digit range.
 */

import 'package:crossnumber/src/expressions/monadic.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

PuzzleDefinition nrenN() {
  var gridString = [
    '+--+--+--+--+--+--+--+',
    '|1 :2 :3 :4 |5 :6 :  |',
    '+--+::+::+::+::+::+--+',
    '|7 :  :  |8 :  :  :9 |',
    '+::+::+::+::+::+::+::+',
    '|10:  :  :  |11:  :  |',
    '+::+::+--+--+::+--+::+',
    '|  |12:13:  :  :14|  |',
    '+::+--+::+--+--+::+::+',
    '|15:16:  |17:18:  :  |',
    '+::+::+::+::+::+::+::+',
    '|19:  :  :  |20:  :  |',
    '+--+::+::+::+::+::+--+',
    '|21:  :  |22:  :  :  |',
    '+--+--+--+--+--+--+--+',
  ];

  const answers = <String, String>{
    'A1': 'C*C*D',
    'A5': 'B',
    'A7': 'B*C + F',
    'A8': 'G',
    'A10': 'D*H',
    'A11': 'E + F + G',
    'A12': 'E*F',
    'A15': 'D*H + E*F',
    'A17': 'A + C + F',
    'A19': 'A + E + G',
    'A20': 'A*D - E',
    'A21': 'G',
    'A22': 'C + F',
    'D2': 'A + B + E',
    'D3': 'H*(B - F) - G',
    'D4': 'A*H + B',
    'D5': 'G - E',
    'D6': 'F*H',
    'D7': 'A*(D + H)',
    'D9': 'H*(C + G)',
    'D13': 'F',
    'D14': 'A*C',
    'D16': 'A*C*E + G',
    'D17': 'D*(A - H)',
    'D18': 'H*(G - C)',
  };

  registerPuzzleFunctions();

  final puzzle = PuzzleDefinition.fromString(
    name: 'NrenN',
    gridString: gridString.join('\n'),
    entries: {
      for (final MapEntry(key: id, value: answer) in answers.entries)
        id: Entry(id: id, constraints: [ExpressionConstraint('\$nren ($answer)')]),
    },
    clues: {},
    variables: {
      for (final id in 'ABCDEFGH'.split(''))
        id: Variable(id, {
          2,
          3,
          5,
          7,
          11,
          13,
          17,
          19,
          23,
          29,
          31,
          37,
          41,
          43,
          47,
          53,
          59,
          61,
          67,
          71,
          73,
          79,
          83,
          89,
          97,
        }),
    },
  );

  setAnswers(puzzle);

  return puzzle;
}

void registerPuzzleFunctions() {
  final MonadicFunctionRegistry monadicFunctionRegistry = MonadicFunctionRegistry();
  monadicFunctionRegistry.registerFunction('nren', (values, {int? min, int? max}) {
    final results = <int>{};
    for (final value in values) {
      final reversed = reverse(value);
      for (final candidate in [value + reversed, value * reversed]) {
        if ((min == null || candidate >= min) && (max == null || candidate <= max)) {
          results.add(candidate);
        }
      }
    }
    return results.toList()..sort();
  }, MonadicMaxOp.limit);
}

void setAnswers(PuzzleDefinition puzzle) {
  // Published answers, from the solution notes in Issue 35.
  const letters = <String, int>{
    'A': 17,
    'B': 79,
    'C': 2,
    'D': 11,
    'E': 3,
    'F': 37,
    'G': 29,
    'H': 5,
  };
  for (final MapEntry(key: id, value: answer) in letters.entries) {
    puzzle.variables[id]!.answer = answer;
  }

  const entries = <String, int>{
    'A1': 1936,
    'A5': 176,
    'A7': 786,
    'A8': 2668,
    'A10': 3025,
    'A11': 165,
    'A12': 12321,
    'A15': 827,
    'A17': 3640,
    'A19': 4606,
    'A20': 665,
    'A21': 121,
    'A22': 3627,
    'D2': 9801,
    'D3': 362,
    'D4': 625,
    'D5': 1612,
    'D6': 766,
    'D7': 73984,
    'D9': 85405,
    'D13': 2701,
    'D14': 1462,
    'D16': 262,
    'D17': 363,
    'D18': 666,
  };
  for (final MapEntry(key: id, value: answer) in entries.entries) {
    puzzle.entries[id]!.answer = answer;
  }
}
