import 'dart:math';

import 'package:crossnumber/src/expressions/merge.dart';

abstract class Generator {
  List<int> getValues(int min, int max);
}

abstract class CachedGenerator extends Generator {
  final List<int> _values = [];
  int _maxExtended = 0;

  void _extend(int max);

  /// Extends the cache at most once per increasing [max].
  ///
  /// A sparse generator's largest value is often below the requested maximum
  /// (for example, the largest sum of two primes below 10000 is 9998). Using
  /// the last value as the bound would re-run the expensive extension on every
  /// lookup.
  void _ensureExtended(int max) {
    if (max <= _maxExtended) return;
    _extend(max);
    _maxExtended = max;
  }

  /// Extends the cache to [max] without materialising the filtered list.
  ///
  /// Call this before many [contains] checks so the expensive extension runs
  /// once rather than once per candidate value.
  void ensureExtended(int max) => _ensureExtended(max);

  @override
  List<int> getValues(int min, int max) {
    _ensureExtended(max);
    return _values.where((p) => p >= min && p <= max).toList();
  }

  bool contains(int n) {
    _ensureExtended(n);
    if (_valueSet == null || _setLength != _values.length) {
      _valueSet = _values.toSet();
      _setLength = _values.length;
    }
    return _valueSet!.contains(n);
  }

  Set<int>? _valueSet;
  int _setLength = -1;
}

class PrimeGenerator extends CachedGenerator {
  PrimeGenerator() {
    _values.addAll([2, 3]);
  }

  @override
  void _extend(int max) {
    var maxCached = _values.last;
    if (max > maxCached) {
      for (var i = maxCached + 2; i <= max; i = i + 2) {
        if (_isPrime(i)) {
          _values.add(i);
        }
      }
    }
  }

  bool _isPrime(int n) {
    if (n <= 1) return false;
    var root = sqrt(n).toInt();
    for (var i in _values) {
      if (i > root) break;
      if (n % i == 0) return false;
    }
    return true;
  }
}

class PerfectGenerator extends CachedGenerator {
  PerfectGenerator() {
    _values.addAll([6, 28, 496, 8128, 33550336, 8589869056]);
  }

  @override
  void _extend(int max) {
    var maxCached = _values.last;
    if (max > maxCached) {
      throw GeneratorException('Perfect numbers are hard-code up to $maxCached');
    }
  }
}

class TwoDigitPrimeGenerator extends CachedGenerator {
  TwoDigitPrimeGenerator() {
    _values.addAll([11, 13]);
  }

  @override
  void _extend(int max) {
    var max2digits = max >= 100 ? 99 : max;
    var maxCached = _values.last;
    if (max2digits > maxCached) {
      var primeGenerator = GeneratorRegistry().get('prime') as PrimeGenerator;
      final primes = primeGenerator.getValues(maxCached + 1, max2digits);
      _values.addAll(primes);
    }
  }
}

class TwoDigitPrimeToPrimePowerGenerator extends CachedGenerator {
  TwoDigitPrimeToPrimePowerGenerator() {
    _values.addAll([121]);
  }

  @override
  void _extend(int max) {
    var twoDigitPrimeGenerator = GeneratorRegistry().get('twodigitprime') as TwoDigitPrimeGenerator;
    var primeGenerator = GeneratorRegistry().get('prime') as PrimeGenerator;

    var twoDigitPrimes = twoDigitPrimeGenerator.getValues(10, 99);
    var min2digitPrime = twoDigitPrimes.first;
    var max2digitPrime = twoDigitPrimes.last;

    var min = _values.last + 1;
    var maxPower = log(max) ~/ log(min2digitPrime);
    var minPower = log(min) ~/ log(max2digitPrime);
    var primePowers = primeGenerator.getValues(minPower, maxPower);
    var newValues = <int>[];
    for (var prime in twoDigitPrimes) {
      for (var power in primePowers) {
        var value = pow(prime, power).toInt();
        if (value > max) break;
        if (value < min) continue;
        newValues.add(value);
      }
    }
    newValues.sort();
    _values.addAll(newValues);
  }
}

class SumTwoPrimesGenerator extends CachedGenerator {
  SumTwoPrimesGenerator() {
    _values.addAll([5, 7, 8, 9]);
  }

