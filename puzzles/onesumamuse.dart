/*
# OneSumAmuse Puzzle Solver

## Puzzle

One Sum Amuse, No? by Arden

In each clue the first three elements are 3-digit numbers that together comprise the nine non-zero digits. The fourth
element is the sum of the squares of the other three. Clues are given in pairs, in each pair one set of 3-digit numbers
are the reverses of the other set. Normal rules of algebra apply, all entries are distinct and do not start with zero.
The symbol ′ indicates the reverse of.

```+--+--+--+--+--+--+--+
|Aa:  :b :  :c :  :d |
+::+--+::+--+::+--+::+
|  |Be:  :  |C :  :  |
+::+::+::+--+::+--+::+
|D :  :  |Ef:  :  |  |
+::+::+--+::+--+--+::+
|F :  |G :  :  |Hg:  |
+::+--+--+::+--+::+::+
|  |J :h :  |Kj:  :  |
+::+--+::+--+::+::+::+
|L :  :  |M :  :  |  |
+::+--+::+--+::+--+::+
|N :  :  :  :  :  :  |
+--+--+--+--+--+--+--+


Clues
I sum3digitsquares(e,G,L,A)
II  sum3digitsquares(b,G',H+j,A)
III sum3digitsquares(C,B,G,a)
IV  sum3digitsquares(G',J,M-c,a)
V sum3digitsquares(G,h,M,d)
VI  sum3digitsquares(E+f+H,G',L-F,d)
VII sum3digitsquares(7*D/12,G,g,N)
VIII  sum3digitsquares(f-b/2,G',K,N)
```

## Solution

```
```

## Lessons Learned


 */

// ignore_for_file: unused_import
import 'dart:collection';
import 'dart:math';
import 'package:crossnumber/src/expressions/generators.dart';
import 'package:crossnumber/src/expressions/monadic.dart';
import 'package:crossnumber/src/expressions/polyadic.dart';
import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

import "onesumamuse_sum_squares.dart";

PuzzleDefinition onesumamuse() {
  var gridString = [
    '+--+--+--+--+--+--+--+',
    '|Aa:  :b :  :c :  :d |',
    '+::+--+::+--+::+--+::+',
    '|  |Be:  :  |C :  :  |',
    '+::+::+::+--+::+--+::+',
    '|D :  :  |Ef:  :  |  |',
    '+::+::+--+::+--+--+::+',
    '|F :  |G :  :  |Hg:  |',
    '+::+--+--+::+--+::+::+',
    '|  |J :h :  |Kj:  :  |',
    '+::+--+::+--+::+::+::+',
    '|L :  :  |M :  :  |  |',
    '+::+--+::+--+::+--+::+',
    '|N :  :  :  :  :  :  |',
    '+--+--+--+--+--+--+--+',
  ];

  // Register puzzle specific functions
  // ignore: unused_local_variable
  final monadicFunctionRegistry = MonadicFunctionRegistry();
  // monadicFunctionRegistry.registerFunction('firstfactor',
  //     (values, {int? min, int? max}) => getNthPrimeFactorList(values, 1));

  final polyadicFunctionRegistry = PolyadicFunctionRegistry();
  polyadicFunctionRegistry.registerFunction(
      'sum3digitsquares', (values, {int? min, int? max}) => sum3DigitSquares(values));

  final puzzle = PuzzleDefinition.fromString(
    name: 'OneSumAmuse',
    gridString: gridString.join('\n'),
    mappingIsKnown: true,
    puzzleConstraints: [OneSumAmuseConstraint()],
    // orderingConstraints: [OrderingConstraint(allClues: true)],
    entries: {
      'A': Entry(id: 'A', constraints: [
        ExpressionConstraint(r"£sum3digitsquares(e,G,L)"),
        ExpressionConstraint(r"£sum3digitsquares(b,'G,H+j)")
      ]),
      'a': Entry(id: 'a', constraints: [
        ExpressionConstraint(r"£sum3digitsquares(C,B,G)"),
        ExpressionConstraint(r"£sum3digitsquares('G,J,M-c)")
      ]),
      'd': Entry(id: 'd', constraints: [
        ExpressionConstraint(r"£sum3digitsquares(G,h,M)"),
        ExpressionConstraint(r"£sum3digitsquares(E+f+H,'G,L-F)")
      ]),
      'N': Entry(id: 'N', constraints: [
        ExpressionConstraint(r"£sum3digitsquares(7*D/12,G,g)"),
        ExpressionConstraint(r"£sum3digitsquares(f-b/2,'G,K)")
      ]),
    },
    clues: {
      // 'I': Clue('I', [ExpressionConstraint(r"£sum3digitsquares4(e,G,L,A)")]),
      // 'II': Clue('II', [ExpressionConstraint(r"£sum3digitsquares4(b,'G,H+j,A)")]),
      // 'III': Clue('III', [ExpressionConstraint(r"£sum3digitsquares4(C,B,G,a)")]),
      // 'IV': Clue('IV', [ExpressionConstraint(r"£sum3digitsquares4('G,J,M-c,a)")]),
      // 'V': Clue('V', [ExpressionConstraint(r"£sum3digitsquares4(G,h,M,d)")]),
      // 'VI': Clue('VI', [ExpressionConstraint(r"£sum3digitsquares4(E+f+H,'G,L-F,d)")]),
      // 'VII': Clue('VII', [ExpressionConstraint(r"£sum3digitsquares4(7*D/12,G,g,N)")]),
      // 'VIII': Clue('VIII', [ExpressionConstraint(r"£sum3digitsquares4(f-b/2,'G,K,N)")]),
    },
    variables: {
      // 'A': Variable('A', getVariableValues(2)),
    },
  );
  initPuzzle(puzzle);
  setAnswers(puzzle);
  return puzzle;
}

