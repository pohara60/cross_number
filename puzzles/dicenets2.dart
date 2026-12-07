/*
Dice Nets 2

Dice Nets puzzles use a grid of across and down entries. Every digit is in the
range 1 to 6, the entries are distinct, and no entry starts with zero.

Lessons learned
- `#Power3` means a power with exponent at least 3, so 16 is allowed but 25 is not.
- Still under investigation: the `$multiple #Power3` / `#Triangular - A29`
  combination empties A19 during propagation.

This file is intentionally NOT registered in `tool/puzzle_catalogue.dart` while
it is being debugged.
*/

// ignore_for_file: unused_import

import 'package:crossnumber/src/expressions/generators.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

PuzzleDefinition dicenets2() {
  registerDiceNetsFunctions();

  var gridString = [
    '+--+--+--+--+--+--+--+--+',
    '|1 :2 :3 :  |4 :5 :6 :7 |',
    '+::+::+::+--+--+::+::+::+',
    '|  |  |8 :9 :  :  |  |  |',
    '+::+::+--+::+--+::+::+--+',
    '|10:  :11|12:13:  |14:15|',
    '+::+::+::+::+::+::+::+::+',
    '|16:  :  |  |17:  :  :  |',
    '+--+::+::+::+::+::+--+::+',
    '|18:  :  :  :  |19:20|  |',
    '+::+::+--+::+::+--+::+::+',
    '|  |21:22|23:  :24:  :  |',
    '+::+--+::+::+::+::+::+--+',
    '|25:26:  :  |  |27:  :28|',
    '+::+::+::+::+::+::+::+::+',
    '|29:  |30:  :  |31:  :  |',
    '+--+::+::+--+::+--+::+::+',
    '|32|  |33:  :  :34|  |  |',
    '+::+::+::+--+--+::+::+::+',
    '|35:  :  :  |36:  :  :  |',
    '+--+--+--+--+--+--+--+--+',
  ];

  final puzzle = PuzzleDefinition.fromString(
    name: 'DiceNets2',
    gridString: gridString.join('\n'),
    digitConstraint: '1,6',
    puzzleConstraints: [DiceNetsConstraint()],
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'#Prime')]),
      'A4': Entry(id: 'A4', constraints: [ExpressionConstraint(r'#Power3')]),
      'A8': Entry(id: 'A8', constraints: [ExpressionConstraint(r'#Triangular - A18')]),
      'A10': Entry(id: 'A10', constraints: [ExpressionConstraint(r'$multiple D34')]),
      'A12': Entry(id: 'A12', constraints: [ExpressionConstraint(r'$isEven #Square')]),
      'A14': Entry(id: 'A14', constraints: [ExpressionConstraint(r'#Triangular')]),
      'A16': Entry(id: 'A16', constraints: [ExpressionConstraint(r'#Triangular - A31')]),
      'A17': Entry(id: 'A17', constraints: [ExpressionConstraint(r'$multiple D7')]),
      'A18': Entry(id: 'A18', constraints: [ExpressionConstraint(r'#Triangular')]),
      'A19': Entry(id: 'A19', constraints: [ExpressionConstraint(r'#Triangular - A29')]),
      'A21': Entry(id: 'A21', constraints: [ExpressionConstraint(r'#Power3')]),
      'A23': Entry(id: 'A23', constraints: [ExpressionConstraint(r'$multiple D32')]),
      'A25': Entry(id: 'A25', constraints: [ExpressionConstraint(r'#Prime')]),
      'A27': Entry(id: 'A27', constraints: [ExpressionConstraint(r'#Square - A16')]),
      'A29': Entry(id: 'A29', constraints: [ExpressionConstraint(r'$multiple #Power3')]),
      'A30': Entry(id: 'A30', constraints: [ExpressionConstraint(r'#Square + D24')]),
      'A31': Entry(id: 'A31', constraints: [ExpressionConstraint(r'#Square - A16')]),
      'A33': Entry(id: 'A33', constraints: [ExpressionConstraint(r'$multiple A30')]),
      'A35': Entry(id: 'A35', constraints: [ExpressionConstraint(r'#Triangular')]),
      'A36': Entry(id: 'A36', constraints: [ExpressionConstraint(r'$jumble D1')]),
      'D1': Entry(id: 'D1', constraints: [ExpressionConstraint(r'#Square')]),
      'D2': Entry(id: 'D2', constraints: [ExpressionConstraint(r'#Square')]),
      'D3': Entry(id: 'D3', constraints: [ExpressionConstraint(r'#product3primes')]),
      'D5': Entry(id: 'D5', constraints: [ExpressionConstraint(r'#product3primes')]),
      'D6': Entry(id: 'D6', constraints: [ExpressionConstraint(r'D7 + D18')]),
      'D7': Entry(id: 'D7', constraints: [ExpressionConstraint(r'#Power3')]),
      'D9': Entry(id: 'D9', constraints: [ExpressionConstraint(r'#Triangular')]),
      'D11': Entry(id: 'D11', constraints: [ExpressionConstraint(r'2 * #Square')]),
      'D13': Entry(id: 'D13', constraints: [ExpressionConstraint(r'#Square')]),
      'D15': Entry(id: 'D15', constraints: [ExpressionConstraint(r'#Square')]),
      'D18': Entry(id: 'D18', constraints: [ExpressionConstraint(r'#Power3')]),
      'D20': Entry(id: 'D20', constraints: [ExpressionConstraint(r'#Square')]),
      'D22': Entry(id: 'D22', constraints: [ExpressionConstraint(r'$multiple $square D32')]),
      'D24': Entry(id: 'D24', constraints: [ExpressionConstraint(r'#sumConsecutiveSquares')]),
      'D26': Entry(id: 'D26', constraints: [ExpressionConstraint(r'#Triangular / 2')]),
      'D28': Entry(id: 'D28', constraints: [ExpressionConstraint(r'#Square')]),
      'D32': Entry(id: 'D32', constraints: [ExpressionConstraint(r'A19 - D7')]),
      'D34': Entry(id: 'D34', constraints: [ExpressionConstraint(r'#Prime')]),
    },
    clues: {},
    variables: {},
  );

  for (final entry in puzzle.entries.values) {
    if (entry.length > 5) entry.useLengthRange = true;
  }

  setAnswers(puzzle);
  return puzzle;
}

