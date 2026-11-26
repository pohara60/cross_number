import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../../puzzles/borderseries.dart';
import '../../puzzles/couples_differences.dart';
import '../../puzzles/elementary_number_theory.dart';
import '../../puzzles/thirty.dart';

/// Parity against the published answers.
///
/// These puzzles have no practical legacy run (or no legacy test), so the
/// expected entry and clue values stored in the puzzle files are the reference
/// solution. Each test asserts the first SolverV2 solution contains every
/// expected value.
void main() {
  group('SolverV2 published-answer parity', () {
    test('borderseries', () {
      final puzzle = borderseries();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      _expectValues(result, const {
        'A1': 114,
        'A3': 153,
        'A5': 81,
        'A7': 576,
        'A8': 43,
        'A9': 624,
        'A11': 154,
        'D1': 15,
        'D2': 486,
        'D3': 174,
        'D4': 376,
        'D6': 134,
        'D7': 531,
        'D10': 24,
      });
    }, timeout: Timeout(Duration(minutes: 3)));

    test('couples_differences', () {
      final puzzle = couplesDifferences();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      _expectValues(result, const {
        'I': 36,
        'II': 9,
        'III': 630,
        'IV': 2628,
        'V': 45,
        'VI': 297,
        'VII': 3996,
        'VIII': 27,
        'IX': 819,
        'X': 594,
        'A1': 84,
        'A2': 588,
        'A5': 87,
        'A7': 7538,
        'A9': 7817,
        'A11': 5813,
        'A13': 1775,
        'A15': 58,
        'A16': 187,
        'A17': 61,
        'D1': 885,
        'D2': 5771,
        'D3': 85,
        'D4': 48,
        'D6': 7187,
        'D8': 3185,
        'D10': 8357,
        'D12': 781,
        'D13': 16,
        'D14': 78,
      });
    }, timeout: Timeout(Duration(minutes: 3)));

    test('elementary_number_theory', () {
      final puzzle = elementary_number_theory();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      _expectValues(result, const {
        'A1': 64,
        'A3': 36,
        'A4': 512,
        'A6': 715,
        'A8': 571,
        'A10': 48,
        'A11': 693,
        'A12': 79,
        'A14': 17711,
        'A16': 49,
        'A18': 898,
        'A20': 47,
        'A21': 869,
        'A22': 383,
        'A23': 193,
        'A24': 10,
        'A25': 53,
        'D2': 4181,
        'D3': 356,
        'D4': 553,
        'D5': 21,
        'D7': 29791,
        'D9': 77,
        'D10': 484,
        'D13': 997,
        'D15': 1485,
        'D17': 96,
        'D18': 893,
        'D19': 830,
        'D21': 81,
      });
    }, timeout: Timeout(Duration(minutes: 3)));

    test('thirty', () {
      final puzzle = thirty();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      final values = result.solutions.first.values;
      expect(_gridRows(puzzle.grids['L']!, values), ['86624', '06800', '26624']);
      expect(_gridRows(puzzle.grids['R']!, values), ['82644', '24480', '20880']);
    }, timeout: Timeout(Duration(minutes: 3)));
  });
}

List<String> _gridRows(Grid grid, Map<String, int> values) {
  final rows = <String>[];
  for (var row = 0; row < grid.rows; row++) {
    final line = StringBuffer();
    for (var col = 0; col < grid.cols; col++) {
      final cell = grid.cells[row][col];
      final (Entry, int)? part = cell.acrossEntry != null
          ? (cell.acrossEntry!, cell.acrossIndex)
          : cell.downEntry != null
              ? (cell.downEntry!, cell.downIndex)
              : cell.upEntry != null
                  ? (cell.upEntry!, cell.upIndex)
                  : null;
      if (part == null) {
        line.write('?');
        continue;
      }
      final value = values[part.$1.id];
      line.write(value == null ? '?' : value.toString()[part.$2]);
    }
    rows.add(line.toString());
  }
  return rows;
}

void _expectValues(SolveResult result, Map<String, int> expected) {
  expect(result.solutions, isNotEmpty, reason: result.reason);
  final solution = result.solutions.first.values;
  for (final entry in expected.entries) {
    expect(solution[entry.key], entry.value, reason: entry.key);
  }
}