void initPuzzle(PuzzleDefinition puzzle) {
  computeSumOfSquares();
  var argEntryNames = "e,G,L,b,G,C,B,G,G,J,G,h,M,G,G,g,G,K".split(",").toSet().toList()..sort();
  for (var entryName in argEntryNames) {
    var entry = puzzle.entries[entryName]!;
    entry.possibleValues = allArgs;
  }
  var argSumNames = ["A", "a", "d", "N"];
  for (var entryName in argSumNames) {
    var entry = puzzle.entries[entryName]!;
    entry.possibleValues = sumOfSquares;
  }
}

List<int> sum3DigitSquares(List<dynamic> values) {
  // In each clue the first three elements are 3-digit numbers that together comprise the nine non-zero digits. The
  // fourth element is the sum of the squares of the other three.
  // Clues are given in pairs, in each pair one set of 3-digit numbers are the reverses of the other set.
  assert(values.length == 3);
  final a = values[0] as int;
  final b = values[1] as int;
  final c = values[2] as int;
  // final d = values[3] as int;

  var ordered = [a, b, c]..sort();
  final sumOfSquares = getSumOfSquaresForOrdered(ordered);
  // if (sumOfSquares == d) {
  if (sumOfSquares != null) {
    return [sumOfSquares];
  }
  return [];
  // }
  // return [];
}

// PrimeGenerator? primeGenerator;
// Set<int> getVariableValues(int length) {
// // get primes of length
//   var min = pow(10, length - 1).toInt();
//   var max = pow(10, length).toInt() - 1;
//   primeGenerator ??= GeneratorRegistry().get('prime') as PrimeGenerator;
//   final variableList = primeGenerator!.getValues(min, max).toSet();
//   return variableList;
// }

// List<int> getReversiblePrimesNDigits(int n) {
//   primeGenerator ??= GeneratorRegistry().get('prime') as PrimeGenerator;
//   var min = pow(10, n - 1).toInt();
//   var max = pow(10, n).toInt() - 1;
//   var primes = primeGenerator!.getValues(min, max);
//   return primes.where((p) {
//     var s = p.toString();
//     var rs = s.split('').reversed.join('');
//     return s != rs && primes.contains(int.parse(rs));
//   }).toList();
// }