  @override
  void _extend(int max) {
    if (max <= _values.last) return;
    var maxPrime = max - 2;
    if (maxPrime < 7) {
      return;
    }
    var primeGenerator = GeneratorRegistry().get('prime') as PrimeGenerator;
    final primes = primeGenerator.getValues(2, maxPrime);
    var newValues = <int>{};
    for (var p1 in primes) {
      if (p1 > maxPrime) break;
      var maxP2 = max - p1;
      for (var p2 in primes) {
        if (p2 <= p1) continue;
        if (p2 > maxP2) break;
        var sum12 = p1 + p2;
        if (sum12 <= _values.last) continue;
        if (sum12 > max) break;
        // print('Adding sum of $p1+$p2: $sum12');
        newValues.add(sum12);
      }
    }
    final sorted = newValues.toList()..sort();
    _values.addAll(sorted);
  }
}

class ProductTwoPrimesGenerator extends CachedGenerator {
  ProductTwoPrimesGenerator() {
    _values.addAll([6, 10, 14, 15, 21]);
  }

  @override
  void _extend(int max) {
    if (max <= _values.last) return;
    var maxPrime = max ~/ 2;
    if (maxPrime < 7) {
      return;
    }
    var primeGenerator = GeneratorRegistry().get('prime') as PrimeGenerator;
    final primes = primeGenerator.getValues(2, maxPrime);
    var newValues = <int>{};
    for (var p1 in primes) {
      if (p1 > maxPrime) break;
      var maxP2 = max ~/ p1;
      for (var p2 in primes) {
        if (p2 <= p1) continue;
        if (p2 > maxP2) break;
        var prod12 = p1 * p2;
        if (prod12 <= _values.last) continue;
        if (prod12 > max) break;
        // print('Adding product of $p1*$p2: $prod12');
        newValues.add(prod12);
      }
    }
    final sorted = newValues.toList()..sort();
    _values.addAll(sorted);
  }
}

class ProductFivePrimesGenerator extends CachedGenerator {
  ProductFivePrimesGenerator() {
    _values.addAll([2310]);
  }

  @override
  void _extend(int max) {
    if (max <= _values.last) return;
    var maxPrime = max ~/ 2 ~/ 3 ~/ 5 ~/ 7;
    if (maxPrime < 11) {
      return;
    }
    var primeGenerator = GeneratorRegistry().get('prime') as PrimeGenerator;
    final primes = primeGenerator.getValues(2, maxPrime);
    var newValues = <int>{};
    for (var p1 in primes) {
      if (p1 > maxPrime) break;
      var maxP2 = max ~/ p1 ~/ p1 ~/ p1 ~/ p1;
      for (var p2 in primes) {
        if (p2 <= p1) continue;
        if (p2 > maxP2) break;
        var prod12 = p1 * p2;
        var maxP3 = max ~/ prod12 ~/ p2 ~/ p2;
        for (var p3 in primes) {
          if (p3 <= p2) continue;
          if (p3 > maxP3) break;
          var prod123 = prod12 * p3;
          var maxP4 = max ~/ prod123 ~/ p3;
          for (var p4 in primes) {
            if (p4 <= p3) continue;
            if (p4 > maxP4) break;
            var prod1234 = prod123 * p4;
            var maxP5 = max ~/ prod1234;
            for (var p5 in primes) {
              if (p5 <= p4) continue;
              if (p5 > maxP5) break;
              var prod12345 = prod1234 * p5;
              if (prod12345 <= _values.last) continue;
              if (prod12345 > max) break;
              // print('Adding product of $p1*$p2*$p3*$p4*$p5: $prod12345');
              newValues.add(prod12345);
            }
          }
        }
      }
    }
    final sorted = newValues.toList()..sort();
    _values.addAll(sorted);
  }
}

class TriangularGenerator extends CachedGenerator {
  int _i = 1; // The current index for triangular numbers

  @override
  void _extend(int max) {
    var maxCached = _values.isEmpty ? 0 : _values.last;
    if (max > maxCached) {
      var triangular = maxCached + _i;
      while (triangular <= max) {
        if (triangular > maxCached) {
          _values.add(triangular);
          maxCached = triangular;
        }
        _i++;
        triangular = maxCached + _i;
      }
    }
  }
}

