/*
# Tetrahedral Die Puzzle Solver

## Puzzle

Tetrahedral Die by Moog
Crossnumber Quarterly Issue 34, page 9

A tetrahedral die containing the digits 1-4 is rolled four times and the number on
the bottom face is recorded. The 4-digit numbers so obtained form the clues, given
in ascending order of their answers from A to T. Each 4-digit number must be
partitioned into three parts, either 1|1|2, 1|2|1 or 2|1|1. The single digit
partitions are squared and added together, then multiplied by the 2-digit partition
to get the entry, which is entered where it will fit. One of the 4-digit entries
can be used as a clue for K, the entry marked ****, and the **** entry should be
highlighted in the grid. Grid numbering is for reference only. No entry starts with
zero and entries are distinct.

```+--+--+--+--+--+--+
|1 :2 :  |3 :  :4 |
+::+::+--+::+--+::+
|  |5 :6 :  :  |  |
+--+::+::+::+--+::+
|7 :  :  |8 :  :  |
+::+--+--+--+--+::+
|9 :  :10|11:12:  |
+::+--+::+::+::+--+
|  |13:  :  :  |14|
+::+--+::+--+::+::+
|15:  :  |16:  :  |
+--+--+--+--+--+--+

Clues (4-digit die rolls)
A 2211   B 1421   C 1142   D 1122   E 2213
F 3211   G 1234   H 2243   I 1413   J 3431
K ****   L 2314   M 2244   N 4341   O 4333
P 2424   Q 3444   R 4244   S 4443   T 4444
```

## Solution

```
```

## Lessons Learned

- Unknown mapping between the lettered clues and the numbered grid entries.
- A clue can derive entries of more than one length, so `length` is set only when
  every candidate has the same length.
- K has no die-roll clue: its value is a partition of one of the four 4-digit
  entries, checked at the leaf.
 */

// ignore_for_file: unused_import
import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/ordering_constraint.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

PuzzleDefinition tetrahedralDie() {
  var gridString = [
    '+--+--+--+--+--+--+',
    '|1 :2 :  |3 :  :4 |',
    '+::+::+--+::+--+::+',
    '|  |5 :6 :  :  |  |',
    '+--+::+::+::+--+::+',
    '|7 :  :  |8 :  :  |',
    '+::+--+--+--+--+::+',
    '|9 :  :10|11:12:  |',
    '+::+--+::+::+::+--+',
    '|  |13:  :  :  |14|',
    '+::+--+::+--+::+::+',
    '|15:  :  |16:  :  |',
    '+--+--+--+--+--+--+',
  ];

  final clueIds = 'ABCDEFGHIJKLMNOPQRST'.split('');
  final clueLengths = <String, int>{
    'D': 2,
    'E': 3,
    'G': 3,
    'H': 3,
    'I': 3,
    'J': 3,
    'L': 3,
    'M': 3,
    'O': 3,
    'P': 3,
    'Q': 4,
    'S': 4,
    'T': 4,
  };

  final puzzle = PuzzleDefinition.fromString(
    name: 'Tetrahedral Die',
    gridString: gridString.join('\n'),
    mappingIsKnown: false,
    orderingConstraints: [OrderingConstraint(allClues: true)],
    puzzleConstraints: [TetrahedralDieConstraint()],
    entries: {},
    clues: {
      for (final id in clueIds) id: Clue(id, const [], length: clueLengths[id]),
    },
    variables: {},
  );

  setAnswers(puzzle);

  return puzzle;
}

/// The 4-digit clue numbers, keyed by clue id. K has no number of its own.
const clueNumbers = <String, int>{
  'A': 2211,
  'B': 1421,
  'C': 1142,
  'D': 1122,
  'E': 2213,
  'F': 3211,
  'G': 1234,
  'H': 2243,
  'I': 1413,
  'J': 3431,
  'L': 2314,
  'M': 2244,
  'N': 4341,
  'O': 4333,
  'P': 2424,
  'Q': 3444,
  'R': 4244,
  'S': 4443,
  'T': 4444,
};