void setAnswers(PuzzleDefinition puzzle) {
  // puzzle.clues['1D']!.answer = 11;
  // puzzle.entries['D1']!.answer = 11;
}

class OneSumAmuseConstraint extends PuzzleConstraint {
  /// Entries that take part in the four clue pairs.
  static const _scopeIds = {
    'A',
    'a',
    'd',
    'N',
    'e',
    'G',
    'L',
    'b',
    'H',
    'j',
    'C',
    'B',
    'J',
    'M',
    'c',
    'h',
    'E',
    'f',
    'F',
    'D',
    'g',
    'K',
  };

  @override
  Set<String>? get scope => _scopeIds;

  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {}

  @override
  (bool, bool) propagate(PuzzleDefinition puzzle, {bool trace = false}) {
    // SolverV2 uses the pair propagation; the legacy search order degrades when
    // these domains are filtered during backtracking. The leaf check below
    // enforces the rule in both engines.
    if (!puzzle.isV2) return (true, false);
    // Clues are given in pairs. In each pair the three 3-digit numbers of one
    // clue are the reverses of the other clue's three numbers. The `G'` term
    // already pairs G with its reverse, so each pair leaves two numbers on each
    // side to relate.
    var updated = false;

    // I: (e, G, L), II: (b, G', H+j)
    var (consistent, pairUpdated) = _propagatePair(
      puzzle,
      leftDirect: const ['e', 'L'],
      rightDirect: const ['b'],
      leftNumbers: [
        _entryValues(puzzle, 'e'),
        _entryValues(puzzle, 'G'),
        _entryValues(puzzle, 'L'),
      ],
      rightNumbers: [
        _entryValues(puzzle, 'b'),
        _reversedValue(_entryValues(puzzle, 'G')),
        _sumRange(puzzle, const ['H', 'j']),
      ],
    );
    if (!consistent) return (false, true);
    updated = updated || pairUpdated;

    // III: (C, B, G), IV: (G', J, M-c)
    (consistent, pairUpdated) = _propagatePair(
      puzzle,
      leftDirect: const ['C', 'B'],
      rightDirect: const ['J'],
      leftNumbers: [
        _entryValues(puzzle, 'C'),
        _entryValues(puzzle, 'B'),
        _entryValues(puzzle, 'G'),
      ],
      rightNumbers: [
        _reversedValue(_entryValues(puzzle, 'G')),
        _entryValues(puzzle, 'J'),
        _differenceRange(puzzle, 'M', 'c'),
      ],
    );
    if (!consistent) return (false, true);
    updated = updated || pairUpdated;

    // V: (G, h, M), VI: (E+f+H, G', L-F)
    (consistent, pairUpdated) = _propagatePair(
      puzzle,
      leftDirect: const ['h', 'M'],
      rightDirect: const [],
      leftNumbers: [
        _entryValues(puzzle, 'G'),
        _entryValues(puzzle, 'h'),
        _entryValues(puzzle, 'M'),
      ],
      rightNumbers: [
        _sumRange(puzzle, const ['E', 'f', 'H']),
        _reversedValue(_entryValues(puzzle, 'G')),
        _differenceRange(puzzle, 'L', 'F'),
      ],
    );
    if (!consistent) return (false, true);
    updated = updated || pairUpdated;

    // VII: (7*D/12, G, g), VIII: (f-b/2, G', K)
    (consistent, pairUpdated) = _propagatePair(
      puzzle,
      leftDirect: const ['g'],
      rightDirect: const ['K'],
      leftNumbers: [
        _seventhRange(puzzle),
        _entryValues(puzzle, 'G'),
        _entryValues(puzzle, 'g'),
      ],
      rightNumbers: [
        _halfDifferenceRange(puzzle, 'f', 'b'),
        _reversedValue(_entryValues(puzzle, 'G')),
        _entryValues(puzzle, 'K'),
      ],
    );
    if (!consistent) return (false, true);
    updated = updated || pairUpdated;

    return (true, updated);
  }