void registerDiceNetsFunctions() {
  final registry = GeneratorRegistry();
  registry.register('Prime', registry.get('prime')!);
  registry.register('Power3', registry.get('powers3')!);
  registry.register('Square', registry.get('square')!);
  registry.register('Triangular', registry.get('triangular')!);
  registry.register('product3primes', Product3PrimesGenerator());
  registry.register('sumConsecutiveSquares', SumConsecutiveSquaresGenerator());
}

class Product3PrimesGenerator implements Generator {
  final List<int> _values = [];
  int _max = 0;

  @override
  List<int> getValues(int min, int max) {
    _extend(max);
    return _values.where((value) => value >= min && value <= max).toList();
  }

  void _extend(int max) {
    if (max <= _max) return;
    final primes = (GeneratorRegistry().get('prime') as PrimeGenerator).getValues(2, max);
    final products = <int>{};
    for (var a = 0; a < primes.length; a++) {
      for (var b = a + 1; b < primes.length; b++) {
        final ab = primes[a] * primes[b];
        if (ab > max) break;
        for (var c = b + 1; c < primes.length; c++) {
          final product = ab * primes[c];
          if (product > max) break;
          products.add(product);
        }
      }
    }
    _values
      ..clear()
      ..addAll(products.toList()..sort());
    _max = max;
  }
}

class SumConsecutiveSquaresGenerator implements Generator {
  final List<int> _values = [];
  int _max = 0;

