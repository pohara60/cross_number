/*
# Yin Yang Puzzle Solver

## Puzzle

Yin Yang by Nod
Crossnumber Quarterly Issue 34, page 8

If a cell contains an even entered digit, then shade that cell in blue
otherwise shade the cell in orange. Ignoring bars and clue numbers, in the
filled grid all blue cells are orthogonally connected as are the orange cells.
No 2x2 cell region contains just one colour. No entry starts with zero and
entries are distinct.

```+--+--+--+--+--+--+
|1 :2 |3 :4 |5 :6 |
+::+::+::+::+::+::+
|7 :  :  |8 :  :  |
+--+--+::+::+--+::+
|9 |10:  :  |11:  |
+::+::+--+--+::+::+
|12:  |13:14:  |  |
+::+--+::+::+--+--+
|15:16:  |17:18:19|
+::+::+::+::+::+::+
|20:  |21:  |22:  |
+--+--+--+--+--+--+

Across
1 reverse of 12ac [2]
3 fourth power [2]
5 palindrome [2]
7 its digit sum is 14 [3]
8 first digit odd, multiple of 1ac [3]
10 11ac x 11ac [3]
11 see 10ac [2]
12 prime [2]
13 digit product is odd [3]
15 unclued [3]
17 palindrome [3]
20 3dn - 12ac [2]
21 see 2dn [2]
22 unclued [2]

Down
1 see 14dn [2]
2 multiple of 21ac [2]
3 its digit sum is 2 [3]
4 same digit sum as 2dn [3]
5 19dn - 11ac [2]
6 multiple of 10ac [4]
9 multiple of 16dn [4]
10 same digit sum as 5dn [2]
11 multiple of 7 [2]
13 square palindrome [3]
14 1dn x 19dn + 8ac [3]
16 1ac + 3ac [2]
18 3ac + 12ac [2]
19 prime [2]
```

## Solution

```
```

## Lessons Learned

- Uses a global leaf check for the Yin/Yang parity regions.
- Adds a puzzle-local `firstdigit` monadic function.
 */

// ignore_for_file: unused_import
import 'package:crossnumber/src/expressions/generators.dart';
import 'package:crossnumber/src/expressions/monadic.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

