/*
# Ascending Selfies Puzzle Solver

## Puzzle

Ascending Selfies by Oyler
Crossnumber Quarterly Issue 34, page 7

Letters in the clues represent the numbers 1 to 20 inclusive in some order. Clues
are presented in ascending order of their entries. No entry starts with zero and
entries are distinct. The letters in numerical order spell out something that
could be useful in another puzzle.

```+--+--+--+--+--+--+
|1 :2 |3 :4 :  |5 |
+::+::+::+::+--+::+
|6 :  :  |7 :8 :  |
+::+::+--+--+::+::+
|9 :  :10:11|12:  |
+--+::+::+::+::+--+
|13:  |14:  :  :15|
+::+::+--+--+::+::+
|16:  :17|18:  :  |
+::+--+::+::+::+::+
|  |19:  :  |20:  |
+--+--+--+--+--+--+
```

Clues, in ascending order of their entries. The letter before each expression is
the clue's printed label; duplicate labels are allowed.

```text
B   BW                    O   O
W   KW - U                I   GI
N   NV                    A   AK
H   HN                    P   LP + R
V   IRV                   T   NT
O   CO                    B   ABCR
L   ILP                   G   EGR - R
I   INRS                  C   CCV
D   DNU                   K   CKT
V   ISV                   S   NSV
E   EEE                   M   CMMM
R   R^U * U^R             U   R^U * U^R + U + U + U
```

The 24 clue values are ordered, and the grid has 10 two-digit, 10 three-digit,
2 four-digit and 2 five-digit entries. Therefore clues 1-10 are two-digit,
11-20 three-digit, 21-22 four-digit and 23-24 five-digit.

## Solution

```
```

## Lessons Learned

- The printed letter before each clue is the grid entry number it maps to.
  That fixes each letter's domain from the grid: 1/3/13/18 have both a
  2- and 3-digit entry, 9/14 are the 4-digit entries, 2/8 the 5-digit
  entries, and the rest are the 2- or 3-digit-only entry numbers.
- Letters are `Variable`s over 1..20 with the default distinct-variable
  constraint; juxtaposition in the clue text means multiplication.
- Superscripts are exponentiation: `R^U * U^R`.
- When clues are sorted ascending and the grid's entry-length counts are known,
  the sorted clue lengths are fixed by position.
- L and P are symmetric; the stated message breaks the tie.
 */

import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/ordering_constraint.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

PuzzleDefinition ascendingSelfies() {
  var gridString = [
    '+--+--+--+--+--+--+',
    '|1 :2 |3 :4 :  |5 |',
    '+::+::+::+::+--+::+',
    '|6 :  :  |7 :8 :  |',
    '+::+::+--+--+::+::+',
    '|9 :  :10:11|12:  |',
    '+--+::+::+::+::+--+',
    '|13:  |14:  :  :15|',
    '+::+::+--+--+::+::+',
    '|16:  :17|18:  :  |',
    '+::+--+::+::+::+::+',
    '|  |19:  :  |20:  |',
    '+--+--+--+--+--+--+',
  ];

  const clueSpecs = <(String, String, int)>[
    ('C1', r'B*W', 2),
    ('C2', r'O', 2),
    ('C3', r'K*W - U', 2),
    ('C4', r'G*I', 2),
    ('C5', r'N*V', 2),
    ('C6', r'A*K', 2),
    ('C7', r'H*N', 2),
    ('C8', r'L*P + R', 2),
    ('C9', r'I*R*V', 2),
    ('C10', r'N*T', 2),
    ('C11', r'C*O', 3),
    ('C12', r'A*B*C*R', 3),
    ('C13', r'I*L*P', 3),
    ('C14', r'E*G*R - R', 3),
    ('C15', r'I*N*R*S', 3),
    ('C16', r'C*C*V', 3),
    ('C17', r'D*N*U', 3),
    ('C18', r'C*K*T', 3),
    ('C19', r'I*S*V', 3),
    ('C20', r'N*S*V', 3),
    ('C21', r'E*E*E', 4),
    ('C22', r'C*M*M*M', 4),
    ('C23', r'R^U * U^R', 5),
    ('C24', r'R^U * U^R + U + U + U', 5),
  ];

  final puzzle = PuzzleDefinition.fromString(
    name: 'Ascending Selfies',
    gridString: gridString.join('\n'),
    mappingIsKnown: false,
    orderingConstraints: [OrderingConstraint(allClues: true)],
    puzzleConstraints: [AscendingSelfiesConstraint()],
    entries: {},
    clues: {
      for (final (id, expr, length) in clueSpecs) id: Clue(id, [ExpressionConstraint(expr)], length: length),
    },
    variables: {
      for (final id in 'ABCDEGHIKLMNOPRSTUVW'.split(''))
        id: Variable(id, {for (var value = 1; value <= 20; value++) value}),
    },
  );

  setAnswers(puzzle);

  return puzzle;
}

