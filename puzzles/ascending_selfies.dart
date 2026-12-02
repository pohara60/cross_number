/*
# Ascending Selfies Puzzle Solver

## Puzzle

Ascending Selfies by Oyler
Crossnumber Quarterly Issue 34, page 7

Letters in the clues represent the numbers 1 to 20 inclusive in some order. Clues
are presented in ascending order of their entries. No entry starts with zero and
entries are distinct. The letters in numerical order spell out something that
could be useful in another puzzle.

```+--+--+--+--+--+--+
|1 :2 |3 :4 :  |5 |
+::+::+::+::+--+::+
|6 :  :  |7 :8 :  |
+::+::+--+--+::+::+
|9 :  :10:11|12:  |
+--+::+::+::+::+--+
|13:  |14:  :  :15|
+::+::+--+--+::+::+
|16:  :17|18:  :  |
+::+--+::+::+::+::+
|  |19:  :  |20:  |
+--+--+--+--+--+--+
```

Clues, in ascending order of their entries. The letter before each expression is
the clue's printed label; duplicate labels are allowed.

```text
B   BW                    O   O
W   KW - U                I   GI
N   NV                    A   AK
H   HN                    P   LP + R
V   IRV                   T   NT
O   CO                    B   ABCR
L   ILP                   G   EGR - R
I   INRS                  C   CCV
D   DNU                   K   CKT
V   ISV                   S   NSV
E   EEE                   M   CMMM
R   R^U * U^R             U   R^U * U^R + U + U + U
```

The 24 clue values are ordered, and the grid has 10 two-digit, 10 three-digit,
2 four-digit and 2 five-digit entries. Therefore clues 1-10 are two-digit,
11-20 three-digit, 21-22 four-digit and 23-24 five-digit.

## Solution

```
```

## Lessons Learned

- Letters are `Variable`s over 1..20 with the default distinct-variable
  constraint; juxtaposition in the clue text means multiplication.
- Superscripts are exponentiation: `R^U * U^R`.
- When clues are sorted ascending and the grid's entry-length counts are known,
  the sorted clue lengths are fixed by position.
 */

// ignore_for_file: unused_import
import 'dart:math';

import 'package:crossnumber/src/expressions/evaluator.dart';
import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/ordering_constraint.dart';
import 'package:crossnumber/src/models/puzzle_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

PuzzleDefinition ascendingSelfies() {
  var gridString = [
    '+--+--+--+--+--+--+',
    '|1 :2 |3 :4 :  |5 |',
    '+::+::+::+::+--+::+',
    '|6 :  :  |7 :8 :  |',
    '+::+::+--+--+::+::+',
    '|9 :  :10:11|12:  |',
    '+--+::+::+::+::+--+',
    '|13:  |14:  :  :15|',
    '+::+::+--+--+::+::+',
    '|16:  :17|18:  :  |',
    '+::+--+::+::+::+::+',
    '|  |19:  :  |20:  |',
    '+--+--+--+--+--+--+',
  ];

  const clueSpecs = <(String, String, int)>[
    ('C1', r'B*W', 2),
    ('C2', r'O', 2),
    ('C3', r'K*W - U', 2),
    ('C4', r'G*I', 2),
    ('C5', r'N*V', 2),
    ('C6', r'A*K', 2),
    ('C7', r'H*N', 2),
    ('C8', r'L*P + R', 2),
    ('C9', r'I*R*V', 2),
    ('C10', r'N*T', 2),
    ('C11', r'C*O', 3),
    ('C12', r'A*B*C*R', 3),
    ('C13', r'I*L*P', 3),
    ('C14', r'E*G*R - R', 3),
    ('C15', r'I*N*R*S', 3),
    ('C16', r'C*C*V', 3),
    ('C17', r'D*N*U', 3),
    ('C18', r'C*K*T', 3),
    ('C19', r'I*S*V', 3),
    ('C20', r'N*S*V', 3),
    ('C21', r'E*E*E', 4),
    ('C22', r'C*M*M*M', 4),
    ('C23', r'R^U * U^R', 5),
    ('C24', r'3*U + R^U * U^R', 5),
  ];

  final puzzle = PuzzleDefinition.fromString(
    name: 'Ascending Selfies',
    gridString: gridString.join('\n'),
    mappingIsKnown: false,
    orderingConstraints: [OrderingConstraint(allClues: true)],
    puzzleConstraints: [AscendingSelfiesConstraint()],
    entries: {},
    clues: {
      for (final (id, expr, length) in clueSpecs) id: Clue(id, [ExpressionConstraint(expr)], length: length),
    },
    variables: {
      for (final id in 'ABCDEGHIKLMNOPRSTUVW'.split(''))
        id: Variable(id, {for (var value = 1; value <= 20; value++) value}),
    },
  );

  setAnswers(puzzle);

  return puzzle;
}