PuzzleDefinition yinYang() {
  var gridString = [
    '+--+--+--+--+--+--+',
    '|1 :2 |3 :4 |5 :6 |',
    '+::+::+::+::+::+::+',
    '|7 :  :  |8 :  :  |',
    '+--+--+::+::+--+::+',
    '|9 |10:  :  |11:  |',
    '+::+::+--+--+::+::+',
    '|12:  |13:14:  |  |',
    '+::+--+::+::+--+--+',
    '|15:16:  |17:18:19|',
    '+::+::+::+::+::+::+',
    '|20:  |21:  |22:  |',
    '+--+--+--+--+--+--+',
  ];

  registerPuzzleFunctions();

  final puzzle = PuzzleDefinition.fromString(
    name: 'Yin Yang',
    gridString: gridString.join('\n'),
    puzzleConstraints: [YinYangConstraint()],
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'$reverse A12')]),
      'A3': Entry(
        id: 'A3',
        constraints: [ExpressionConstraint(r'@ IF $isSquare $squareroot @')],
      ),
      'A5': Entry(id: 'A5', constraints: [ExpressionConstraint(r'#palindrome')]),
      'A7': Entry(
        id: 'A7',
        constraints: [ExpressionConstraint(r'@ IF ($digitsum @) = 14')],
      ),
      'A8': Entry(
        id: 'A8',
        constraints: [
          ExpressionConstraint(r'@ IF $isOdd $firstdigit @'),
          ExpressionConstraint(r'$multiple A1'),
        ],
      ),
      'A10': Entry(
        id: 'A10',
        constraints: [ExpressionConstraint(r'A11 * A11')],
      ),
      // 11ac is clued indirectly: see 10ac.
      'A11': Entry(id: 'A11', unclued: true),
      'A12': Entry(id: 'A12', constraints: [ExpressionConstraint(r'#prime')]),
      'A13': Entry(
        id: 'A13',
        constraints: [ExpressionConstraint(r'@ IF $isOdd $digitproduct @')],
      ),
      // 15ac is unclued.
      'A15': Entry(id: 'A15', unclued: true),
      'A17': Entry(id: 'A17', constraints: [ExpressionConstraint(r'#palindrome')]),
      'A20': Entry(
        id: 'A20',
        constraints: [ExpressionConstraint(r'D3 - A12')],
      ),
      // 21ac is clued indirectly: see 2dn.
      'A21': Entry(id: 'A21', unclued: true),
      // 22ac is unclued.
      'A22': Entry(id: 'A22', unclued: true),
      // 1dn is clued indirectly: see 14dn.
      'D1': Entry(id: 'D1', unclued: true),
      'D2': Entry(id: 'D2', constraints: [ExpressionConstraint(r'$multiple A21')]),
      'D3': Entry(
        id: 'D3',
        constraints: [ExpressionConstraint(r'@ IF ($digitsum @) = 2')],
      ),
      'D4': Entry(
        id: 'D4',
        constraints: [ExpressionConstraint(r'@ IF ($digitsum @) = ($digitsum D2)')],
      ),
      'D5': Entry(
        id: 'D5',
        constraints: [ExpressionConstraint(r'D19 - A11')],
      ),
      'D6': Entry(
        id: 'D6',
        constraints: [ExpressionConstraint(r'$multiple A10')],
      ),
      'D9': Entry(
        id: 'D9',
        constraints: [ExpressionConstraint(r'$multiple D16')],
      ),
      'D10': Entry(
        id: 'D10',
        constraints: [ExpressionConstraint(r'@ IF ($digitsum @) = ($digitsum D5)')],
      ),
      'D11': Entry(
        id: 'D11',
        constraints: [ExpressionConstraint(r'$multiple 7')],
      ),
      'D13': Entry(
        id: 'D13',
        constraints: [
          ExpressionConstraint(r'#square'),
          ExpressionConstraint(r'#palindrome'),
        ],
      ),
      'D14': Entry(
        id: 'D14',
        constraints: [ExpressionConstraint(r'D1 * D19 + A8')],
      ),
      'D16': Entry(
        id: 'D16',
        constraints: [ExpressionConstraint(r'A1 + A3')],
      ),
      'D18': Entry(
        id: 'D18',
        constraints: [ExpressionConstraint(r'A3 + A12')],
      ),
      'D19': Entry(id: 'D19', constraints: [ExpressionConstraint(r'#prime')]),
    },
    clues: {},
    variables: {},
  );

  setAnswers(puzzle);

  return puzzle;
}

void registerPuzzleFunctions() {
  final MonadicFunctionRegistry monadicFunctionRegistry = MonadicFunctionRegistry();
  monadicFunctionRegistry.registerFunction(
    'firstdigit',
    (values, {int? min, int? max}) => values.map((v) => int.parse(v.toString()[0])).toList(),
    MonadicMaxOp.limit,
  );
}

