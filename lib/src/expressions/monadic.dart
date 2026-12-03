import 'dart:math' as math;
import 'package:crossnumber/src/expressions/generators.dart';
import 'package:powers/powers.dart';

typedef MonadicFunction = List<int> Function(List<int> values, {int? min, int? max});

enum MonadicMaxOp {
  same,
  double,
  limit,
  square,
  cube,
}

class MonadicFunctionRegistry {
  static final MonadicFunctionRegistry _instance = MonadicFunctionRegistry._privateConstructor();

  factory MonadicFunctionRegistry() {
    return _instance;
  }

  static final Map<String, MonadicFunction> _functions = {};
  static final Map<String, MonadicMaxOp> _maxOp = {};

  void registerFunction(String name, MonadicFunction function, [MonadicMaxOp? maxOp]) {
    _functions[name] = function;
    if (maxOp != null) {
      _maxOp[name] = maxOp;
    }
  }

  MonadicFunctionRegistry._privateConstructor() {
    _functions['squareroot'] = (values, {min, max}) =>
        values.where((v) => v >= 0 && math.sqrt(v) == math.sqrt(v).floor()).map((v) => math.sqrt(v).toInt()).toList();
    _maxOp['squareroot'] = MonadicMaxOp.square;
    _functions['cuberoot'] = (values, {min, max}) =>
        values.where((v) => v >= 0 && v.cbrt() == v.cbrt().floor()).map((v) => v.cbrt().toInt()).toList();
    _maxOp['cuberoot'] = MonadicMaxOp.cube;
    _functions['isOdd'] = (values, {min, max}) => values.where((v) => v.isOdd).toList();
    _maxOp['isOdd'] = MonadicMaxOp.same;
    _functions['isEven'] = (values, {min, max}) => values.where((v) => v.isEven).toList();
    _maxOp['isEven'] = MonadicMaxOp.same;
    _functions['isAscendingDigits'] = (values, {min, max}) => values.where((v) => _isAscendingDigits(v)).toList();
    _maxOp['isAscendingDigits'] = MonadicMaxOp.same;
    _functions['isDescendingDigits'] = (values, {min, max}) => values.where((v) => _isDescendingDigits(v)).toList();
    _maxOp['isDescendingDigits'] = MonadicMaxOp.same;
    _functions['isUniqueDigits'] = (values, {min, max}) => values.where((v) => _isUniqueDigits(v)).toList();
    _maxOp['isUniqueDigits'] = MonadicMaxOp.same;
    _functions['isPrime'] = (values, {min, max}) => values.where((v) => _isPrime(v)).toList();
    _maxOp['isPrime'] = MonadicMaxOp.same;
    _functions['isHarshad'] = (values, {min, max}) => values.where((v) => _isHarshad(v)).toList();
    _maxOp['isHarshad'] = MonadicMaxOp.same;
    _functions['isFibonacci'] = (values, {min, max}) => values.where((v) => _isFibonacci(v)).toList();
    _maxOp['isFibonacci'] = MonadicMaxOp.same;
    _functions['isTriangular'] = (values, {min, max}) => values.where((v) => _isTriangular(v)).toList();
    _maxOp['isTriangular'] = MonadicMaxOp.same;
    _functions['isHalfTriangular'] = (values, {min, max}) => values.where((v) => _isHalfTriangular(v)).toList();
    _maxOp['isHalfTriangular'] = MonadicMaxOp.same;
    _functions['isPalindrome'] = (values, {min, max}) => values.where((v) => _isPalindrome(v)).toList();
    _maxOp['isPalindrome'] = MonadicMaxOp.same;
    _functions['isLucky'] = (values, {min, max}) => values.where((v) => _isLucky(v)).toList();
    _maxOp['isLucky'] = MonadicMaxOp.same;
    _functions['isSquare'] = (values, {min, max}) => values.where((v) => _isSquare(v)).toList();
    _maxOp['isSquare'] = MonadicMaxOp.same;
    _functions['isCube'] = (values, {min, max}) => values.where((v) => _isCube(v)).toList();
    _maxOp['isCube'] = MonadicMaxOp.same;
    _functions['lte'] = (values, {min, max}) {
      var upperLimit = values.reduce(math.max);
      if (max != null && max < upperLimit) upperLimit = max;
      var lowerLimit = 1;
      if (min != null && min > lowerLimit) lowerLimit = min;
      // print('lowerLimit= $lowerLimit, upperLimit = $upperLimit');
      if (upperLimit < lowerLimit) return [];
      return List.generate(upperLimit - lowerLimit + 1, (i) => i + lowerLimit);
    };
    _maxOp['lte'] = MonadicMaxOp.limit;
    _functions['lt'] = (values, {min, max}) {
      var upperLimit = values.reduce(math.max);
      if (max != null && max + 1 < upperLimit) upperLimit = max + 1;
      var lowerLimit = 1;
      if (min != null && min > lowerLimit) lowerLimit = min;
      if (upperLimit <= lowerLimit) return [];
      return List.generate(upperLimit - lowerLimit, (i) => i + lowerLimit);
    };
    _maxOp['lt'] = MonadicMaxOp.limit;
    _functions['factor'] =
        (values, {min, max}) => values.expand((value) => factors(value, min: min, max: max)).toSet().toList()..sort();
    _maxOp['factor'] = MonadicMaxOp.square;
    _functions['numfactors'] =
        (values, {min, max}) => values.map((value) => numfactors(value, min: min, max: max)).toSet().toList()..sort();
    _maxOp['numfactors'] = MonadicMaxOp.limit;
    _functions['square'] = (values, {min, max}) => values.map((v) => v * v).toList();
    _functions['cube'] = (values, {min, max}) => values.map((v) => v * v * v).toList();
    _functions['double'] = (values, {min, max}) => values.map((v) => v * 2).toList();
    _functions['reverse'] = (values, {min, max}) => values.map((v) => reverse(v)).toList();
    _maxOp['reverse'] = MonadicMaxOp.limit;
    _functions['half'] = (values, {min, max}) => values.where((v) => v >= 0 && v % 2 == 0).map((v) => v ~/ 2).toList();
    _maxOp['half'] = MonadicMaxOp.double;
    _functions['multiple'] = (values, {min, max}) {
      if (values.isEmpty) return [];
      final base = values.first;
      if (base == 0) return [];
      final results = <int>[];
      final start = (min ?? 1) / base;
      final end = (max ?? 100000) / base;
      for (var i = start.ceil(); i <= end; i++) {
        final multiple = base * i;
        if (multiple >= (min ?? 1) && multiple <= (max ?? 100000)) {
          results.add(multiple);
        }
      }
      return results;
    };
    _functions['power'] = (values, {min, max}) {
      if (values.isEmpty) return [];
      final results = <int>[];
      // Find values in the range that are powers of the given exponent
      // e.g. for exponent 3, find 1, 8, 27, 64, 125, ...
      // Stop when power exceeds max  or 100000 if max not given
      // or when power is less than min or 1 if min not given (so start at 1)

      bool updated = true;
      var exponent = values.first;
      while (updated) {
        var base = 2; // Ignore trivial base 1
        updated = false;
        while (true) {
          var power = math.pow(base++, exponent).toInt();
          if (power > (max ?? 100000)) break;
          updated = true; // Continue
          if (power < (min ?? 1)) continue;
          results.add(power);
        }
        exponent++;
      }
      return results..sort();
    };
    _functions['primepower'] = (values, {min, max}) {
      if (values.isEmpty) return [];
      // Find values in the range that are prime powers of the given exponent
      // e.g. for value 3, find 3, 27, 243, ...
      // Stop when power exceeds max or 100000 if max not given
      // or when power is less than min or 1 if min not given (so start at 1)

      final PrimeGenerator primeGenerator = GeneratorRegistry().get('prime') as PrimeGenerator;

      final results = <int>[];
      final maxResult = (max ?? 10000);
      final maxPrime = math.sqrt(maxResult).toInt() + 1;
      for (var value in values) {
        var lastResult = value;
        var lastPrime = 1;
        for (var prime in primeGenerator.getValues(2, maxPrime)) {
          while (lastPrime < prime) {
            lastResult = lastResult * value;
            lastPrime++;
          }
          if (lastResult > maxResult) break;
          if (lastResult < (min ?? 1)) {
            continue;
          }
          results.add(lastResult);
        }
      }
      return results..sort();
    };
    _functions['digitsum'] = (values, {min, max}) => values.map(digitSum).toSet().toList()..sort();
    _maxOp['digitsum'] = MonadicMaxOp.limit;
    _functions['digitproduct'] = (values, {min, max}) =>
        values.map((v) => v.toString().split('').map(int.parse).reduce((a, b) => a * b)).toSet().toList()..sort();
    _maxOp['digitproduct'] = MonadicMaxOp.square;
    _functions['jumble'] = (values, {min, max}) => values
        .expand((v) => jumble(v).where((v) => (min == null || v >= min) && (max == null || v <= max)))
        .toSet()
        .toList()
      ..sort();
    _maxOp['jumble'] = MonadicMaxOp.square;
    _functions['derange'] = (values, {min, max}) => values
        .expand((v) => derange(v).where((v) => (min == null || v >= min) && (max == null || v <= max)))
        .toSet()
        .toList()
      ..sort();
    _maxOp['derange'] = MonadicMaxOp.square;
  }