/// Solves the 20-letter permutation before the engine maps clue values to the
/// grid. The expressions give 24 strictly increasing clue values; forward
/// checking on the letter domains is enough to make the mapping tractable.
int _intPowCapped(int base, int exponent) {
  var result = 1;
  for (var i = 0; i < exponent; i++) {
    result *= base;
    if (result > 100000) return 100001;
  }
  return result;
}

int _powerProduct(Map<String, int> a) {
  final rp = _intPowCapped(a['R']!, a['U']!);
  final up = _intPowCapped(a['U']!, a['R']!);
  if (rp > 100000 || up > 100000) return 0;
  return rp * up;
}

class _ClueSpec {
  final List<String> vars;
  final int Function(Map<String, int>) evaluate;
  final int length;

  const _ClueSpec(this.vars, this.evaluate, this.length);
}

final _clueSpecs = <_ClueSpec>[
  _ClueSpec(['B', 'W'], (a) => a['B']! * a['W']!, 2),
  _ClueSpec(['O'], (a) => a['O']!, 2),
  _ClueSpec(['K', 'W', 'U'], (a) => a['K']! * a['W']! - a['U']!, 2),
  _ClueSpec(['G', 'I'], (a) => a['G']! * a['I']!, 2),
  _ClueSpec(['N', 'V'], (a) => a['N']! * a['V']!, 2),
  _ClueSpec(['A', 'K'], (a) => a['A']! * a['K']!, 2),
  _ClueSpec(['H', 'N'], (a) => a['H']! * a['N']!, 2),
  _ClueSpec(['L', 'P', 'R'], (a) => a['L']! * a['P']! + a['R']!, 2),
  _ClueSpec(['I', 'R', 'V'], (a) => a['I']! * a['R']! * a['V']!, 2),
  _ClueSpec(['N', 'T'], (a) => a['N']! * a['T']!, 2),
  _ClueSpec(['C', 'O'], (a) => a['C']! * a['O']!, 3),
  _ClueSpec(['A', 'B', 'C', 'R'], (a) => a['A']! * a['B']! * a['C']! * a['R']!, 3),
  _ClueSpec(['I', 'L', 'P'], (a) => a['I']! * a['L']! * a['P']!, 3),
  _ClueSpec(['E', 'G', 'R'], (a) => a['E']! * a['G']! * a['R']! - a['R']!, 3),
  _ClueSpec(['I', 'N', 'R', 'S'], (a) => a['I']! * a['N']! * a['R']! * a['S']!, 3),
  _ClueSpec(['C', 'V'], (a) => a['C']! * a['C']! * a['V']!, 3),
  _ClueSpec(['D', 'N', 'U'], (a) => a['D']! * a['N']! * a['U']!, 3),
  _ClueSpec(['C', 'K', 'T'], (a) => a['C']! * a['K']! * a['T']!, 3),
  _ClueSpec(['I', 'S', 'V'], (a) => a['I']! * a['S']! * a['V']!, 3),
  _ClueSpec(['N', 'S', 'V'], (a) => a['N']! * a['S']! * a['V']!, 3),
  _ClueSpec(['E'], (a) => a['E']! * a['E']! * a['E']!, 4),
  _ClueSpec(['C', 'M'], (a) => a['C']! * a['M']! * a['M']! * a['M']!, 4),
  _ClueSpec(['R', 'U'], _powerProduct, 5),
  _ClueSpec(['R', 'U'], (a) => 3 * a['U']! + _powerProduct(a), 5),
];

