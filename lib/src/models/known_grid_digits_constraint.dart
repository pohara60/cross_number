import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

/// Constrains every cell of a grid to a known digit.
///
/// [pattern] is read row by row from left to right, top to bottom. Each
/// character is either a digit `0`-`9` or `?` for an unconstrained cell. The
/// pattern length must equal `rows * cols`.
///
/// The constraint both prunes during [propagate] and validates in
/// [checkSolution], so a puzzle that pins a known grid sequence does not have
/// to wait for the leaf. It is the reusable form of the leaf-only checks that
/// previously lived in individual puzzles.
class KnownGridDigitsConstraint extends PuzzleConstraintBase {
  /// Row-major digit pattern. `?` marks an unknown cell.
  final String pattern;

  /// The grid to constrain. Defaults to the puzzle's first grid.
  final String? gridName;

  Set<String>? _scope;

  KnownGridDigitsConstraint(this.pattern, {this.gridName});

  @override
  Set<String>? get scope => _scope;

  Grid _grid(PuzzleDefinition puzzle) {
    if (gridName != null) {
      final grid = puzzle.grids[gridName];
      if (grid == null) {
        throw ArgumentError('KnownGridDigitsConstraint: unknown grid $gridName');
      }
      return grid;
    }
    return puzzle.grids.values.first;
  }

  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {
    final grid = _grid(puzzle);
    if (pattern.length != grid.rows * grid.cols) {
      throw ArgumentError(
          'KnownGridDigitsConstraint: pattern has ${pattern.length} cells, '
          'grid ${grid.name} has ${grid.rows * grid.cols}');
    }
    final scope = <String>{};
    for (var r = 0; r < grid.rows; r++) {
      for (var c = 0; c < grid.cols; c++) {
        final char = pattern[r * grid.cols + c];
        if (char == '?') continue;
        final cell = grid.cells[r][c];
        if (cell.acrossEntry != null) scope.add(cell.acrossEntry!.id);
        if (cell.downEntry != null) scope.add(cell.downEntry!.id);
        if (cell.upEntry != null) scope.add(cell.upEntry!.id);
      }
    }
    _scope = scope;
    _apply(puzzle, grid, trace: trace);
  }

  @override
  (bool consistent, bool updated) propagate(PuzzleDefinition puzzle,
      {bool trace = false}) {
    return _apply(puzzle, _grid(puzzle), trace: trace);
  }

  (bool consistent, bool updated) _apply(PuzzleDefinition puzzle, Grid grid,
      {bool trace = false}) {
    var updated = false;
    for (var r = 0; r < grid.rows; r++) {
      for (var c = 0; c < grid.cols; c++) {
        final char = pattern[r * grid.cols + c];
        if (char == '?') continue;
        final expected = int.parse(char);
        final cell = grid.cells[r][c];

        final entries = <(Entry, int)>[];
        if (cell.acrossEntry != null) {
          entries.add((cell.acrossEntry!, c - cell.acrossEntry!.col));
        }
        if (cell.downEntry != null) {
          entries.add((cell.downEntry!, r - cell.downEntry!.row));
        }
        if (cell.upEntry != null) {
          entries.add((cell.upEntry!, cell.upEntry!.row - r));
        }

        for (final (entry, index) in entries) {
          final values = entry.possibleValues;
          if (values == null) continue;
          final filtered = values.where((value) => _digitAt(value, index) == expected).toSet();
          if (filtered.length == values.length) continue;
          if (filtered.isEmpty) {
            if (trace) {
              print('KnownGridDigitsConstraint: ${entry.id} emptied at cell ($r, $c), '
                  'expected $expected');
            }
            entry.possibleValues = filtered;
            return (false, true);
          }
          entry.possibleValues = filtered;
          updated = true;
          if (trace) {
            print('KnownGridDigitsConstraint: ${entry.id} -> ${filtered.length} values');
          }
        }
      }
    }
    return (true, updated);
  }

  int _digitAt(int value, int index) {
    final text = value.toString();
    if (index < 0 || index >= text.length) return -1;
    return int.parse(text[index]);
  }

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    final grid = _grid(puzzle);
    final digits = grid.getDigits().toList();
    if (digits.length != pattern.length) return false;
    for (var i = 0; i < pattern.length; i++) {
      final char = pattern[i];
      if (char == '?') continue;
      if (digits[i] != int.parse(char)) {
        if (trace) {
          print('KnownGridDigitsConstraint: cell $i is ${digits[i]}, expected $char');
        }
        return false;
      }
    }
    return true;
  }
}