  int numfactors(int value, {int? min, int? max}) {
    int result = factors(value, min: 1, max: value).length;
    // Add 1 and value itself
    result += 2;
    return result;
  }

  MonadicFunction? get(String name) {
    return _functions[name];
  }

  MonadicMaxOp? getMaxOp(String name) {
    return _maxOp[name];
  }

  bool _isAscendingDigits(int n) {
    final s = n.toString();
    for (var i = 0; i < s.length - 1; i++) {
      if (s[i].compareTo(s[i + 1]) >= 0) {
        return false;
      }
    }
    return true;
  }

  bool _isDescendingDigits(int n) {
    final s = n.toString();
    for (var i = 0; i < s.length - 1; i++) {
      if (s[i].compareTo(s[i + 1]) <= 0) {
        return false;
      }
    }
    return true;
  }

  bool _isUniqueDigits(int n) {
    final s = n.toString();
    final digits = s.split('');
    final uniqueDigits = digits.toSet();
    return digits.length == uniqueDigits.length;
  }

  bool _isPrime(int n) => isPrime(n);

  HarshadGenerator? harshadGenerator;
  bool _isHarshad(int n) {
    harshadGenerator ??= GeneratorRegistry().get('harshad') as HarshadGenerator;
    return harshadGenerator!.contains(n);
  }