/// Solves the 20-letter permutation before the engine maps clue values to the
/// grid. The expressions give 24 strictly increasing clue values; forward
/// checking on the letter domains is enough to make the mapping tractable.
class AscendingSelfiesConstraint extends PuzzleConstraintBase {
  static const letterIds = [
    'A',
    'B',
    'C',
    'D',
    'E',
    'G',
    'H',
    'I',
    'K',
    'L',
    'M',
    'N',
    'O',
    'P',
    'R',
    'S',
    'T',
    'U',
    'V',
    'W',
  ];
  static const clueCount = 24;
  static const message = 'BRINKCLUMPWAVEDGHOST';
  static const searchOrder = [
    'B',
    'U',
    'R',
    'K',
    'M',
    'C',
    'O',
    'I',
    'N',
    'V',
    'T',
    'W',
    'A',
    'G',
    'H',
    'S',
    'D',
    'L',
    'P',
    'E',
  ];

  var _initialised = false;

  @override
  Set<String>? get scope => {
        ...letterIds,
        for (var i = 1; i <= clueCount; i++) 'C$i',
      };

  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {
    if (_initialised) return;
    _initialised = true;

    final previousCheckAnswer = Expressable.checkAnswer;
    Expressable.checkAnswer = false;
    try {
      final domains = {
        for (final id in letterIds) id: {for (var value = 1; value <= 20; value++) value},
      };
      final solutions = <Map<String, int>>[];
      _searchAll(puzzle, domains, const {}, solutions, 200, trace: trace);
      if (solutions.isEmpty) {
        throw PuzzleException('Ascending Selfies: no consistent letter assignment.');
      }
      if (trace) print('Ascending Selfies: ${solutions.length} letter assignment(s)');

      // Validate the fast clue closures against the engine's parsed expressions.
      for (final solution in solutions) {
        for (final id in letterIds) {
          puzzle.variables[id]!.possibleValues = {solution[id]!};
        }
        for (var i = 0; i < clueCount; i++) {
          final clue = puzzle.clues['C${i + 1}']!;
          final length = clue.length!;
          final results = Evaluator(puzzle).evaluateExpression(
            clue.expressionTrees.first,
            clue.variableLists.first,
            min: pow(10, length - 1).toInt(),
            max: pow(10, length).toInt() - 1,
          );
          final expected = _clueSpecs[i].evaluate(solution);
          if (results.length != 1 || results.single.value != expected) {
            throw PuzzleException('Ascending Selfies: clue C${i + 1} expected $expected, '
                'got ${results.map((result) => result.value).toList()}');
          }
        }
      }

      for (final id in letterIds) {
        puzzle.variables[id]!.possibleValues = {
          for (final solution in solutions) solution[id]!,
        };
      }
      for (var i = 0; i < clueCount; i++) {
        puzzle.clues['C${i + 1}']!.possibleValues = {
          for (final solution in solutions) _clueSpecs[i].evaluate(solution),
        };
      }
    } finally {
      Expressable.checkAnswer = previousCheckAnswer;
    }
  }