  (bool, bool) _propagatePair(
    PuzzleDefinition puzzle, {
    required List<String> leftDirect,
    required List<String> rightDirect,
    required List<bool Function(int)> leftNumbers,
    required List<bool Function(int)> rightNumbers,
  }) {
    var updated = false;
    for (final id in leftDirect) {
      final (consistent, changed) = _filterEntry(
        puzzle,
        id,
        (value) => rightNumbers.any((test) => test(_reverse(value))),
      );
      if (!consistent) return (false, true);
      updated = updated || changed;
    }
    for (final id in rightDirect) {
      final (consistent, changed) = _filterEntry(
        puzzle,
        id,
        (value) => leftNumbers.any((test) => test(_reverse(value))),
      );
      if (!consistent) return (false, true);
      updated = updated || changed;
    }
    return (true, updated);
  }

  (bool, bool) _filterEntry(PuzzleDefinition puzzle, String id, bool Function(int) test) {
    final entry = puzzle.entries[id];
    if (entry == null) return (true, false);
    final values = entry.possibleValues;
    if (values == null) return (true, false);
    final filtered = values.where(test).toSet();
    if (filtered.length == values.length) return (true, false);
    entry.possibleValues = filtered;
    return (filtered.isNotEmpty, true);
  }

  /// Membership test for an entry's domain. A missing domain cannot prune.
  bool Function(int) _entryValues(PuzzleDefinition puzzle, String id) {
    final values = puzzle.entries[id]?.possibleValues;
    if (values == null) return (_) => true;
    return values.contains;
  }

  bool Function(int) _reversedValue(bool Function(int) test) {
    return (value) => test(_reverse(value));
  }

  static int _minValue(Set<int> values) => values.reduce((a, b) => a < b ? a : b);

  static int _maxValue(Set<int> values) => values.reduce((a, b) => a > b ? a : b);

  /// Membership test for a sum of entries.
  bool Function(int) _sumRange(PuzzleDefinition puzzle, List<String> ids) {
    var min = 0;
    var max = 0;
    for (final id in ids) {
      final values = puzzle.entries[id]?.possibleValues;
      if (values == null || values.isEmpty) return (_) => true;
      min += _minValue(values);
      max += _maxValue(values);
    }
    return (value) => value >= min && value <= max;
  }

  /// Membership test for `left - right`.
  bool Function(int) _differenceRange(PuzzleDefinition puzzle, String leftId, String rightId) {
    final left = puzzle.entries[leftId]?.possibleValues;
    final right = puzzle.entries[rightId]?.possibleValues;
    if (left == null || right == null || left.isEmpty || right.isEmpty) return (_) => true;
    final min = _minValue(left) - _maxValue(right);
    final max = _maxValue(left) - _minValue(right);
    return (value) => value >= min && value <= max;
  }

  /// Membership test for `7*D/12`.
  bool Function(int) _seventhRange(PuzzleDefinition puzzle) {
    final values = puzzle.entries['D']?.possibleValues;
    if (values == null || values.isEmpty) return (_) => true;
    final min = 7 * _minValue(values) ~/ 12;
    final max = 7 * _maxValue(values) ~/ 12;
    return (value) => value >= min && value <= max;
  }

  /// Membership test for `left - right/2`.
  bool Function(int) _halfDifferenceRange(PuzzleDefinition puzzle, String leftId, String rightId) {
    final left = puzzle.entries[leftId]?.possibleValues;
    final right = puzzle.entries[rightId]?.possibleValues;
    if (left == null || right == null || left.isEmpty || right.isEmpty) return (_) => true;
    final min = _minValue(left) - _maxValue(right) ~/ 2;
    final max = _maxValue(left) - _minValue(right) ~/ 2;
    return (value) => value >= min && value <= max;
  }