  TriangularGenerator? triangularGenerator;
  bool _isTriangular(int n) => isTriangular(n);

  bool _isHalfTriangular(int n) {
    triangularGenerator ??= GeneratorRegistry().get('triangular') as TriangularGenerator;
    return triangularGenerator!.contains(n * 2);
  }

  PalindromeGenerator? palindromeGenerator;
  bool _isPalindrome(int n) {
    palindromeGenerator ??= GeneratorRegistry().get('palindrome') as PalindromeGenerator;
    return palindromeGenerator!.contains(n);
  }

  LuckyGenerator? luckyGenerator;
  bool _isLucky(int n) {
    luckyGenerator ??= GeneratorRegistry().get('lucky') as LuckyGenerator;
    return luckyGenerator!.contains(n);
  }

  FibonacciGenerator? fibonacciGenerator;
  bool _isFibonacci(int n) {
    fibonacciGenerator ??= GeneratorRegistry().get('fibonacci') as FibonacciGenerator;
    return fibonacciGenerator!.contains(n);
  }

  bool _isSquare(int n) => isSquare(n);

  CubeGenerator? cubeGenerator;
  bool _isCube(int n) {
    cubeGenerator ??= GeneratorRegistry().get('cube') as CubeGenerator;
    return cubeGenerator!.contains(n);
  }

