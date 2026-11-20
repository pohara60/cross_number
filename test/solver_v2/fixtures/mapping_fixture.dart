import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/distinct_constraint.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

/// Stage 6 fixture: a clue-to-entry mapping that is not known in advance.
///
/// The grid is a 2x2 square with two across and two down entries:
///
///     12
///     34
///
/// The clues carry the single values 12, 34, 13 and 24. Only one arrangement of
/// clues on entries agrees with the shared digits, so the mapping search has to
/// discover it from the grid intersections.
PuzzleDefinition mappingFixture({
  bool mappingFunction = false,
  int entryCount = 4,
}) {
  final entries = <String, Entry>{
    'A1': Entry(
      id: 'A1',
      row: 0,
      col: 0,
      length: 2,
      orientation: EntryOrientation.across,
    ),
  };
  if (entryCount == 4) {
    entries['A2'] = Entry(
      id: 'A2',
      row: 1,
      col: 0,
      length: 2,
      orientation: EntryOrientation.across,
    );
    entries['D1'] = Entry(
      id: 'D1',
      row: 0,
      col: 0,
      length: 2,
      orientation: EntryOrientation.down,
    );
    entries['D2'] = Entry(
      id: 'D2',
      row: 0,
      col: 1,
      length: 2,
      orientation: EntryOrientation.down,
    );
  }

  // The mapping function doubles the clue value. Without it the entry value is
  // the clue value.
  final clues = <String, Clue>{
    if (entryCount == 4) ...{
      'p': Clue('p', const [], length: 2)..possibleValues = {12},
      'q': Clue('q', const [], length: 2)..possibleValues = {34},
      'r': Clue('r', const [], length: 2)..possibleValues = {13},
      's': Clue('s', const [], length: 2)..possibleValues = {24},
    } else ...{
      'p': Clue('p', const [], length: 2)..possibleValues = {12},
      'q': Clue('q', const [], length: 2)..possibleValues = {34},
    },
  };

  return PuzzleDefinition(
    name: 'SolverV2 mapping fixture',
    grids: {'main': Grid(2, 2)},
    entries: entries,
    clues: clues,
    variables: <String, Variable>{},
    mappingIsKnown: false,
    mappingFunction: mappingFunction ? (value) => value * 2 : null,
    distinctConstraint: DistinctConstraint(
      allClues: false,
      allEntries: false,
      allVariables: false,
    ),
  );
}

/// Two clues with the same value and two entries, so both assignments are
/// valid. Used to check ambiguous mappings and solution counting.
PuzzleDefinition ambiguousMappingFixture() {
  return PuzzleDefinition(
    name: 'SolverV2 ambiguous mapping fixture',
    grids: {'main': Grid(2, 2)},
    entries: {
      'A1': Entry(
        id: 'A1',
        row: 0,
        col: 0,
        length: 2,
        orientation: EntryOrientation.across,
      ),
      'A2': Entry(
        id: 'A2',
        row: 1,
        col: 0,
        length: 2,
        orientation: EntryOrientation.across,
      ),
    },
    clues: {
      'p': Clue('p', const [], length: 2)..possibleValues = {12},
      'q': Clue('q', const [], length: 2)..possibleValues = {12},
    },
    variables: <String, Variable>{},
    mappingIsKnown: false,
    distinctConstraint: DistinctConstraint(
      allClues: false,
      allEntries: false,
      allVariables: false,
    ),
  );
}