void setAnswers(PuzzleDefinition puzzle) {
  // Published answers, from the solution notes in Issue 35.
  const clueAnswers = <String, int>{
    'A': 44,
    'B': 70,
    'C': 84,
    'D': 88,
    'E': 104,
    'F': 210,
    'G': 300,
    'H': 344,
    'I': 410,
    'J': 430,
    'K': 440,
    'L': 620,
    'M': 704,
    'N': 731,
    'O': 825,
    'P': 840,
    'Q': 1100,
    'R': 1344,
    'S': 1376,
    'T': 1408,
  };
  for (final MapEntry(key: id, value: answer) in clueAnswers.entries) {
    puzzle.clues[id]!.answer = answer;
  }

  const entryAnswers = <String, int>{
    'A1': 825,
    'D1': 88,
    'D2': 210,
    'A3': 731,
    'D3': 704,
    'D4': 1100,
    'A5': 1408,
    'D6': 44,
    'A7': 104,
    'D7': 1376,
    'A8': 410,
    'A9': 344,
    'D10': 430,
    'A11': 840,
    'D11': 84,
    'D12': 440,
    'A13': 1344,
    'D14': 70,
    'A15': 620,
    'A16': 300,
  };
  for (final MapEntry(key: id, value: answer) in entryAnswers.entries) {
    puzzle.entries[id]!.answer = answer;
  }
}

/// Every value obtainable by partitioning [number] as 1|1|2, 1|2|1 or 2|1|1.
Set<int> partitionValues(int number) {
  final text = number.toString().padLeft(4, '0');
  final digits = [for (var i = 0; i < 4; i++) int.parse(text[i])];
  return {
    (digits[0] * digits[0] + digits[1] * digits[1]) * (digits[2] * 10 + digits[3]),
    (digits[0] * digits[0] + digits[3] * digits[3]) * (digits[1] * 10 + digits[2]),
    (digits[2] * digits[2] + digits[3] * digits[3]) * (digits[0] * 10 + digits[1]),
  };
}

class TetrahedralDieConstraint extends PuzzleConstraintBase {
  @override
  Set<String>? get scope => null; // initialise writes every clue domain

  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {
    final validLengths = {for (final entry in puzzle.entries.values) entry.length};

    for (final MapEntry(key: id, value: number) in clueNumbers.entries) {
      puzzle.clues[id]!.possibleValues = _filterLengths(partitionValues(number), validLengths);
    }

    // K is clued by one of the 4-digit entries. Start with every partition of a
    // value that could possibly be a 4-digit entry, then let the ordering and
    // mapping constraints narrow it.
    final possibleFourDigitValues = <int>{};
    for (final clue in puzzle.clues.values) {
      if (clue.id == 'K') continue;
      for (final value in clue.possibleValues ?? const <int>{}) {
        if (value.toString().length == 4) possibleFourDigitValues.add(value);
      }
    }
    final kValues = <int>{};
    for (final value in possibleFourDigitValues) {
      kValues.addAll(_filterLengths(partitionValues(value), validLengths));
    }
    puzzle.clues['K']!.possibleValues = kValues;
  }

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    final kClue = puzzle.clues['K']!;
    final kValue = kClue.solution;
    final kEntry = kClue.entry;
    if (kValue == null || kEntry == null) return false;

    for (final entry in puzzle.entries.values) {
      if (entry.length != 4 || identical(entry, kEntry)) continue;
      final source = entry.solution;
      if (source == null) return false;
      if (partitionValues(source).contains(kValue)) {
        if (trace) {
          print('TetrahedralDieConstraint: K=$kValue is a partition of '
              '${entry.id}=$source');
        }
        return true;
      }
    }
    if (trace) print('TetrahedralDieConstraint: no 4-digit entry gives K=$kValue');
    return false;
  }

  Set<int> _filterLengths(Set<int> values, Set<int> validLengths) {
    return values.where((value) => validLengths.contains(value.toString().length)).toSet();
  }
}
