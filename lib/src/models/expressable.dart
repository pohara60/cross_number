import 'package:crossnumber/src/expressions/expression.dart';
import 'package:crossnumber/src/expressions/parser.dart';

import '../expressions/evaluator.dart';
import '../expressions/variable_visitor.dart';
import 'constraint.dart';
import 'expression_constraint.dart';

abstract class Expressable {
  String get id;

  /// The set of possible integer values for this clue.
  /// This set is narrowed down by the solver as constraints are applied.
  Set<int>? _possibleValues;
  Set<int>? get possibleValues => _possibleValues;
  static bool checkAnswer = true;
  set possibleValues(Set<int>? values) {
    if (checkAnswer) _checkAnswer(values);
    _possibleValues = values;
  }

  set value(int value) {
    possibleValues = {value};
  }

  bool get isSolved => (possibleValues?.length ?? 0) == 1;
  bool get isNotSolved => (possibleValues?.length ?? 1) != 1;
  int? get solution => isSolved ? possibleValues!.single : null;

  int? get min =>
      possibleValues == null || possibleValues!.isEmpty ? null : possibleValues!.reduce((a, b) => a < b ? a : b);

  int? get max =>
      possibleValues == null || possibleValues!.isEmpty ? null : possibleValues!.reduce((a, b) => a > b ? a : b);

  /// The expression trees from the expression constraints for this expressable.
  Iterable<Constraint> get constraints;
  Iterable<ExpressionConstraint> get expressionConstraints => constraints.whereType<ExpressionConstraint>();

  final expressionTrees = <Expression>[];
  Expression get expressionTree => expressionTrees.first;
  final variableLists = <List<String>>[];
  final allVariables = <String>[];
  List<String> get variables => variableLists.first;

  bool addExpression(ExpressionConstraint constraint) {
    final parser = Parser(constraint.expression, currentExpressableId: id);
    try {
      final expressionTree = parser.parse();
      constraint.expressionTree = expressionTree;
      constraint.expressionTreeOwnerId = id;
      final variableVisitor = VariableVisitor();
      expressionTree.accept(variableVisitor, min: 1, max: 1); // min, max not used here
      constraint.variables = variableVisitor.variables.toList();
      expressionTrees.add(constraint.expressionTree!);
      final variables = constraint.variables.toList();
      variableLists.add(variables);
      for (var v in variables) {
        if (!allVariables.contains(v)) {
          allVariables.add(v);
        }
      }
    } on ParseException catch (e) {
      print('Error parsing expressable $id expression "${constraint.expression}": ${e.msg}');
      return false;
    }
    return true;
  }

  void addExpressionFromTree(Expression expressionTree) {
    final variableVisitor = VariableVisitor();
    expressionTree.accept(variableVisitor, min: 1, max: 1); // min, max not used here
    expressionTrees.add(expressionTree);
    var variableList = variableVisitor.variables.toList();
    variableLists.add(variableList);
    for (var v in variableList) {
      if (!allVariables.contains(v)) {
        allVariables.add(v);
      }
    }
  }

  /// Use the declared entry/clue length to derive expression evaluation
  /// bounds when no materialised possible-values set exists.
  ///
  /// Opt-in so existing puzzles keep their established evaluation ranges.
  bool useLengthRange = false;

  /// Answer used for debugging
  /// This is not used in the solver.
  /// The expected answer, when the puzzle defines one.
  ///
  /// This is set by `setAnswers` and is only used by diagnostics and tests; the
  /// solver does not read it.
  int? answer;

  void _checkAnswer(Set<int>? values) {
    if (values != null && answer != null) {
      if (!values.contains(answer)) {
        throw EvaluatorException('Expressable $id: Answer $answer is not in the possible values $values');
      }
    }
  }
}
