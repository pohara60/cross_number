import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

/// A static, pre-solve report on how completely a puzzle is modelled.
///
/// The report is deliberately descriptive: it lists facts about the model and
/// separates likely mistakes (warnings) from intentional omissions (notes).
/// Run it after construction and after any `initialise` hooks, so that
/// synthesized entries and derived domains are included.
class PuzzleDiagnostics {
  /// The puzzle name, for readable output.
  final String puzzleName;

  /// Entries that grid propagation will skip because they have no clue, no
  /// expression and are not marked [Entry.unclued].
  final List<String> unconstrainedEntries;

  /// Entries explicitly marked as intentionally unclued.
  final List<String> uncluedEntries;

  /// Clues that carry no constraints.
  final List<String> cluesWithoutConstraints;

  /// Puzzle constraints that still declare themselves as template stubs.
  final List<String> placeholderConstraints;

  /// Informational observations that are not necessarily errors.
  final List<String> notes;

  /// Conditions that are likely modelling errors.
  final List<String> warnings;

  const PuzzleDiagnostics({
    required this.puzzleName,
    this.unconstrainedEntries = const [],
    this.uncluedEntries = const [],
    this.cluesWithoutConstraints = const [],
    this.placeholderConstraints = const [],
    this.notes = const [],
    this.warnings = const [],
  });

  /// True when the model produced no warnings.
  ///
  /// Unclued entries that are explicitly marked do not count as warnings.
  bool get isComplete => warnings.isEmpty;

  @override
  String toString() {
    final buffer = StringBuffer('Puzzle diagnostics for $puzzleName:');
    void writeList(String label, List<String> values) {
      if (values.isEmpty) return;
      buffer.write('\n  $label: ${values.join(', ')}');
    }

    writeList('unconstrained entries', unconstrainedEntries);
    writeList('intentionally unclued entries', uncluedEntries);
    writeList('clues without constraints', cluesWithoutConstraints);
    writeList('placeholder constraints', placeholderConstraints);
    writeList('notes', notes);
    writeList('warnings', warnings);
    if (isComplete && notes.isEmpty) {
      buffer.write('\n  no issues found');
    }
    return buffer.toString();
  }
}

/// Builds a [PuzzleDiagnostics] report for [puzzle].
///
/// The function only reads the model; it never propagates or mutates domains.
PuzzleDiagnostics diagnose(PuzzleDefinition puzzle) {
  final unconstrainedEntries = <String>[];
  final uncluedEntries = <String>[];
  final cluesWithoutConstraints = <String>[];
  final placeholderConstraints = <String>[];
  final notes = <String>[];
  final warnings = <String>[];

  for (final entry in puzzle.entries.values) {
    if (entry.unclued) {
      uncluedEntries.add(entry.id);
    } else if (entry.skipGridPropagation) {
      unconstrainedEntries.add(entry.id);
      warnings.add(
          'Entry ${entry.id} has no clue and no expression, so grid propagation skips it.');
    }
  }

  for (final clue in puzzle.clues.values) {
    if (clue.constraints.isEmpty) {
      cluesWithoutConstraints.add(clue.id);
      warnings.add('Clue ${clue.id} has no constraints.');
    }
  }

  for (final constraint in puzzle.puzzleConstraints) {
    if (constraint.isPlaceholder) {
      final name = constraint.runtimeType.toString();
      placeholderConstraints.add(name);
      warnings.add('$name is still a template stub (isPlaceholder == true).');
    }
    if (constraint.scope == null) {
      notes.add('${constraint.runtimeType} has global scope.');
    }
  }

  if (puzzle.entries.isEmpty) {
    warnings.add('The puzzle has no entries.');
  }
  if (puzzle.grids.isEmpty) {
    warnings.add('The puzzle has no grids.');
  }
  if (!puzzle.mappingIsKnown && puzzle.clues.isEmpty) {
    warnings.add('mappingIsKnown is false but the puzzle has no clues to map.');
  }
  if (puzzle.mappingIsKnown && puzzle.mappingFunction != null) {
    notes.add('A mappingFunction is set even though mappingIsKnown is true.');
  }
  if (puzzle.orderingConstraints.isEmpty) {
    notes.add('No OrderingConstraint is declared.');
  }

  return PuzzleDiagnostics(
    puzzleName: puzzle.name,
    unconstrainedEntries: List.unmodifiable(unconstrainedEntries),
    uncluedEntries: List.unmodifiable(uncluedEntries),
    cluesWithoutConstraints: List.unmodifiable(cluesWithoutConstraints),
    placeholderConstraints: List.unmodifiable(placeholderConstraints),
    notes: List.unmodifiable(notes),
    warnings: List.unmodifiable(warnings),
  );
}