  @override
  (bool, bool) enforceDistinct(PuzzleDefinition puzzle, {bool trace = false}) => (true, false);

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    final values = <String, int>{};
    for (final entry in puzzle.entries.values) {
      final value = entry.solution;
      if (value == null) return false;
      values[entry.id] = value;
    }
    final matches = pairsMatchValues(values);
    if (!matches && trace) {
      print('OneSumAmuseConstraint: clue reverse pairs do not match');
    }
    return matches;
  }

  /// True when the four clue pairs satisfy the reverse-set rule.
  static bool pairsMatch(PuzzleDefinition puzzle) {
    final values = <String, int>{};
    for (final entry in puzzle.entries.values) {
      final value = entry.solution;
      if (value == null) return false;
      values[entry.id] = value;
    }
    return pairsMatchValues(values);
  }

  /// True when [values] satisfies the four clue pairs' reverse-set rule.
  static bool pairsMatchValues(Map<String, int> values) {
    int? value(String id) => values[id];
    int? reversed(String id) {
      final current = value(id);
      return current == null ? null : _reverse(current);
    }

    bool match(List<int?> left, List<int?> right) {
      if (left.any((element) => element == null) || right.any((element) => element == null)) {
        return false;
      }
      final leftReversed = left.map((element) => _reverse(element!)).toSet();
      final rightSet = right.map((element) => element!).toSet();
      return leftReversed.length == rightSet.length && leftReversed.containsAll(rightSet);
    }

    final H = value('H');
    final j = value('j');
    final M = value('M');
    final c = value('c');
    final E = value('E');
    final f = value('f');
    final L = value('L');
    final F = value('F');
    final D = value('D');
    final b = value('b');
    final seventh = (D != null && D % 12 == 0) ? 7 * D ~/ 12 : null;
    final halfDifference = (f != null && b != null && b % 2 == 0) ? f - b ~/ 2 : null;

    return match(
          [value('e'), value('G'), value('L')],
          [value('b'), reversed('G'), (H != null && j != null) ? H + j : null],
        ) &&
        match(
          [value('C'), value('B'), value('G')],
          [reversed('G'), value('J'), (M != null && c != null) ? M - c : null],
        ) &&
        match(
          [value('G'), value('h'), value('M')],
          [
            (E != null && f != null && H != null) ? E + f + H : null,
            reversed('G'),
            (L != null && F != null) ? L - F : null
          ],
        ) &&
        match(
          [seventh, value('G'), value('g')],
          [halfDifference, reversed('G'), value('K')],
        );
  }

  static int _reverse(int value) => int.parse(value.toString().split('').reversed.join(''));

  @override
  void onBacktrackingStart(PuzzleDefinition puzzle, {bool trace = false}) {}
}

Map<List<int>, int> results = {};
var firstArg = <int>{};
var secondArg = <int>{};
var thirdArg = <int>{};
var sumOfSquares = <int>{};
var allArgs = <int>{};

void computeSumOfSquares() {
  results = getSumOfSquares();
  print('Total results found: ${results.length}');
  firstArg = results.keys.map((k) => k[0]).toSet();
  secondArg = results.keys.map((k) => k[1]).toSet();
  thirdArg = results.keys.map((k) => k[2]).toSet();
  sumOfSquares = results.values.toSet();
  allArgs = firstArg.union(secondArg).union(thirdArg);
  print('Unique A value count: ${firstArg.length}');
  print('Unique B value count: ${secondArg.length}');
  print('Unique C value count: ${thirdArg.length}');
  print('Unique Sum value count: ${sumOfSquares.length}');
  print('Unique All Args value count: ${allArgs.length}');
}

int? getSumOfSquaresForOrdered(List<int> ordered) {
  return results[ordered];
}
