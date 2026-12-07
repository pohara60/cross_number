import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/abcde.dart';
import '../puzzles/absurd.dart';
import '../puzzles/columns.dart';
import '../puzzles/cubesandwich.dart';
import '../puzzles/dicenets2.dart';
import '../puzzles/increasingfibonnaci.dart';
import '../puzzles/letters.dart';
import '../puzzles/numeriitaliano.dart';
import '../puzzles/powerplay.dart';
import '../puzzles/transformation.dart';

void main() {
  group('original catalogue batch 1', () {
    test('abcde', () {
      _expectPublishedAnswers(abcde());
    });

    test('absurd', () {
      _expectPublishedAnswers(absurd());
    });

    test('columns', () {
      _expectPublishedAnswers(columns());
    });

    test('cubesandwich', () {
      _expectPublishedAnswers(cubesandwich());
    });

    test('dicenets2', () {
      _expectPublishedAnswers(dicenets2());
    });

    test('increasingfibonnaci', () {
      _expectPublishedAnswers(increasingFibonacci());
    });

    test('letters', () {
      _expectPublishedAnswers(letters());
    });

    test('numeriitaliano', () {
      _expectPublishedAnswers(numeriItaliano());
    });

    test('powerplay', () {
      _expectPublishedAnswers(powerplay());
    });

    test('transformation', () {
      _expectPublishedAnswers(transformation());
    });
  });
}

void _expectPublishedAnswers(PuzzleDefinition puzzleDefinition) {
  final result = SolverV2(puzzleDefinition).solve();
  expect(result.consistent, isTrue, reason: result.reason);
  expect(result.solved, isTrue, reason: result.reason);

  final solution = result.solutions.first;
  for (final entry in puzzleDefinition.entries.values) {
    if (entry.answer != null) {
      expect(solution.values[entry.id], entry.answer, reason: entry.id);
    }
  }
}