  @override
  List<int> getValues(int min, int max) {
    _extend(max);
    return _values.where((value) => value >= min && value <= max).toList();
  }

  void _extend(int max) {
    if (max <= _max) return;
    final values = <int>{};
    for (var start = 1; start * start <= max; start++) {
      var sum = 0;
      for (var n = start; sum <= max; n++) {
        sum += n * n;
        if (n > start) values.add(sum);
        if (sum > max) break;
      }
    }
    _values
      ..clear()
      ..addAll(values.toList()..sort());
    _max = max;
  }
}

class DiceNetsConstraint extends PuzzleConstraint {
  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {}

  @override
  (bool, bool) propagate(PuzzleDefinition puzzle, {bool trace = false}) {
    final a19 = puzzle.entries['A19'];
    final a29 = puzzle.entries['A29'];
    if (a19 == null || a29 == null) return (true, false);
    if (a19.possibleValues == null || a29.possibleValues == null) return (true, false);

    final triangles = (GeneratorRegistry().get('triangular') as Generator).getValues(1, 2000);
    final values = <int>{};
    for (final triangle in triangles) {
      for (final a29Value in a29.possibleValues!) {
        final value = triangle - a29Value;
        if (value < 11 || value > 69) continue;
        if (value.toString().split('').any((d) => d == '0' || int.parse(d) > 6)) continue;
        values.add(value);
      }
    }
    final before = a19.possibleValues!.length;
    a19.possibleValues = a19.possibleValues!.intersection(values);
    return (a19.possibleValues!.isNotEmpty, a19.possibleValues!.length != before);
  }

  @override
  (bool, bool) enforceDistinct(PuzzleDefinition puzzle, {bool trace = false}) => (true, false);

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) => true;

  @override
  void onBacktrackingStart(PuzzleDefinition puzzle, {bool trace = false}) {}
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 3541;
  puzzle.entries['A4']!.answer = 1331;
  puzzle.entries['A8']!.answer = 2156;
  puzzle.entries['A10']!.answer = 322;
  puzzle.entries['A12']!.answer = 324;
  puzzle.entries['A14']!.answer = 45;
  puzzle.entries['A16']!.answer = 664;
  puzzle.entries['A17']!.answer = 6416;
  puzzle.entries['A18']!.answer = 35245;
  puzzle.entries['A19']!.answer = 51;
  puzzle.entries['A21']!.answer = 64;
  puzzle.entries['A23']!.answer = 63245;
  puzzle.entries['A25']!.answer = 2153;
  puzzle.entries['A27']!.answer = 632;
  puzzle.entries['A29']!.answer = 54;
  puzzle.entries['A30']!.answer = 314;
  puzzle.entries['A31']!.answer = 561;
  puzzle.entries['A33']!.answer = 2512;
  puzzle.entries['A35']!.answer = 5356;
  puzzle.entries['A36']!.answer = 3316;
  puzzle.entries['D1']!.answer = 3136;
  puzzle.entries['D2']!.answer = 512656;
  puzzle.entries['D3']!.answer = 42;
  puzzle.entries['D5']!.answer = 36445;
  puzzle.entries['D6']!.answer = 3141;
  puzzle.entries['D7']!.answer = 16;
  puzzle.entries['D9']!.answer = 1314631;
  puzzle.entries['D11']!.answer = 242;
  puzzle.entries['D13']!.answer = 2653641;
  puzzle.entries['D15']!.answer = 5625;
  puzzle.entries['D18']!.answer = 3125;
  puzzle.entries['D20']!.answer = 143641;
  puzzle.entries['D22']!.answer = 45325;
  puzzle.entries['D24']!.answer = 265;
  puzzle.entries['D26']!.answer = 1463;
  puzzle.entries['D28']!.answer = 2116;
  puzzle.entries['D32']!.answer = 35;
  puzzle.entries['D34']!.answer = 23;
}