  void _searchAll(
    PuzzleDefinition puzzle,
    Map<String, Set<int>> domains,
    Map<String, int> assignment,
    List<Map<String, int>> solutions,
    int cap, {
    required bool trace,
  }) {
    if (solutions.length >= cap) return;
    if (assignment.length == letterIds.length) {
      solutions.add(Map<String, int>.from(assignment));
      return;
    }

    String? chosen;
    for (final id in letterIds) {
      if (assignment.containsKey(id)) continue;
      if (chosen == null ||
          domains[id]!.length < domains[chosen]!.length ||
          (domains[id]!.length == domains[chosen]!.length && searchOrder.indexOf(id) < searchOrder.indexOf(chosen))) {
        chosen = id;
      }
    }

    final values = domains[chosen!]!.toList()..sort();
    final branches = <(int, int, Map<String, Set<int>>)>[];
    for (final value in values) {
      final nextDomains = {
        for (final MapEntry(key: id, value: domain) in domains.entries)
          if (id != chosen) id: Set<int>.from(domain),
      };
      var feasible = true;
      for (final domain in nextDomains.values) {
        domain.remove(value);
        if (domain.isEmpty) feasible = false;
      }
      if (!feasible) continue;

      final nextAssignment = {...assignment, chosen: value};
      if (!_forwardCheck(puzzle, nextDomains, nextAssignment, trace: trace)) continue;
      final domainSize = nextDomains.values.fold(0, (sum, domain) => sum + domain.length);
      branches.add((domainSize, value, nextDomains));
    }

    // Try the most constraining value first; this cuts the search sharply.
    branches.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, value, nextDomains) in branches) {
      final nextAssignment = {...assignment, chosen: value};
      _searchAll(puzzle, nextDomains, nextAssignment, solutions, cap, trace: trace);
      if (solutions.length >= cap) return;
    }
  }

  bool _forwardCheck(
    PuzzleDefinition puzzle,
    Map<String, Set<int>> domains,
    Map<String, int> assignment, {
    required bool trace,
  }) {
    final possible = <Set<int>>[];
    for (final spec in _clueSpecs) {
      final values = _possible(spec, domains, assignment);
      if (values.isEmpty) return false;
      possible.add(values);
    }

    var changed = true;
    while (changed) {
      changed = false;
      for (var i = 0; i < _clueSpecs.length; i++) {
        final previousMin = i == 0 ? null : possible[i - 1].reduce((a, b) => a < b ? a : b);
        final nextMax = i == _clueSpecs.length - 1 ? null : possible[i + 1].reduce((a, b) => a > b ? a : b);
        final pruned = {
          for (final value in possible[i])
            if ((previousMin == null || value > previousMin) && (nextMax == null || value < nextMax)) value,
        };
        if (pruned.length != possible[i].length) {
          if (pruned.isEmpty) return false;
          possible[i] = pruned;
          changed = true;
        }
      }
    }

    for (var i = 0; i < _clueSpecs.length; i++) {
      final spec = _clueSpecs[i];
      final supports = {for (final id in spec.vars.toSet()) id: <int>{}};
      _collectSupports(spec, domains, assignment, possible[i], supports);
      for (final id in spec.vars.toSet()) {
        if (assignment.containsKey(id)) continue;
        final narrowed = domains[id]!.intersection(supports[id]!);
        if (narrowed.isEmpty) return false;
        domains[id] = narrowed;
      }
    }
    return true;
  }

  Set<int> _possible(_ClueSpec spec, Map<String, Set<int>> domains, Map<String, int> assignment) {
    final vars = spec.vars.toSet().toList();
    final values = <int>{};
    void recurse(int index, Map<String, int> valuesByVar) {
      if (index == vars.length) {
        final value = spec.evaluate(valuesByVar);
        if (value > 0 && value.toString().length == spec.length) values.add(value);
        return;
      }
      final id = vars[index];
      final assigned = assignment[id];
      if (assigned != null) {
        valuesByVar[id] = assigned;
        recurse(index + 1, valuesByVar);
      } else {
        for (final value in domains[id]!) {
          valuesByVar[id] = value;
          recurse(index + 1, valuesByVar);
        }
      }
    }

    recurse(0, {});
    return values;
  }

  void _collectSupports(
    _ClueSpec spec,
    Map<String, Set<int>> domains,
    Map<String, int> assignment,
    Set<int> allowed,
    Map<String, Set<int>> supports,
  ) {
    final vars = spec.vars.toSet().toList();
    void recurse(int index, Map<String, int> valuesByVar) {
      if (index == vars.length) {
        if (allowed.contains(spec.evaluate(valuesByVar))) {
          for (final id in vars) {
            supports[id]!.add(valuesByVar[id]!);
          }
        }
        return;
      }
      final id = vars[index];
      final assigned = assignment[id];
      if (assigned != null) {
        valuesByVar[id] = assigned;
        recurse(index + 1, valuesByVar);
      } else {
        for (final value in domains[id]!) {
          valuesByVar[id] = value;
          recurse(index + 1, valuesByVar);
        }
      }
    }

    recurse(0, {});
  }

  bool _matchesMessage(Map<String, int> assignment) {
    final byValue = {for (final entry in assignment.entries) entry.value: entry.key};
    final text = [for (var value = 1; value <= 20; value++) byValue[value]].join();
    return text == message;
  }

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) {
    final seen = <int>{};
    final assignment = <String, int>{};
    for (final id in letterIds) {
      final value = puzzle.variables[id]!.solution;
      if (value == null || !seen.add(value)) return false;
      assignment[id] = value;
    }
    if (!_matchesMessage(assignment)) return false;
    for (final spec in _clueSpecs) {
      if (!_isValidClueValue(spec, assignment)) return false;
    }
    return true;
  }

  bool _isValidClueValue(_ClueSpec spec, Map<String, int> assignment) {
    final value = spec.evaluate(assignment);
    return value > 0 && value.toString().length == spec.length;
  }
}

