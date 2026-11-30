import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../puzzles/splits.dart';

/// Checks that the answers stored in `puzzles/splits.dart` describe a valid
/// solution and are consistent with the clue and entry definitions.
void main() {
  group('Splits consistency', () {
    test('answers respect lengths, clue domains, grid digits and ordering', () {
      final puzzle = splits();
      final problem = SolverV2(puzzle).initialise();
      expect(problem.propagate(), isTrue);

      // Every entry has an answer of the entry's length.
      final answers = <String, int>{};
      for (final entry in puzzle.entries.values) {
        final answer = entry.answer;
        expect(answer, isNotNull, reason: '${entry.id} has no answer');
        expect(answer!.toString().length, entry.length, reason: '${entry.id} length');
        answers[entry.id] = answer;
      }

      // The answers agree at every grid intersection.
      for (final grid in puzzle.grids.values) {
        for (var row = 0; row < grid.rows; row++) {
          for (var col = 0; col < grid.cols; col++) {
            final cell = grid.cells[row][col];
            final parts = <(Entry, int)>[
              if (cell.acrossEntry != null) (cell.acrossEntry!, cell.acrossIndex),
              if (cell.downEntry != null) (cell.downEntry!, cell.downIndex),
              if (cell.upEntry != null) (cell.upEntry!, cell.upIndex),
            ];
            if (parts.length < 2) continue;
            final digits = {
              for (final (entry, index) in parts) _digitAt(answers[entry.id]!, index),
            };
            expect(digits, hasLength(1), reason: 'grid ${grid.name} cell ($row,$col)');
          }
        }
      }

      // There is a perfect clue-to-entry matching through the clue domains.
      final matching = _matchClues(puzzle, answers);
      expect(matching, isNotNull, reason: 'no clue-to-entry matching');

      // The clue values are in ascending order (A, B, ..., Z).
      final clueValues = [
        for (final clue in puzzle.clues.values) answers[matching![clue.id]]!,
      ];
      for (var index = 1; index < clueValues.length; index++) {
        expect(clueValues[index - 1], lessThan(clueValues[index]),
            reason: 'clue order at ${puzzle.clues.keys.elementAt(index)}');
      }

      // The two unclued entries are multiples of the same other entry.
      final uncluedClues = puzzle.clues.values.where((clue) => clue.constraints.isEmpty).toList();
      expect(uncluedClues, hasLength(2));
      final uncluedEntries = [
        for (final clue in uncluedClues) puzzle.entries[matching![clue.id]]!,
      ];
      final uncluedValues = [
        for (final entry in uncluedEntries) answers[entry.id]!,
      ];
      final commonFactors = [
        for (final entry in puzzle.entries.values)
          if (!uncluedEntries.contains(entry))
            if (uncluedValues.every((value) => value % answers[entry.id]! == 0)) entry.id,
      ];
      expect(commonFactors, isNotEmpty, reason: 'unclued entries $uncluedValues have no common factor entry');
    });

    test('checkSolution accepts the answer mapping and rejects a wrong multiple', () {
      final puzzle = splits();
      final problem = SolverV2(puzzle).initialise();
      expect(problem.propagate(), isTrue);

      final answers = <String, int>{
        for (final entry in puzzle.entries.values) entry.id: entry.answer!,
      };
      final matching = _matchClues(puzzle, answers)!;

      final previousCheckAnswer = Expressable.checkAnswer;
      Expressable.checkAnswer = false;
      addTearDown(() => Expressable.checkAnswer = previousCheckAnswer);

      // Put the puzzle into the solved state described by the answers.
      for (final clue in puzzle.clues.values) {
        final entry = puzzle.entries[matching[clue.id]!]!;
        clue.entry = entry;
        entry.clueId = clue.id;
      }
      for (final entry in puzzle.entries.values) {
        entry.possibleValues = {answers[entry.id]!};
      }

      final constraint = SplitsConstraint();
      expect(constraint.checkSolution(puzzle), isTrue);

      // Break the multiple rule for one unclued entry.
      final uncluedClue = puzzle.clues.values.firstWhere((clue) => clue.constraints.isEmpty);
      final uncluedEntry = uncluedClue.entry!;
      uncluedEntry.possibleValues = {999983};
      expect(constraint.checkSolution(puzzle), isFalse);
    });

    test('legacy entry-MRV finds the verified solution', () {
      final puzzle = splits();
      Map<String, int>? values;
      Solver(puzzle).solve(() {
        values = {
          for (final entry in puzzle.entries.values)
            if (entry.solution != null) entry.id: entry.solution!,
        };
        return false;
      }, MappingStrategy.entryMrv);

      expect(values, isNotNull);
      for (final entry in puzzle.entries.values) {
        expect(values![entry.id], entry.answer, reason: entry.id);
      }
    }, timeout: Timeout(Duration(minutes: 2)));
  });
}

/// Finds a perfect matching from clues to entries where the entry answer is in
/// the clue's possible values and the lengths agree.
Map<String, String>? _matchClues(PuzzleDefinition puzzle, Map<String, int> answers) {
  final clues = puzzle.clues.values.toList()
    ..sort((a, b) {
      final aSize = a.possibleValues?.length ?? 1 << 30;
      final bSize = b.possibleValues?.length ?? 1 << 30;
      return aSize.compareTo(bSize);
    });
  final entries = puzzle.entries.values.toList();
  final assignment = <String, String>{};
  final used = <String>{};

  bool assign(int index) {
    if (index == clues.length) return true;
    final clue = clues[index];
    for (final entry in entries) {
      if (used.contains(entry.id)) continue;
      if (clue.length != null && clue.length != entry.length) continue;
      final answer = answers[entry.id];
      if (answer == null) continue;
      final domain = clue.possibleValues;
      if (domain != null && !domain.contains(answer)) continue;
      used.add(entry.id);
      assignment[clue.id] = entry.id;
      if (assign(index + 1)) return true;
      used.remove(entry.id);
      assignment.remove(clue.id);
    }
    return false;
  }

  return assign(0) ? assignment : null;
}

String _digitAt(int value, int index) {
  final text = value.toString();
  return index >= 0 && index < text.length ? text[index] : '';
}
