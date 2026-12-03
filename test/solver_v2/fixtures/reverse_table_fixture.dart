import 'package:crossnumber/src/expressions/polyadic.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/variable.dart';

/// Stage 9 fixture: a registered look-up function and the reverse operator.
///
/// The model expresses the plan's "table" and "reverse pair" constraints as
/// ordinary `ExpressionConstraint`s. The first entry takes its value from a
/// registered polyadic function standing in for a look-up table; the second
/// entry is the reverse of the first.
///
///     A1 = tablepair(1) = 128
///     A2 = 'A1          = 821
///
/// With [reverse] false the second entry has no expression, so propagation
/// cannot finish and the fixture proves the reverse constraint does work.
PuzzleDefinition reverseTableFixture({bool reverse = true}) {
  final registry = PolyadicFunctionRegistry();
  const table = {1: 128, 2: 821};
  registry.registerFunction(
    'tablepair',
    (values, {int? min, int? max}) {
      if (values.isEmpty) return const <int>[];
      final value = table[values.first];
      return value == null ? const <int>[] : [value];
    },
  );

  final gridString = [
    '+--+--+--+',
    '|1 :  :  |',
    '+--+--+--+',
    '|2 :  :  |',
    '+--+--+--+',
  ].join('\n');

  return PuzzleDefinition.fromString(
    name: 'SolverV2 reverse table fixture',
    gridString: gridString,
    entries: {
      'A1': Entry(
        id: 'A1',
        constraints: [ExpressionConstraint(r'£tablepair(1)')],
      ),
      'A2': Entry(
        id: 'A2',
        constraints: reverse ? [ExpressionConstraint("'A1")] : const [],
      ),
    },
    clues: {},
    variables: <String, Variable>{},
  );
}
