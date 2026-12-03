import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../../puzzles/after_nicholas.dart';
import '../../puzzles/containing_pi.dart';
import '../../puzzles/increasing_prime.dart';
import '../../puzzles/mathematical_inspiration.dart';
import '../../puzzles/nren_n.dart';
import '../../puzzles/puzzle3.dart';
import '../../puzzles/relationship.dart';
import '../../puzzles/snakes_and_ladders.dart';
import '../../puzzles/summingsquares.dart';
import '../../puzzles/three_grids.dart';
import '../../puzzles/triples.dart';
import '../../puzzles/twosquares.dart';
import '../../puzzles/what_a_year.dart';
import '../../puzzles/wheels.dart';
import '../../puzzles/yet_another_sudoku.dart';
import '../../puzzles/yin_yang.dart';

void main() {
  group('SolverV2 known-mapping puzzle parity', () {
    _expectParity('after_nicholas', afterNicholas);
    _expectParity('containing_pi', containingPi);
    _expectParity('increasing_prime', increasingPrimes);
    _expectParity('mathematical_inspiration', mathematicalInspiration);
    _expectParity('nren_n', nrenN);
    _expectParity('puzzle3', puzzle3);
    _expectParity('relationship', relationship);
    _expectParity('snakes_and_ladders', snakesAndLadders);
    _expectParity('summingsquares', summingsquares);
    _expectParity('three_grids', threeGrids);
    _expectParity('triples', triples);
    _expectParity('twosquares', twosquares);
    _expectParity('what_a_year', whatAYear);
    _expectParity('wheels', wheels);
    _expectParity('yet_another_sudoku', yetAnotherSudoku);
    _expectParity('yin_yang', yinYang);
  });
}

void _expectParity(String name, PuzzleDefinition Function() build) {
  test(name, () {
    final legacyPuzzle = build();
    Map<String, int>? legacyEntries;
    Solver(legacyPuzzle).solve(() {
      legacyEntries = {
        for (final entry in legacyPuzzle.entries.values) entry.id: entry.solution!,
      };
      return false;
    });
    expect(legacyEntries, isNotNull, reason: '$name: legacy found no solution');

    final puzzle = build();
    final result = SolverV2(puzzle).solve();

    expect(result.consistent, isTrue, reason: result.reason);
    expect(result.solved, isTrue, reason: result.reason);
    expect(result.solutions, isNotEmpty, reason: result.reason);

    final solution = result.solutions.first.values;
    for (final entry in puzzle.entries.values) {
      expect(solution[entry.id], legacyEntries![entry.id], reason: '$name: ${entry.id}');
    }
  }, timeout: Timeout(Duration(minutes: 3)));
}
