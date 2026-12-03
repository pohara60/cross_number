/*
# BorderSeries Puzzle Solver

## Puzzle

Border Series by Zag

1ac, 6dn, 11ac and 3dn in that order form an increasing arithmetic sequence. No entry starts with zero and all entries are distinct.

```+--+--+--+--+--+
|  |1 :  :2 |  |
+--+::+--+::+--+
|3 :  :4 |5 :6 |
+::+--+::+::+::+
|  |7 :  :  |  |
+::+::+::+--+::+
|8 :  |9 :10:  |
+--+::+--+::+--+
|  |11:  :  |  |
+--+--+--+--+--+


Across
1	
3	#square - d4
5	$factor d2
7	A1 + a11 + d3 + d6
8	
9	$multiple d10
11	
Down
1	D7 % a8
2	$multiple a5
3	
4	#square - a3
6	
7	
10	$sqrt a7
```

## Solution

```
```

## Lessons Learned


 */

// ignore_for_file: unused_import
import 'dart:collection';
import 'dart:math';

import 'package:crossnumber/src/expressions/generators.dart';
import 'package:crossnumber/src/expressions/monadic.dart';
import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

// ignore: non_constant_identifier_names
PuzzleDefinition borderseries() {
  var gridString = [
    '+--+--+--+--+--+',
    '|  |1 :  :2 |  |',
    '+--+::+--+::+--+',
    '|3 :  :4 |5 :6 |',
    '+::+--+::+::+::+',
    '|  |7 :  :  |  |',
    '+::+::+::+--+::+',
    '|8 :  |9 :10:  |',
    '+--+::+--+::+--+',
    '|  |11:  :  |  |',
    '+--+--+--+--+--+',
  ];

  // Register puzzle specific functions
  // ignore: unused_local_variable
  final MonadicFunctionRegistry monadicFunctionRegistry = MonadicFunctionRegistry();
  // monadicFunctionRegistry.registerFunction('firstfactor',
  //     (values, {int? min, int? max}) => getNthPrimeFactorList(values, 1));

  final puzzle = PuzzleDefinition.fromString(
    name: 'BorderSeries',
    gridString: gridString.join('\n'),
    mappingIsKnown: true,
    puzzleConstraints: [BorderSeriesConstraint()],
    // orderingConstraints: [OrderingConstraint(allClues: true)],
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'A1 < D6')]),
      'A3': Entry(
        id: 'A3',
        constraints: [ExpressionConstraint(r'#square - D4')],
      ),
      'A5': Entry(id: 'A5', constraints: [ExpressionConstraint(r'$factor D2')]),
      'A7': Entry(
        id: 'A7',
        constraints: [ExpressionConstraint(r'$isSquare (A1 + A11 + D3 + D6)')],
      ),
      'A8': Entry(id: 'A8', constraints: []),
      'A9': Entry(
        id: 'A9',
        constraints: [ExpressionConstraint(r'$multiple D10')],
      ),
      'A11': Entry(id: 'A11', constraints: [ExpressionConstraint(r'A11 < D3')]),
      'D1': Entry(id: 'D1', constraints: [ExpressionConstraint(r'D7 % A8')]),
      'D2': Entry(
        id: 'D2',
        constraints: [ExpressionConstraint(r'$multiple A5')],
      ),
      'D3': Entry(id: 'D3', constraints: [ExpressionConstraint(r'D3 > A11')]),
      'D4': Entry(
        id: 'D4',
        constraints: [ExpressionConstraint(r'#square - A3')],
      ),
      'D6': Entry(id: 'D6', constraints: [ExpressionConstraint(r'D6 < A11')]),
      'D7': Entry(id: 'D7', constraints: []),
      'D10': Entry(id: 'D10', constraints: [ExpressionConstraint(r'$squareroot A7')]),
    },
    clues: {},
    variables: {
      // 'A': Variable('A', getVariableValues(2)),
    },
  );
  setAnswers(puzzle);
  return puzzle;
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 114;
  puzzle.entries['A3']!.answer = 153;
  puzzle.entries['A5']!.answer = 81;
  puzzle.entries['A7']!.answer = 576;
  puzzle.entries['A8']!.answer = 43;
  puzzle.entries['A9']!.answer = 624;
  puzzle.entries['A11']!.answer = 154;
  puzzle.entries['D1']!.answer = 15;
  puzzle.entries['D2']!.answer = 486;
  puzzle.entries['D3']!.answer = 174;
  puzzle.entries['D4']!.answer = 376;
  puzzle.entries['D6']!.answer = 134;
  puzzle.entries['D7']!.answer = 531;
  puzzle.entries['D10']!.answer = 24;
}