/// Solves the 20-letter permutation before the engine maps clue values to the
/// grid. The expressions give 24 strictly increasing clue values; forward
/// checking on the letter domains is enough to make the mapping tractable.
/// The printed label before each clue, in clue order.
const clueLabels = [
  'B',
  'O',
  'W',
  'I',
  'N',
  'A',
  'H',
  'P',
  'V',
  'T',
  'O',
  'B',
  'L',
  'G',
  'I',
  'C',
  'D',
  'K',
  'V',
  'S',
  'E',
  'M',
  'R',
  'U',
];

/// Derives the letter domains from the grid and the clue list.
///
/// The letter before a clue is the grid entry number that the clue maps to. The
/// grid therefore fixes the possible values for each letter: a label appearing
/// in the 2- and 3-digit clue groups must be a grid number with both a 2-digit
/// and a 3-digit entry (1, 3, 13, 18), a 4-digit-only label must be 9 or 14,
/// and so on.
class AscendingSelfiesConstraint extends PuzzleConstraintBase {
  static const message = 'BRINKCLUMPWAVEDGHOST';
  static const letterIds = [
    'A',
    'B',
    'C',
    'D',
    'E',
    'G',
    'H',
    'I',
    'K',
    'L',
    'M',
    'N',
    'O',
    'P',
    'R',
    'S',
    'T',
    'U',
    'V',
    'W',
  ];

  var _initialised = false;

  @override
  Set<String>? get scope => {
        ...letterIds,
        for (var i = 1; i <= clueLabels.length; i++) 'C$i',
      };

  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {
    if (_initialised) return;
    _initialised = true;

    final lengthsByNumber = <int, Set<int>>{};
    for (final entry in puzzle.entries.values) {
      final number = int.parse(entry.id.substring(1));
      lengthsByNumber.putIfAbsent(number, () => <int>{}).add(entry.length);
    }

    final lengthsByLabel = <String, Set<int>>{};
    for (var i = 0; i < clueLabels.length; i++) {
      lengthsByLabel.putIfAbsent(clueLabels[i], () => <int>{}).add(puzzle.clues['C${i + 1}']!.length!);
    }

    for (final MapEntry(key: label, value: lengths) in lengthsByLabel.entries) {
      final domain = <int>{};
      for (final MapEntry(key: number, value: entryLengths) in lengthsByNumber.entries) {
        if (entryLengths.length == lengths.length && entryLengths.containsAll(lengths)) {
          domain.add(number);
        }
      }
      puzzle.variables[label]!.possibleValues = domain;
    }
  }

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    final seen = <int>{};
    final assignment = <String, int>{};
    for (final id in letterIds) {
      final value = puzzle.variables[id]!.solution;
      if (value == null || !seen.add(value)) return false;
      assignment[id] = value;
    }
    final byValue = {for (final entry in assignment.entries) entry.value: entry.key};
    final text = [for (var value = 1; value <= 20; value++) byValue[value]].join();
    return text == message;
  }
}

void setAnswers(PuzzleDefinition puzzle) {
  // Published answers, from the solution notes in Issue 35.
  const letterValues = <String, int>{
    'A': 12,
    'B': 1,
    'C': 6,
    'D': 15,
    'E': 14,
    'G': 16,
    'H': 17,
    'I': 3,
    'K': 5,
    'L': 7,
    'M': 9,
    'N': 4,
    'O': 18,
    'P': 10,
    'R': 2,
    'S': 19,
    'T': 20,
    'U': 8,
    'V': 13,
    'W': 11,
  };
  for (final MapEntry(key: id, value: answer) in letterValues.entries) {
    puzzle.variables[id]!.answer = answer;
  }

  const clueAnswers = <String, int>{
    'C1': 11,
    'C2': 18,
    'C3': 47,
    'C4': 48,
    'C5': 52,
    'C6': 60,
    'C7': 68,
    'C8': 72,
    'C9': 78,
    'C10': 80,
    'C11': 108,
    'C12': 144,
    'C13': 210,
    'C14': 446,
    'C15': 456,
    'C16': 468,
    'C17': 480,
    'C18': 600,
    'C19': 741,
    'C20': 988,
    'C21': 2744,
    'C22': 4374,
    'C23': 16384,
    'C24': 16408,
  };
  for (final MapEntry(key: id, value: answer) in clueAnswers.entries) {
    puzzle.clues[id]!.answer = answer;
  }

  const entryAnswers = <String, int>{
    'A1': 11,
    'A3': 456,
    'A6': 468,
    'A7': 210,
    'A9': 4374,
    'A12': 60,
    'A13': 78,
    'A14': 2744,
    'A16': 446,
    'A18': 108,
    'A19': 988,
    'A20': 80,
    'D1': 144,
    'D2': 16384,
    'D3': 48,
    'D4': 52,
    'D5': 600,
    'D8': 16408,
    'D10': 72,
    'D11': 47,
    'D13': 741,
    'D15': 480,
    'D17': 68,
    'D18': 18,
  };
  for (final MapEntry(key: id, value: answer) in entryAnswers.entries) {
    puzzle.entries[id]!.answer = answer;
  }
}