class FibonacciGenerator extends CachedGenerator {
  int _a = 0;
  int _b = 1;

  @override
  void _extend(int max) {
    var maxCached = _values.isEmpty ? 0 : _values.last;
    if (max > maxCached) {
      while (_b <= max) {
        if (_b > maxCached) _values.add(_b);
        var next = _a + _b;
        _a = _b;
        _b = next;
      }
    }
  }
}

class FactorialGenerator extends CachedGenerator {
  int _i = 1;
  int _factorial = 1;

  @override
  void _extend(int max) {
    var maxCached = _values.isEmpty ? 0 : _values.last;
    if (max > maxCached) {
      while (_factorial <= max) {
        if (_factorial > maxCached) _values.add(_factorial);
        _i++;
        _factorial *= _i;
      }
    }
  }
}

class SquareGenerator extends CachedGenerator {
  int _i = 1;

  @override
  void _extend(int max) {
    var maxCached = _values.isEmpty ? 0 : _values.last;
    if (max > maxCached) {
      var square = _i * _i;
      while (square <= max) {
        if (square > maxCached) _values.add(square);
        _i++;
        square = _i * _i;
      }
    }
  }
}

class CubeGenerator extends CachedGenerator {
  int _i = 1;

  @override
  void _extend(int max) {
    var maxCached = _values.isEmpty ? 0 : _values.last;
    if (max > maxCached) {
      var cube = _i * _i * _i;
      while (cube <= max) {
        if (cube > maxCached) _values.add(cube);
        _i++;
        cube = _i * _i * _i;
      }
    }
  }
}

class HarshadGenerator extends CachedGenerator {
  @override
  void _extend(int max) {
    var maxCached = _values.isEmpty ? 0 : _values.last;
    if (max > maxCached) {
      var harshad = maxCached + 1;
      while (harshad <= max) {
        var sumDigits = harshad.toString().split('').map(int.parse).reduce((value, element) => value + element);
        if (harshad % sumDigits == 0) {
          if (harshad > maxCached) {
            _values.add(harshad);
            maxCached = harshad;
          }
        }
        harshad++;
      }
    }
  }
}

class LuckyGenerator extends CachedGenerator {
  LuckyGenerator() {
    _values.addAll([1, 3]);
  }

  @override
  void _extend(int max) {
    if (max <= _values.last) return;

    // 1. Build initial list of odd numbers up to max (simulating Step 1: eliminate evens)
    List<int> candidates = [];
    for (var i = 1; i <= max; i += 2) {
      candidates.add(i);
    }

    // 2. Perform positional eliminations
    // Start at index 1 (value 3), which dictates removing every 3rd element
    int sieveIndex = 1;

    while (sieveIndex < candidates.length) {
      int step = candidates[sieveIndex];

      // If the step size is larger than remaining items, no more elements can be removed
      if (step > candidates.length) break;

      // Filter out every `step`-th item (1-based index: step, 2*step, 3*step, ...)
      List<int> nextCandidates = [];
      for (int i = 0; i < candidates.length; i++) {
        if ((i + 1) % step != 0) {
          nextCandidates.add(candidates[i]);
        }
      }

      candidates = nextCandidates;
      sieveIndex++;
    }

    // 3. Update cached values with newly calculated lucky numbers
    _values.clear();
    _values.addAll(candidates);
  }
}

class PalindromeGenerator extends CachedGenerator {
  @override
  void _extend(int max) {
    var maxCached = _values.isEmpty ? 0 : _values.last;
    var minDigits = maxCached == 0 ? 1 : maxCached.toInt().toString().length + 1;
    var maxDigits = max.toInt().toString().length;
    for (var digits = minDigits; digits <= maxDigits; digits++) {
      for (var palindrome in getPalindromes(digits)) {
        _values.add(palindrome);
      }
    }
  }

  static const powers10 = <int>[1, 10, 100, 1000, 10000, 100000, 1000000, 10000000, 100000000, 1000000000];
  Iterable<int> getPalindromes(int digits, [bool allowLeadingZero = false]) sync* {
    for (var digit = 0; digit < 10; digit++) {
      if (digits == 1) {
        yield digit;
      } else if (allowLeadingZero || digit != 0) {
        var head = digit * powers10[digits - 1];
        var tail = digit;
        if (digits == 2) {
          yield head + tail;
        } else {
          for (var middle in getPalindromes(digits - 2, true)) {
            yield head + middle * 10 + tail;
          }
        }
      }
    }
  }
}