void setAnswers(PuzzleDefinition puzzle) {
  // Published answers, from the solution notes in Issue 35.
  const letterValues = <String, int>{
    'A': 12,
    'B': 1,
    'C': 6,
    'D': 15,
    'E': 14,
    'G': 16,
    'H': 17,
    'I': 3,
    'K': 5,
    'L': 7,
    'M': 9,
    'N': 4,
    'O': 18,
    'P': 10,
    'R': 2,
    'S': 19,
    'T': 20,
    'U': 8,
    'V': 13,
    'W': 11,
  };
  for (final MapEntry(key: id, value: answer) in letterValues.entries) {
    puzzle.variables[id]!.answer = answer;
  }

  const clueAnswers = <String, int>{
    'C1': 11,
    'C2': 18,
    'C3': 47,
    'C4': 48,
    'C5': 52,
    'C6': 60,
    'C7': 68,
    'C8': 72,
    'C9': 78,
    'C10': 80,
    'C11': 108,
    'C12': 144,
    'C13': 210,
    'C14': 446,
    'C15': 456,
    'C16': 468,
    'C17': 480,
    'C18': 600,
    'C19': 741,
    'C20': 988,
    'C21': 2744,
    'C22': 4374,
    'C23': 16384,
    'C24': 16408,
  };
  for (final MapEntry(key: id, value: answer) in clueAnswers.entries) {
    puzzle.clues[id]!.answer = answer;
  }

  const entryAnswers = <String, int>{
    'A1': 11,
    'A3': 456,
    'A6': 468,
    'A7': 210,
    'A9': 4374,
    'A12': 60,
    'A13': 78,
    'A14': 2744,
    'A16': 446,
    'A18': 108,
    'A19': 988,
    'A20': 80,
    'D1': 144,
    'D2': 16384,
    'D3': 48,
    'D4': 52,
    'D5': 600,
    'D8': 16408,
    'D10': 72,
    'D11': 47,
    'D13': 741,
    'D15': 480,
    'D17': 68,
    'D18': 18,
  };
  for (final MapEntry(key: id, value: answer) in entryAnswers.entries) {
    puzzle.entries[id]!.answer = answer;
  }
}