  List<int> factors(int value, {int? min, int? max}) {
    var start = value % 2 == 0 ? 2 : 3;
    var end = value ~/ start;
    var inc = 1;
    var results = <int>{};
    for (var factor = start; factor <= end; factor += inc) {
      if (min != null && factor < min) continue;
      if (max != null && factor > max) break;
      if (value % factor == 0) results.add(factor);
    }
    return results.toList()..sort();
  }

  Iterable<int> jumble(int value) sync* {
    var strValue = (value).toString();
    yield* _jumbleStr(value, 0, strValue);
  }

  var tens = [1, 10, 100, 1000, 10000, 100000, 1000000, 10000000, 100000000, 1000000000];
  Iterable<int> _jumbleStr(int value, int leftValue, String strValue) sync* {
    for (var d = 0; d < strValue.length; d++) {
      var chr = strValue[d];
      var chrVal = int.parse(chr);
      if (strValue.length == 1) {
        if (value != leftValue + chrVal) yield leftValue + chrVal;
        return;
      }

      assert(strValue.length <= tens.length);
      chrVal *= tens[strValue.length - 1];
      if (leftValue + chrVal != 0) {
        var rest = strValue.substring(0, d) + strValue.substring(d + 1);
        yield* _jumbleStr(value, leftValue + chrVal, rest);
      }
    }
  }

  Iterable<int> derange(int value) sync* {
    var strValue = value.toString();
    var indexedDigits = List.generate(
      strValue.length,
      (i) => MapEntry(i, strValue[i]),
    );
    yield* _derangeStr(value, 0, indexedDigits, 0);
  }

  Iterable<int> _derangeStr(
    int originalValue,
    int leftValue,
    List<MapEntry<int, String>> remainingDigits,
    int currentPosition,
  ) sync* {
    for (var d = 0; d < remainingDigits.length; d++) {
      var entry = remainingDigits[d];
      var origIdx = entry.key;
      var chrVal = int.parse(entry.value);

      // Disallow putting a digit back at its original index position
      if (origIdx == currentPosition) {
        continue;
      }

      if (remainingDigits.length == 1) {
        var finalVal = leftValue + chrVal;
        if (finalVal != originalValue) {
          yield finalVal;
        }
        return;
      }

      var placeValue = chrVal * tens[remainingDigits.length - 1];
      var nextLeftValue = leftValue + placeValue;

      // Disallow leading zero in the final constructed number
      if (nextLeftValue != 0) {
        var nextRemaining = List<MapEntry<int, String>>.from(remainingDigits)..removeAt(d);
        yield* _derangeStr(
          originalValue,
          nextLeftValue,
          nextRemaining,
          currentPosition + 1,
        );
      }
    }
  }
}

int reverse(int v) => int.parse(v.toInt().toString().split('').reversed.join(''));

/// The sum of the decimal digits of [value].
int digitSum(int value) => value.toString().split('').map(int.parse).reduce((a, b) => a + b);

/// Whether [n] is prime, using the shared cached prime generator.
bool isPrime(int n) => (GeneratorRegistry().get('prime') as PrimeGenerator).contains(n);

/// Whether [n] is triangular, using the shared cached triangular generator.
bool isTriangular(int n) => (GeneratorRegistry().get('triangular') as TriangularGenerator).contains(n);

/// Whether [n] is square, using the shared cached square generator.
bool isSquare(int n) => (GeneratorRegistry().get('square') as SquareGenerator).contains(n);