class CatalanGenerator extends CachedGenerator {
  @override
  void _extend(int max) {
    var maxCached = _values.isEmpty ? 0 : _values.last;
    while (max > maxCached) {
      var numCached = _values.length;
      var next = catalanNumber(numCached + 1);
      _values.add(next);
      maxCached = next;
    }
  }

  int catalanNumber(int n) {
    if (n <= 1) return 1;

    // Using the formula: C_n = (2n)! / ((n+1)! * n!)
    // Optimized iteratively to prevent integer overflow midway
    int result = 1;

    for (int i = 0; i < n; i++) {
      result = result * (2 * n - i) ~/ (i + 1);
    }

    return result ~/ (n + 1);
  }
}

var powers = <int>[1, 2, 4, 8, 9];

class PowersGenerator extends CachedGenerator {
  final int minPower;
  PowersGenerator({this.minPower = 2});

  @override
  void _extend(int max) {
    var index = 0;
    int length = _values.length;
    if (_values.isNotEmpty && _values.last >= max) return;

    // Generate from beginning
    int previous = 0;
    for (var element in merge(generatePowerAll(minPower))) {
      // Skip duplicates
      if (element == previous) continue;
      previous = element;

      // Add to list if not already there
      if (index <= length) {
        length++;
        _values.add(element);
      }
      index++;

      // yield elements in range
      if (element > max) return;
      _values.add(element);
    }
  }

  Iterable<Iterable<int>> generatePowerAll([int minPower = 2]) sync* {
    int next = minPower;
    while (true) {
      yield generatePowerN(next++);
    }
  }

  Iterable<int> generatePowerN(int power) sync* {
    int next = 2;
    while (true) {
      yield pow(next++, power).toInt();
    }
  }
}

/// A registry for generator functions.
///
/// This class holds a map of generator names to their corresponding
/// functions. It also provides a method to get a generator by its name.
class GeneratorRegistry {
  static final GeneratorRegistry _instance = GeneratorRegistry._privateConstructor();

  factory GeneratorRegistry() {
    return _instance;
  }

  static final Map<String, Generator> _generators = {};

  GeneratorRegistry._privateConstructor() {
    register('prime', PrimeGenerator());
    register('twodigitprime', TwoDigitPrimeGenerator());
    register('twodigitprimetoprimepower', TwoDigitPrimeToPrimePowerGenerator());
    register('triangular', TriangularGenerator());
    register('fibonacci', FibonacciGenerator());
    register('factorial', FactorialGenerator());
    register('square', SquareGenerator());
    register('cube', CubeGenerator());
    register('harshad', HarshadGenerator());
    register('lucky', LuckyGenerator());
    register('palindrome', PalindromeGenerator());
    register('sumtwoprimes', SumTwoPrimesGenerator());
    register('producttwoprimes', ProductTwoPrimesGenerator());
    register('productfiveprimes', ProductFivePrimesGenerator());
    register('catalan', CatalanGenerator());
    register('powers3', PowersGenerator(minPower: 3));
    register('perfect', PerfectGenerator());
  }

  void register(String name, Generator generator) {
    _generators[name] = generator;
  }

  Generator? get(String name) {
    return _generators[name];
  }
}

/// Squares with exactly [length] digits, from the shared square generator.
Set<int> squaresOfLength(int length) => _valuesOfLength(GeneratorRegistry().get('square')!, length);

/// Triangular numbers with exactly [length] digits, from the shared generator.
Set<int> triangularsOfLength(int length) => _valuesOfLength(GeneratorRegistry().get('triangular')!, length);

Set<int> _valuesOfLength(Generator generator, int length) {
  final min = pow(10, length - 1).toInt();
  final max = pow(10, length).toInt() - 1;
  return generator.getValues(min, max).toSet();
}

/// An error thrown when a generator encounters an error.
class GeneratorException implements Exception {
  String? msg;
  GeneratorException([this.msg]);
}
