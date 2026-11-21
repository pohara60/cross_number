import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../../puzzles/puzzle2.dart';
import '../../puzzles/threes.dart';

/// Exhaustive parity for puzzles with more than one valid solution.
///
/// The first solutions of these puzzles differ between the engines, so parity
/// is checked on the complete set of entry assignments instead.
void main() {
  group('SolverV2 multi-solution parity', () {
    _expectSameSolutions('puzzle2', puzzle2);
    _expectSameSolutions('threes', threes);
  });
}

void _expectSameSolutions(String name, PuzzleDefinition Function() build) {
  test(name, () {
    final legacyPuzzle = build();
    final legacySolutions = <String>{};
    Solver(legacyPuzzle).solve(() {
      legacySolutions.add(_entryKey(legacyPuzzle, {
        for (final entry in legacyPuzzle.entries.values)
          if (entry.solution != null) entry.id: entry.solution!,
      }));
      return true;
    });
    expect(legacySolutions, isNotEmpty, reason: '$name: legacy found no solutions');

    final puzzle = build();
    final result = SolverV2(
      puzzle,
      options: const SolveOptions(stopAfterFirstSolution: false),
    ).solve();

    expect(result.solved, isTrue, reason: result.reason);
    expect(result.searchComplete, isTrue, reason: result.reason);

    final v2Solutions = <String>{
      for (final solution in result.solutions) _entryKey(puzzle, solution.values),
    };
    expect(v2Solutions, legacySolutions, reason: name);
    expect(result.solutions, hasLength(legacySolutions.length));
  }, timeout: Timeout(Duration(minutes: 3)));
}

String _entryKey(PuzzleDefinition puzzle, Map<String, int> values) {
  final ids = puzzle.entries.keys.toList()..sort();
  return ids.map((id) => '$id=${values[id]}').join(',');
}
