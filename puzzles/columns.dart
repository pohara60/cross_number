/*
It's All About Columns by MatriX

No entry starts with zero and all entries are distinct. The completed grid has
the property that the column entries and any unchecked digits in a column are
somehow connected.

Lessons learned
- No additional lessons recorded.
*/

// ignore_for_file: unused_import

import 'dart:math';

import 'package:crossnumber/src/expressions/generators.dart';
import 'package:crossnumber/src/expressions/monadic.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

PuzzleDefinition columns() {
  // It's All About Columns by MatriX
  //
  // No entry starts with zero and all entries are distinct. The completed grid
  // has the property that the column entries and any unchecked digits in a
  // column are somehow connected.

  var gridString = [
    '+--+--+--+--+--+',
    '|1 :  :2 |3 :4 |',
    '+::+--+::+::+::+',
    '|5 :6 |7 :  :  |',
    '+::+::+--+::+::+',
    '|8 :  :9 |10:  |',
    '+::+::+::+--+::+',
    '|11:  |12:  :  |',
    '+--+--+--+--+--+',
  ];

  registerColumnsFunctions();

  final puzzle = PuzzleDefinition.fromString(
    name: 'Columns',
    gridString: gridString.join('\n'),
    entries: {
      'A1': Entry(id: 'A1', constraints: [ExpressionConstraint(r'$isPalindrome $lt A12')]),
      'A3': Entry(id: 'A3', constraints: [ExpressionConstraint(r'#triangular - A1')]),
      'A5': Entry(id: 'A5', constraints: [ExpressionConstraint(r'#harshad')]),
      'A7': Entry(
        id: 'A7',
        constraints: [
          ExpressionConstraint(r'$isAscendingDigits @'),
          ExpressionConstraint(r'@ IF (@ % $digitsum @) = 0'),
        ],
      ),
      'A8': Entry(id: 'A8', constraints: [ExpressionConstraint(r'$isDescendingDigits $multiple A10')]),
      'A10': Entry(id: 'A10', constraints: [ExpressionConstraint(r'$reverse $digitproduct A5')]),
      'A11': Entry(id: 'A11', constraints: [ExpressionConstraint(r'$adjacentprime A10')]),
      'A12': Entry(id: 'A12', constraints: [ExpressionConstraint(r'A8 - #triangular')]),
      'D1': Entry(id: 'D1', constraints: [ExpressionConstraint(r'#product4primes')]),
      'D2': Entry(id: 'D2', constraints: [ExpressionConstraint(r'$factor A5')]),
      'D3': Entry(id: 'D3', constraints: [ExpressionConstraint(r'#triangular - D6')]),
      'D4': Entry(id: 'D4', constraints: [ExpressionConstraint(r'#product4primes')]),
      'D6': Entry(id: 'D6', constraints: [ExpressionConstraint(r'$multiple A3')]),
      'D9': Entry(id: 'D9', constraints: [ExpressionConstraint(r'$factor D2')]),
    },
    clues: {},
    variables: {},
  );

  setAnswers(puzzle);
  return puzzle;
}

void registerColumnsFunctions() {
  final monadic = MonadicFunctionRegistry();
  monadic.registerFunction(
    'adjacentprime',
    (values, {int? min, int? max}) {
      if (values.isEmpty) return <int>[];
      final limit = values.reduce((a, b) => a > b ? a : b) * 2;
      final primes = (GeneratorRegistry().get('prime') as PrimeGenerator).getValues(2, limit);
      final result = <int>[];
      for (final value in values) {
        final index = primes.indexOf(value);
        if (index < 0) continue;
        if (index > 0) result.add(primes[index - 1]);
        if (index < primes.length - 1) result.add(primes[index + 1]);
      }
      return result;
    },
    MonadicMaxOp.limit,
  );

  GeneratorRegistry().register('product4primes', Product4PrimesGenerator());
}

class Product4PrimesGenerator implements Generator {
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
      for (var b = a; b < primes.length; b++) {
        final ab = primes[a] * primes[b];
        if (ab > max) break;
        for (var c = b; c < primes.length; c++) {
          final abc = ab * primes[c];
          if (abc > max) break;
          for (var d = c; d < primes.length; d++) {
            final product = abc * primes[d];
            if (product > max) break;
            products.add(product);
          }
        }
      }
    }
    _values
      ..clear()
      ..addAll(products.toList()..sort());
    _max = max;
  }
}

void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 424;
  puzzle.entries['A3']!.answer = 11;
  puzzle.entries['A5']!.answer = 84;
  puzzle.entries['A7']!.answer = 234;
  puzzle.entries['A8']!.answer = 621;
  puzzle.entries['A10']!.answer = 23;
  puzzle.entries['A11']!.answer = 29;
  puzzle.entries['A12']!.answer = 450;
  puzzle.entries['D1']!.answer = 4862;
  puzzle.entries['D2']!.answer = 42;
  puzzle.entries['D3']!.answer = 132;
  puzzle.entries['D4']!.answer = 1430;
  puzzle.entries['D6']!.answer = 429;
  puzzle.entries['D9']!.answer = 14;
}