class BorderSeriesConstraint extends PuzzleConstraint {
  static const _sequence = ['A1', 'D6', 'A11', 'D3'];

  @override
  Set<String>? get scope => _sequence.toSet();

  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {}

  @override
  (bool, bool) propagate(PuzzleDefinition puzzle, {bool trace = false}) {
    // 1ac, 6dn, 11ac and 3dn in that order form an increasing arithmetic
    // sequence.
    //
    // SolverV2 uses the exact progression propagation. The legacy engine keeps
    // its original increasing-minimum pass so its behaviour is unchanged.
    if (!puzzle.isV2) return _propagateLegacy(puzzle);

    // Enumerate the feasible (first value, difference) pairs once and keep only
    // the values that take part in a complete progression.
    final entries = [for (final id in _sequence) puzzle.entries[id]!];
    final domains = [for (final entry in entries) entry.possibleValues];
    if (domains.any((domain) => domain == null || domain.isEmpty)) {
      return (false, false);
    }
    final first = domains[0]!;
    final second = domains[1]!;
    final third = domains[2]!;
    final fourth = domains[3]!;

    final allowed = [for (var i = 0; i < _sequence.length; i++) <int>{}];
    for (final a in first) {
      for (final b in second) {
        final difference = b - a;
        if (difference <= 0) continue;
        final c = b + difference;
        if (!third.contains(c)) continue;
        final d = c + difference;
        if (!fourth.contains(d)) continue;
        allowed[0].add(a);
        allowed[1].add(b);
        allowed[2].add(c);
        allowed[3].add(d);
      }
    }
    if (allowed[0].isEmpty) return (false, false);

    var updated = false;
    for (var index = 0; index < entries.length; index++) {
      final current = entries[index].possibleValues!;
      if (allowed[index].length < current.length) {
        entries[index].possibleValues = allowed[index];
        updated = true;
        if (allowed[index].isEmpty) return (false, updated);
      }
    }
    return (true, updated);
  }

  /// The legacy engine's original increasing-minimum pass.
  (bool, bool) _propagateLegacy(PuzzleDefinition puzzle) {
    var updated = false;
    for (var i = 0; i < _sequence.length - 2; i++) {
      final currentEntry = puzzle.entries[_sequence[i]];
      final nextEntry = puzzle.entries[_sequence[i + 1]];
      if (currentEntry == null ||
          nextEntry == null ||
          currentEntry.possibleValues == null ||
          nextEntry.possibleValues == null) {
        continue;
      }
      final minCurrent = currentEntry.possibleValues!.reduce(min);
      final minNext = nextEntry.possibleValues!.reduce(min);
      if (minNext <= minCurrent) {
        nextEntry.possibleValues = nextEntry.possibleValues!.where((value) => value > minCurrent).toSet();
        updated = true;
        if (nextEntry.possibleValues!.isEmpty) return (false, updated);
      }
    }
    return (true, updated);
  }

  @override
  (bool, bool) enforceDistinct(PuzzleDefinition puzzle, {bool trace = false}) => (true, false);

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    // The exact progression check is part of the SolverV2 behaviour. The legacy
    // engine keeps its original (unchecked) leaf validation.
    if (!puzzle.isV2) return true;
    final values = [for (final id in _sequence) puzzle.entries[id]!.solution];
    if (values.any((value) => value == null)) return false;
    final difference = values[1]! - values[0]!;
    return difference > 0 && values[2] == values[1]! + difference && values[3] == values[2]! + difference;
  }

  @override
  void onBacktrackingStart(PuzzleDefinition puzzle, {bool trace = false}) {}
}
