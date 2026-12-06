/*
Ten Increasing Clues by Oyler

Each answer may be expressed as F1 x F2 x F3 where the Fi are distinct and
come from five distinct Fibonacci numbers less than 20 to be determined. The
answers to the clues are given in ascending order. Upper case letters denote
across entries and lower case down entries. No entry starts with zero and all
entries are distinct. The usual rules of algebra apply.

Lessons learned
- No additional lessons recorded.
*/

// ignore_for_file: unused_import

import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/ordering_constraint.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

const fibonacciNumbers = [1, 2, 3, 5, 8, 13];

PuzzleDefinition increasingFibonacci() {
  var gridString = [
    '+--+--+--+--+--+',
    '|A :a :b |B :c |',
    '+--+::+::+--+::+',
    '|Cd:  |  |De:  |',
    '+::+--+::+::+--+',
    '|E :  |F :  :  |',
    '+--+--+--+--+--+',
  ];

  final clueValues = fibonacciProducts();
  final clueIds = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X'];

  final puzzle = PuzzleDefinition.fromString(
    name: 'IncreasingFibonacci',
    gridString: gridString.join('\n'),
    orderingConstraints: [OrderingConstraint(ids: clueIds)],
    puzzleConstraints: [FibonacciFactorConstraint()],
    entries: {
      'A': Entry(id: 'A'),
      'a': Entry(id: 'a'),
      'b': Entry(id: 'b'),
      'B': Entry(id: 'B'),
      'c': Entry(id: 'c'),
      'C': Entry(id: 'C'),
      'd': Entry(id: 'd'),
      'D': Entry(id: 'D'),
      'e': Entry(id: 'e'),
      'E': Entry(id: 'E'),
      'F': Entry(id: 'F'),
    },
    clues: {
      'I': Clue('I', [ExpressionConstraint(r'e - a')]),
      'II': Clue('II', [ExpressionConstraint(r'a - B')]),
      'III': Clue('III', [ExpressionConstraint(r'B + c')]),
      'IV': Clue('IV', [ExpressionConstraint(r'F - e')]),
      'V': Clue('V', [ExpressionConstraint(r'd - E')]),
      'VI': Clue('VI', [ExpressionConstraint(r'A/2 - c')]),
      'VII': Clue('VII', [ExpressionConstraint(r'e + e')]),
      'VIII': Clue('VIII', [ExpressionConstraint(r'C + F')]),
      'IX': Clue('IX', [ExpressionConstraint(r'A + D')]),
      'X': Clue('X', [ExpressionConstraint(r'B + b + c')]),
    },
    variables: {},
  );

  for (final id in clueIds) {
    puzzle.clues[id]!.possibleValues = Set.from(clueValues);
  }

  setAnswers(puzzle);
  return puzzle;
}

Set<int> fibonacciProducts() {
  final values = <int>{};
  for (var i = 0; i < fibonacciNumbers.length; i++) {
    for (var j = i + 1; j < fibonacciNumbers.length; j++) {
      for (var k = j + 1; k < fibonacciNumbers.length; k++) {
        values.add(fibonacciNumbers[i] * fibonacciNumbers[j] * fibonacciNumbers[k]);
      }
    }
  }
  return values;
}

class FibonacciFactorConstraint extends PuzzleConstraint {
  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {}

  @override
  (bool, bool) propagate(PuzzleDefinition puzzle, {bool trace = false}) => (true, false);

  @override
  (bool, bool) enforceDistinct(PuzzleDefinition puzzle, {bool trace = false}) => (true, false);

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    final used = <int>{};
    for (final id in ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X']) {
      final clue = puzzle.clues[id];
      final value = clue?.solution;
      if (value == null) return false;
      final factors = fibonacciTriple(value);
      if (factors == null) return false;
      used.addAll(factors);
    }
    return used.length == 5;
  }

  @override
  void onBacktrackingStart(PuzzleDefinition puzzle, {bool trace = false}) {}
}

List<int>? fibonacciTriple(int value) {
  for (var i = 0; i < fibonacciNumbers.length; i++) {
    for (var j = i + 1; j < fibonacciNumbers.length; j++) {
      for (var k = j + 1; k < fibonacciNumbers.length; k++) {
        if (fibonacciNumbers[i] * fibonacciNumbers[j] * fibonacciNumbers[k] == value) {
          return [fibonacciNumbers[i], fibonacciNumbers[j], fibonacciNumbers[k]];
        }
      }
    }
  }
  return null;
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.clues['I']!.answer = 15;
  puzzle.clues['II']!.answer = 24;
  puzzle.clues['III']!.answer = 39;
  puzzle.clues['IV']!.answer = 40;
  puzzle.clues['V']!.answer = 65;
  puzzle.clues['VI']!.answer = 104;
  puzzle.clues['VII']!.answer = 120;
  puzzle.clues['VIII']!.answer = 195;
  puzzle.clues['IX']!.answer = 312;
  puzzle.clues['X']!.answer = 520;
  puzzle.entries['A']!.answer = 244;
  puzzle.entries['a']!.answer = 45;
  puzzle.entries['b']!.answer = 481;
  puzzle.entries['B']!.answer = 21;
  puzzle.entries['c']!.answer = 18;
  puzzle.entries['C']!.answer = 95;
  puzzle.entries['d']!.answer = 92;
  puzzle.entries['D']!.answer = 68;
  puzzle.entries['e']!.answer = 60;
  puzzle.entries['E']!.answer = 27;
  puzzle.entries['F']!.answer = 100;
}
