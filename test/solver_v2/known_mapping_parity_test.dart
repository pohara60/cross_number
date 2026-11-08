import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../../puzzles/after_nicholas.dart';
import '../../puzzles/increasing_prime.dart';
import '../../puzzles/mathematical_inspiration.dart';
import '../../puzzles/puzzle3.dart';
import '../../puzzles/relationship.dart';
import '../../puzzles/summingsquares.dart';
import '../../puzzles/wheels.dart';

void main() {
  group('SolverV2 known-mapping puzzle parity', () {
    _expectParity('after_nicholas', afterNicholas);
    _expectParity('increasing_prime', increasingPrimes);
    _expectParity('mathematical_inspiration', mathematicalInspiration);
    _expectParity('puzzle3', puzzle3);
    _expectParity('relationship', relationship);
    _expectParity('summingsquares', summingsquares);
    _expectParity('wheels', wheels);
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
