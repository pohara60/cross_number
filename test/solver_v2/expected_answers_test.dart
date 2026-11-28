import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import '../../puzzles/borderseries.dart';
import '../../puzzles/couples_differences.dart';
import '../../puzzles/die_another_day.dart';
import '../../puzzles/elementary_number_theory.dart';
import '../../puzzles/onesumamuse.dart';
import '../../puzzles/splits.dart';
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

    test('onesumamuse finds a grid-consistent solution', () {
      final puzzle = onesumamuse();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      _expectGridConsistent(puzzle, result.solutions.first.values);
    }, timeout: Timeout(Duration(minutes: 2)));

    test('die_another_day', () {
      final puzzle = dieAnotherDay();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      _expectValues(result, const {
        'A': 66,
        'W': 1,
        'X': 6,
        'Y': 4,
        'Z': 5,
        'T.A1': 6545,
        'T.A5': 5644,
        'T.A6': 6666,
        'T.A7': 1444,
        'T.D1': 6561,
        'T.D2': 5664,
        'T.D3': 4464,
        'T.D4': 5464,
        'F.A1': 4413,
        'F.A5': 6511,
        'F.A6': 4522,
        'F.A7': 4225,
        'F.D1': 4644,
        'F.D2': 4552,
        'F.D3': 1122,
        'F.D4': 3125,
        'R.A1': 5156,
        'R.A5': 4355,
        'R.A6': 5344,
        'R.A7': 2116,
        'R.D1': 5452,
        'R.D2': 1331,
        'R.D3': 5541,
        'R.D4': 6546,
      });
    }, timeout: Timeout(Duration(minutes: 3)));

    test('splits', () {
      final puzzle = splits();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      final solution = result.solutions.first;
      for (final entry in puzzle.entries.values) {
        expect(solution.values[entry.id], entry.answer, reason: entry.id);
      }
      expect(solution.clueEntries, {
        'A': 'D4',
        'B': 'D17',
        'C': 'D3',
        'D': 'A5',
        'E': 'D18',
        'F': 'A15',
        'G': 'D16',
        'H': 'A20',
        'I': 'D6',
        'K': 'A21',
        'L': 'A11',
        'M': 'A7',
        'N': 'A8',
        'O': 'A10',
        'P': 'D13',
        'Q': 'D5',
        'R': 'D2',
        'S': 'A17',
        'T': 'A22',
        'U': 'A19',
        'V': 'A1',
        'W': 'D14',
        'X': 'D9',
        'Y': 'A12',
        'Z': 'D7',
      });
    }, timeout: Timeout(Duration(minutes: 2)));
  });
}

void _expectGridConsistent(PuzzleDefinition puzzle, Map<String, int> values) {
  for (final entry in puzzle.entries.values) {
    expect(values[entry.id], isNotNull, reason: '${entry.id} unsolved');
  }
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
          for (final (entry, index) in parts)
            if (values[entry.id] != null) _digitAt(values[entry.id]!, index),
        };
        expect(digits, hasLength(1), reason: 'grid ${grid.name} cell ($row,$col)');
      }
    }
  }
}

String _digitAt(int value, int index) {
  final text = value.toString();
  return index >= 0 && index < text.length ? text[index] : '';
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