void setAnswers(PuzzleDefinition puzzle) {
  // Published answers, from the solution notes in Issue 35.
  puzzle.entries['A1']!.answer = 13;
  puzzle.entries['A3']!.answer = 16;
  puzzle.entries['A5']!.answer = 22;
  puzzle.entries['A7']!.answer = 941;
  puzzle.entries['A8']!.answer = 130;
  puzzle.entries['A10']!.answer = 400;
  puzzle.entries['A11']!.answer = 20;
  puzzle.entries['A12']!.answer = 31;
  puzzle.entries['A13']!.answer = 191;
  puzzle.entries['A15']!.answer = 322;
  puzzle.entries['A17']!.answer = 444;
  puzzle.entries['A20']!.answer = 79;
  puzzle.entries['A21']!.answer = 17;
  puzzle.entries['A22']!.answer = 73;

  puzzle.entries['D1']!.answer = 19;
  puzzle.entries['D2']!.answer = 34;
  puzzle.entries['D3']!.answer = 110;
  puzzle.entries['D4']!.answer = 610;
  puzzle.entries['D5']!.answer = 23;
  puzzle.entries['D6']!.answer = 2000;
  puzzle.entries['D9']!.answer = 7337;
  puzzle.entries['D10']!.answer = 41;
  puzzle.entries['D11']!.answer = 21;
  puzzle.entries['D13']!.answer = 121;
  puzzle.entries['D14']!.answer = 947;
  puzzle.entries['D16']!.answer = 29;
  puzzle.entries['D18']!.answer = 47;
  puzzle.entries['D19']!.answer = 43;
}

/// Checks the Yin/Yang shading rule over the completed grid.
///
/// Even entered digits are blue, odd entered digits are orange. Both colours
/// must be orthogonally connected across the whole grid (bars and clue numbers
/// are ignored) and no 2x2 block may be monochrome.
class YinYangConstraint extends PuzzleConstraintBase {
  @override
  Set<String>? get scope => null; // reads every cell in the grid

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    final grid = puzzle.grids['main'];
    if (grid == null) return false;

    final colours = List.generate(grid.rows, (_) => List<int?>.filled(grid.cols, null));
    for (var row = 0; row < grid.rows; row++) {
      for (var col = 0; col < grid.cols; col++) {
        final cell = grid.cells[row][col];
        final digits = <int>[
          if (cell.acrossEntry?.solution != null) _digitAt(cell.acrossEntry!, cell.acrossIndex),
          if (cell.downEntry?.solution != null) _digitAt(cell.downEntry!, cell.downIndex),
        ];
        if (digits.isEmpty) return false;
        if (digits.any((digit) => digit != digits.first)) return false;
        colours[row][col] = digits.first.isEven ? 0 : 1;
      }
    }

    for (var row = 0; row + 1 < grid.rows; row++) {
      for (var col = 0; col + 1 < grid.cols; col++) {
        final block = {
          colours[row][col],
          colours[row + 1][col],
          colours[row][col + 1],
          colours[row + 1][col + 1],
        };
        if (block.length == 1) {
          if (trace) print('YinYangConstraint: monochrome 2x2 block at ($row,$col)');
          return false;
        }
      }
    }

    for (final colour in [0, 1]) {
      if (!_isConnected(colours, colour, trace: trace)) return false;
    }
    return true;
  }

  static int _digitAt(Entry entry, int index) {
    final text = entry.solution!.toString();
    return text.codeUnitAt(index) - 48;
  }

  bool _isConnected(List<List<int?>> colours, int colour, {required bool trace}) {
    final rows = colours.length;
    final cols = colours.first.length;
    final target = <(int, int)>[];
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        if (colours[row][col] == colour) target.add((row, col));
      }
    }
    if (target.isEmpty) return false;

    final visited = <(int, int)>{target.first};
    final queue = <(int, int)>[target.first];
    while (queue.isNotEmpty) {
      final (row, col) = queue.removeLast();
      for (final (dr, dc) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
        final next = (row + dr, col + dc);
        if (next.$1 < 0 || next.$1 >= rows || next.$2 < 0 || next.$2 >= cols) continue;
        if (colours[next.$1][next.$2] != colour || visited.contains(next)) continue;
        visited.add(next);
        queue.add(next);
      }
    }

    final connected = visited.length == target.length;
    if (!connected && trace) {
      print('YinYangConstraint: ${colour == 0 ? 'blue' : 'orange'} region is not connected '
          '(${visited.length}/${target.length} cells).');
    }
    return connected;
  }
}
