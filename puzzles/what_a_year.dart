/*
# What a Year Puzzle Solver

## Puzzle

What a Year by Hedgehog
Crossnumber Quarterly Issue 34, page 5

2025 is a square number which has a digit sum which is also a square number. All
entries have this same property. No entry starts with zero and entries are distinct.

```+--+--+--+--+--+--+--+
|1 :2 |3 :4 :  :  :5 |
+::+::+--+::+--+--+::+
|6 :  :7 |  |8 :9 :  |
+::+::+::+::+--+::+::+
|  |10:  :  :  |11:  |
+::+::+::+::+--+::+::+
|  |  |12:  :  :  :  |
+::+::+--+::+--+::+::+
|13:  :  |14:  :  |  |
+--+--+--+--+--+--+--+
```

There is no clue list. Every entry is a square whose digit sum is also a square.

## Solution

```
```

## Lessons Learned

- A puzzle may have no clues at all: the entries are defined by a property.
- Setting each entry's `possibleValues` in `initialise` and forcing grid
  propagation is enough; no expression constraints are needed.
 */

// ignore_for_file: unused_import
import 'dart:math';

import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

PuzzleDefinition whatAYear() {
  var gridString = [
    '+--+--+--+--+--+--+--+',
    '|1 :2 |3 :4 :  :  :5 |',
    '+::+::+--+::+--+--+::+',
    '|6 :  :7 |  |8 :9 :  |',
    '+::+::+::+::+--+::+::+',
    '|  |10:  :  :  |11:  |',
    '+::+::+::+::+--+::+::+',
    '|  |  |12:  :  :  :  |',
    '+::+::+--+::+--+::+::+',
    '|13:  :  |14:  :  |  |',
    '+--+--+--+--+--+--+--+',
  ];

  final puzzle = PuzzleDefinition.fromString(
    name: 'What a Year',
    gridString: gridString.join('\n'),
    puzzleConstraints: [WhatAYearConstraint()],
    entries: {},
    clues: {},
    variables: {},
  );

  setAnswers(puzzle);

  return puzzle;
}

void setAnswers(PuzzleDefinition puzzle) {
  // Published answers, from the solution notes in Issue 35.
  const answers = <String, int>{
    'A1': 81,
    'A3': 44521,
    'A6': 529,
    'A8': 324,
    'A10': 1681,
    'A11': 36,
    'A12': 10404,
    'A13': 400,
    'A14': 484,
    'D1': 85264,
    'D2': 12100,
    'D4': 40804,
    'D5': 14641,
    'D7': 961,
    'D9': 2304,
  };
  for (final MapEntry(key: id, value: answer) in answers.entries) {
    puzzle.entries[id]!.answer = answer;
  }
}

int digitSum(int value) => value.toString().split('').map(int.parse).reduce((a, b) => a + b);

bool isSquare(int value) {
  final root = sqrt(value).round();
  return root * root == value;
}

/// Every entry is a square whose digit sum is also a square.
class WhatAYearConstraint extends PuzzleConstraintBase {
  @override
  Set<String>? get scope => null; // initialise writes every entry domain

  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {
    for (final entry in puzzle.entries.values) {
      final min = pow(10, entry.length - 1).toInt();
      final max = pow(10, entry.length).toInt() - 1;
      final values = <int>{};
      for (var root = sqrt(min).ceil(); root * root <= max; root++) {
        final square = root * root;
        if (isSquare(digitSum(square))) values.add(square);
      }
      entry.possibleValues = values;
      entry.forcePropagation = true;
    }
  }

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    final values = <int>{};
    for (final entry in puzzle.entries.values) {
      final value = entry.solution;
      if (value == null) return false;
      if (!isSquare(value) || !isSquare(digitSum(value))) {
        if (trace) print('WhatAYearConstraint: ${entry.id}=$value fails the property');
        return false;
      }
      if (!values.add(value)) {
        if (trace) print('WhatAYearConstraint: duplicate entry $value');
        return false;
      }
    }
    return true;
  }
}
