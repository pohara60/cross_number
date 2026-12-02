/*
# Three Grids Puzzle Solver

## Puzzle

Three Grids by Czecker
Crossnumber Quarterly Issue 34, page 6

If entries a, b and c occupy the same position in grids A, B and C respectively,
then:

- a + b is a square
- a + c is a triangular, either 6, 66 or 666
- b + c is a prime
- 1ac are all square numbers
- 5ac are all triangular numbers

All entries are distinct, and none of the entries with more than one digit starts
with zero.

```+--+--+--+
|1 :2 :3 |
+::+::+::+
|  |  |  |
+::+--+::+
|5 :  :  |
+--+--+--+
```

The same 3x3 grid is used for A, B and C.

## Solution

```
```

## Lessons Learned

- Three grids share a positional table constraint: a+b square, a+c in
  {6,66,666}, b+c prime.
- The grid's printed 4 marks the middle cell, which is the second digit of 2dn,
  not an entry; it is omitted from the entry template.
 */

// ignore_for_file: unused_import
import 'dart:math';

import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

PuzzleDefinition threeGrids() {
  var gridString = [
    '+--+--+--+',
    '|1 :2 :3 |',
    '+::+::+::+',
    '|  |  |  |',
    '+::+--+::+',
    '|5 :  :  |',
    '+--+--+--+',
  ];

  final puzzle = PuzzleDefinition.fromString(
    name: 'Three Grids',
    gridString: gridString.join('\n'),
    gridNames: ['A', 'B', 'C'],
    puzzleConstraints: [ThreeGridsConstraint()],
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
    'A.A1': 441,
    'B.A1': 784,
    'C.A1': 225,
    'A.A5': 435,
    'B.A5': 190,
    'C.A5': 231,
    'A.D1': 454,
    'B.D1': 771,
    'C.D1': 212,
    'A.D2': 40,
    'B.D2': 81,
    'C.D2': 26,
    'A.D3': 135,
    'B.D3': 490,
    'C.D3': 531,
  };
  for (final MapEntry(key: id, value: answer) in answers.entries) {
    puzzle.entries[id]!.answer = answer;
  }
}

bool isSquare(int value) {
  final root = sqrt(value).round();
  return root * root == value;
}

bool isTriangular(int value) {
  final discriminant = 8 * value + 1;
  final root = sqrt(discriminant).round();
  return root * root == discriminant && (root - 1) % 2 == 0;
}

bool isPrime(int value) {
  if (value < 2) return false;
  if (value.isEven) return value == 2;
  for (var divisor = 3; divisor * divisor <= value; divisor += 2) {
    if (value % divisor == 0) return false;
  }
  return true;
}

class ThreeGridsConstraint extends PuzzleConstraintBase {
  static const positions = ['A1', 'A5', 'D1', 'D2', 'D3'];
  static const triangularSums = {6, 66, 666};

  @override
  Set<String>? get scope => null; // reads every grid

  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {
    for (final grid in ['A', 'B', 'C']) {
      for (final position in positions) {
        puzzle.entries['$grid.$position']!.forcePropagation = true;
      }
      puzzle.entries['$grid.A1']!.possibleValues = _squaresOfLength(3);
      puzzle.entries['$grid.A5']!.possibleValues = _triangularsOfLength(3);
    }
  }

  @override
  (bool, bool) propagate(PuzzleDefinition puzzle, {bool trace = false}) {
    var updated = false;
    for (final position in positions) {
      final entries = [
        for (final grid in ['A', 'B', 'C']) puzzle.entries['$grid.$position']!
      ];
      final domains = [for (final entry in entries) entry.possibleValues];
      if (domains.any((domain) => domain == null || domain.isEmpty)) {
        return (false, updated);
      }
      final aDomain = domains[0]!;
      final bDomain = domains[1]!;
      final cDomain = domains[2]!;

      final supportedA = <int>{};
      final supportedB = <int>{};
      final supportedC = <int>{};
      for (final a in aDomain) {
        for (final c in cDomain) {
          if (!triangularSums.contains(a + c)) continue;
          for (final b in bDomain) {
            if (!isSquare(a + b)) continue;
            if (!isPrime(b + c)) continue;
            supportedA.add(a);
            supportedB.add(b);
            supportedC.add(c);
          }
        }
      }

      for (var i = 0; i < entries.length; i++) {
        final supported = [supportedA, supportedB, supportedC][i];
        final current = entries[i].possibleValues!;
        if (supported.length == current.length) continue;
        final narrowed = current.intersection(supported);
        if (narrowed.length == current.length) continue;
        entries[i].possibleValues = narrowed;
        updated = true;
        if (narrowed.isEmpty) return (false, updated);
      }
    }
    return (true, updated);
  }

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    final seen = <int>{};
    for (final position in positions) {
      final a = puzzle.entries['A.$position']!.solution;
      final b = puzzle.entries['B.$position']!.solution;
      final c = puzzle.entries['C.$position']!.solution;
      if (a == null || b == null || c == null) return false;
      if (!isSquare(a + b) || !triangularSums.contains(a + c) || !isPrime(b + c)) {
        if (trace) print('ThreeGridsConstraint: $position fails a+b/a+c/b+c');
        return false;
      }
    }
    for (final grid in ['A', 'B', 'C']) {
      final a1 = puzzle.entries['$grid.A1']!.solution;
      final a5 = puzzle.entries['$grid.A5']!.solution;
      if (a1 == null || a5 == null) return false;
      if (!isSquare(a1) || !isTriangular(a5)) {
        if (trace) print('ThreeGridsConstraint: $grid 1ac/5ac property fails');
        return false;
      }
    }
    for (final entry in puzzle.entries.values) {
      final value = entry.solution;
      if (value == null || !seen.add(value)) {
        if (trace) print('ThreeGridsConstraint: missing or duplicate ${entry.id}');
        return false;
      }
    }
    return true;
  }

  Set<int> _squaresOfLength(int length) {
    final min = pow(10, length - 1).toInt();
    final max = pow(10, length).toInt() - 1;
    final values = <int>{};
    for (var root = sqrt(min).ceil(); root * root <= max; root++) {
      values.add(root * root);
    }
    return values;
  }

  Set<int> _triangularsOfLength(int length) {
    final min = pow(10, length - 1).toInt();
    final max = pow(10, length).toInt() - 1;
    final values = <int>{};
    for (var n = 1; n * (n + 1) ~/ 2 <= max; n++) {
      final value = n * (n + 1) ~/ 2;
      if (value >= min) values.add(value);
    }
    return values;
  }
}
