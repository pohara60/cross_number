import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/constraint.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/puzzle_diagnostics.dart';
import 'package:crossnumber/src/models/variable.dart';
import 'package:test/test.dart';

import '../puzzles/simple_puzzle.dart';
import '../puzzles/summingsquares.dart';

class _PlaceholderConstraint extends PuzzleConstraintBase {
  @override
  bool get isPlaceholder => true;
}

PuzzleDefinition _diagnosticsFixture() {
  return PuzzleDefinition(
    name: 'DiagnosticsFixture',
    grids: {
      'main': Grid(2, 2),
    },
    entries: {
      'A1': Entry(
          id: 'A1',
          row: 0,
          col: 0,
          length: 2,
          orientation: EntryOrientation.across,
          clueId: '1A'),
      'D1': Entry(
          id: 'D1',
          row: 0,
          col: 0,
          length: 2,
          orientation: EntryOrientation.down),
      'D2': Entry(
          id: 'D2',
          row: 0,
          col: 1,
          length: 2,
          orientation: EntryOrientation.down,
          unclued: true),
    },
    clues: {
      '1A': Clue('1A', [ExpressionConstraint('A * 2')]),
      '2A': Clue('2A', <Constraint>[]),
    },
    variables: {
      'A': Variable('A', {10, 11, 12}),
    },
    puzzleConstraints: [_PlaceholderConstraint()],
  );
}

void main() {
  group('PuzzleDiagnostics', () {
    test('reports a clean puzzle as complete', () {
      final diagnostics = diagnose(simplePuzzle());

      expect(diagnostics.isComplete, isTrue);
      expect(diagnostics.warnings, isEmpty);
      expect(diagnostics.unconstrainedEntries, isEmpty);
      expect(diagnostics.uncluedEntries, isEmpty);
      expect(diagnostics.cluesWithoutConstraints, isEmpty);
      expect(diagnostics.placeholderConstraints, isEmpty);
      expect(diagnostics.toString(), contains('Puzzle diagnostics for Simple Puzzle'));
    });

    test('reports unconstrained entries, empty clues and placeholders', () {
      final diagnostics = diagnose(_diagnosticsFixture());

      expect(diagnostics.unconstrainedEntries, contains('D1'));
      expect(diagnostics.uncluedEntries, contains('D2'));
      expect(diagnostics.cluesWithoutConstraints, contains('2A'));
      expect(diagnostics.placeholderConstraints, contains('_PlaceholderConstraint'));
      expect(diagnostics.isComplete, isFalse);
      expect(diagnostics.warnings, isNotEmpty);
      expect(diagnostics.toString(), contains('D1'));
      expect(diagnostics.toString(), contains('2A'));
    });

    test('accepts a completed puzzle after the scaffolding is removed', () {
      final diagnostics = diagnose(summingsquares());

      expect(diagnostics.placeholderConstraints, isEmpty);
      expect(diagnostics.warnings, isEmpty);
      expect(diagnostics.uncluedEntries, containsAll(['A3', 'A7']));
      expect(diagnostics.unconstrainedEntries, isEmpty);
      expect(diagnostics.isComplete, isTrue);
    });

    test('an explicitly unclued entry is not a warning', () {
      final diagnostics = diagnose(_diagnosticsFixture());

      expect(diagnostics.uncluedEntries, contains('D2'));
      expect(
          diagnostics.warnings.where((warning) => warning.contains('D2')), isEmpty);
    });
  });
}
