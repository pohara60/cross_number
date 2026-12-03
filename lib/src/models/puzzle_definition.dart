import 'package:collection/collection.dart';
import 'package:crossnumber/src/models/expressable_group.dart';
import 'package:crossnumber/src/models/digit_range_constraint.dart';
import 'package:crossnumber/src/models/distinct_constraint.dart';
import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/models/expression_constraint.dart';
import 'package:crossnumber/src/models/ordering_constraint.dart';
import 'package:crossnumber/src/models/statement.dart';
import 'package:crossnumber/src/solver_engine.dart';
import '../expressions/generators.dart';
import '../expressions/inverter.dart';
import '../expressions/monadic.dart';
import 'clue.dart';
import 'entry.dart';
import 'grid.dart';
import 'puzzle_constraint.dart';
import 'variable.dart';

typedef MappingFunction = int Function(int clueValue);

/// A container for all the components of a cross number puzzle.
///
/// This class brings together the grids, entries, clues, and variables
/// that define a puzzle.
class PuzzleDefinition {
  /// Name
  final String name;

  /// A map of grid IDs to [Grid] objects.
  final Map<String, Grid> grids;
  bool get isMultiGrid => grids.length > 1;
  Grid get grid => grids.values.first;

  /// A map of entry IDs to [Entry] objects.
  final Map<String, Entry> entries;

  /// A map of clue IDs to [Clue] objects.
  final Map<String, Clue> clues;

  /// A map of variable names to [Variable] objects.
  final Map<String, Variable> variables;

  /// A list of ordering constraints.
  final List<OrderingConstraint> orderingConstraints;

  /// A list of puzzle constraints.
  final List<PuzzleConstraint> puzzleConstraints;

  /// Digit constraint
  late final DistinctConstraint distinctConstraint;

  /// Statements
  final Map<String, Statement> statements;

  /// Whether unspecified statements are added as negated constraints.
  final bool addNotStatements;

  /// All Expressables, i.e. clue, expressions and variables
  final List<Expressable> allExpressables = [];

  /// A map of expressable IDs to [Expressable] objects that have expressions.
  final Map<String, Expressable> expressables = {};

  /// A flag indicating whether the mapping between clues and entries is known.
  /// If `true`, the solver will use a direct solving method.
  /// If `false`, the solver will use a backtracking algorithm to find the mapping.
  final bool mappingIsKnown;
  MappingFunction? mappingFunction;

  /// The engine currently solving this puzzle.
  ///
  /// Each solver sets this before running puzzle-constraint initialisation.
  /// Constraints that genuinely need engine-specific behaviour should branch on
  /// it; most constraints should stay engine-agnostic.
  SolverEngine solverEngine = SolverEngine.legacy;

  /// True when [solverEngine] is the scoped SolverV2 engine.
  bool get isV2 => solverEngine == SolverEngine.v2;

  factory PuzzleDefinition.fromString({
    required String name,
    required String gridString,
    List<String>? gridNames,
    required Map<String, Clue> clues,
    required Map<String, Variable> variables,
    Map<String, Entry>? entries,
    Map<String, Statement>? statements,
    List<OrderingConstraint> orderingConstraints = const [],
    List<PuzzleConstraint> puzzleConstraints = const [],
    DistinctConstraint? distinctConstraint,
    String? digitConstraint,
    bool addNotStatements = false,
    mappingIsKnown = true,
    mappingFunction,
  }) {
    final (grids, puzzleEntries) = fromStringInternal(
      name: name,
      gridString: gridString,
      gridNames: gridNames,
      entries: entries,
    );
    return PuzzleDefinition(
      name: name,
      grids: grids,
      entries: puzzleEntries,
      clues: clues,
      variables: variables,
      orderingConstraints: orderingConstraints,
      puzzleConstraints: puzzleConstraints,
      digitConstraint: digitConstraint,
      distinctConstraint: distinctConstraint,
      mappingIsKnown: mappingIsKnown,
      mappingFunction: mappingFunction,
      statements: statements ?? {},
      addNotStatements: addNotStatements,
    );
  }

  static (Map<String, Grid> grid, Map<String, Entry> entries) fromStringInternal({
    required String name,
    required String gridString,
    List<String>? gridNames,
    Map<String, Entry>? entries,
  }) {
    final Map<String, Grid> grids = {};
    final Map<String, Entry> puzzleEntries = {};

    if (gridNames == null || gridNames.isEmpty) {
      // Backward compatibility: single grid
      final grid = Grid.fromString(gridString);
      grids['main'] = grid;
      final gridEntries = grid.entries;
      if (entries != null) {
        for (var entry in entries.values) {
          if (!gridEntries.containsKey(entry.id)) {
            throw PuzzleException('Entry ${entry.id} not found in grid definition.');
          }
          // Override entry with grid entry position, length, orientation
          var gridEntry = gridEntries[entry.id]!;
          var puzzleEntry = updateEntry(entry, gridEntry, grid);
          puzzleEntries[entry.id] = puzzleEntry;
        }
        // Check all grid entries are provided, add any missing ones
        var additionalEntries = gridEntries.values.where((entry) => !puzzleEntries.containsKey(entry.id)).toList();
        for (var entry in additionalEntries) {
          entry.clueId = null; // Ensure no default clue mapping
          puzzleEntries[entry.id] = entry;
        }
      } else {
        puzzleEntries.addAll(gridEntries);
      }
    } else {
      // Multiple grids
      final Map<String, Entry> gridEntries = {};
      for (var gridName in gridNames) {
        final grid = Grid.fromString(gridString, name: gridName);
        grids[gridName] = grid;
        for (var entry in grid.entries.values) {
          final prefixedId = '$gridName.${entry.id}';
          gridEntries[prefixedId] = entry.copyWith(id: prefixedId);
        }
      }

      if (entries != null) {
        for (var entry in entries.values) {
          if (!gridEntries.containsKey(entry.id)) {
            throw PuzzleException('Entry ${entry.id} not found in grid definitions.');
          }
          var gridEntry = gridEntries[entry.id]!;
          var grid = grids[gridEntry.id.split('.').first]!;
          var puzzleEntry = updateEntry(entry, gridEntry, grid);
          puzzleEntries[entry.id] = puzzleEntry;
        }
        // Add any grid entries that were not in the provided entries
        var additionalEntries = gridEntries.values.where((entry) => !puzzleEntries.containsKey(entry.id)).toList();
        for (var entry in additionalEntries) {
          entry.clueId = null; // Ensure no default clue mapping
          puzzleEntries[entry.id] = entry;
          puzzleEntries[entry.id] = entry;
        }
      } else {
        puzzleEntries.addAll(gridEntries);
      }
    }
    return (grids, puzzleEntries);
  }

  /// Creates a new puzzle definition with the given components.
  PuzzleDefinition(
      {required this.name,
      required this.grids,
      required this.entries,
      required this.clues,
      required this.variables,
      this.statements = const {},
      this.orderingConstraints = const [],
      puzzleConstraints = const [],
      distinctConstraint,
      String? digitConstraint,
      this.addNotStatements = false,
      this.mappingIsKnown = true,
      this.mappingFunction})
      : distinctConstraint = distinctConstraint ?? DistinctConstraint(),
        puzzleConstraints = List<PuzzleConstraint>.from(puzzleConstraints) {
    var exception = false;
    // Set clue entry references where applicable
    for (final clue in clues.values) {
      var entry = entries.values.firstWhereOrNull((e) => e.clueId == clue.id);
      if (entry != null) {
        clue.entry = entry;
      }
    }
    // Check all entries with clues have a matching clue
    var errorEntries =
        entries.values.where((entry) => entry.clueId != null && !clues.containsKey(entry.clueId)).toList();
    if (errorEntries.isNotEmpty) {
      exception = true;
      print('Entries with clues not found in clues map: ${errorEntries.map((e) => e.id).join(', ')}');
    }
    // If multi-grid, then entries and linked clues must have grid prefix
    for (final entry in entries.values) {
      if (checkGridReference('Entry', entry.id)) exception = true;
      if (entry.clueId != null && entry.clueId!.isNotEmpty) {
        if (checkGridReference('Entry ${entry.id} Clue', entry.clueId!)) {
          exception = true;
        }
      }
    }

    // Add entry statements to expression constraints
    for (final entry in entries.values) {
      if (entry.statements.isNotEmpty) {
        final entryStatements = <({Statement statement, int index, bool negated})>[];
        final statementIds =
            entry.statements.trim().isEmpty ? <String>[] : entry.statements.trim().split(RegExp(r'\s+'));
        for (var index = 0; index < statementIds.length; index++) {
          final statementId = statementIds[index];
          if (!statements.containsKey(statementId)) {
            exception = true;
            print('Entry ${entry.id} references unknown statement $statementId');
          } else {
            var statement = statements[statementId]!;
            if (statement.expression.isNotEmpty) {
              entryStatements.add((statement: statement, index: index, negated: false));
            }
          }
        }
        if (addNotStatements) {
          for (final statement in statements.values) {
            if (!statementIds.contains(statement.id) && statement.expression.isNotEmpty) {
              entryStatements.add((statement: statement, index: entryStatements.length, negated: true));
            }
          }
        }
        entryStatements.sort((a, b) {
          if (a.negated != b.negated) return a.negated ? 1 : -1;
          if (a.negated) return a.index.compareTo(b.index);
          return b.statement.priority != a.statement.priority
              ? b.statement.priority.compareTo(a.statement.priority)
              : a.index.compareTo(b.index);
        });
        if (entryStatements.isNotEmpty) {
          if (entry.constraints.isEmpty) entry.constraints = []; // Replace const []
          for (final item in entryStatements) {
            final expression = item.negated ? 'NOT (${item.statement.expression})' : item.statement.expression;
            entry.constraints.add(ExpressionConstraint(expression));
          }
        }
      }
    }

    // Parse all expressions
    allExpressables.addAll(clues.values);
    allExpressables.addAll(variables.values);
    allExpressables.addAll(entries.values);
    for (final expressable in allExpressables) {
      for (final constraint in expressable.expressionConstraints) {
        if (expressable.addExpression(constraint)) {
          expressables.putIfAbsent(expressable.id, () => expressable);
        } else {
          exception = true;
        }
      }
    }

    if (exception) {
      throw PuzzleException('One or more clues could not be parsed.');
    }

    // Check all variables are defined for expressables
    // Invert clue expressions for entries
    // Invert entry expressions for other entries that do not have expressions
    final entriesWithExpressions = entries.values.where((e) => e.expressionTrees.isNotEmpty).map((e) => e.id).toList();
    for (final expressable in List<Expressable>.from(expressables.values)) {
      var index = 0;
      // ignore: unused_local_variable
      for (final constraint in expressable.expressionConstraints) {
        var expressionTree = expressable.expressionTrees[index];
        var variableList = expressable.variableLists[index];
        for (final variable in variableList) {
          try {
            getExpressable(variable);
          } on PuzzleException {
            exception = true;
            print('Variable $variable used in expression for ${expressable.id} is not defined.');
          }

          // if (expressable is Clue && entries.containsKey(variable)) {
          if (entries.containsKey(variable) && !entriesWithExpressions.contains(variable)) {
            var entry = entries[variable]!;
            final inverter = ExpressionInverter(expressionTree, expressable, entry);
            final invertedExpression = inverter.invert();
            if (invertedExpression != null) {
              entry.addExpressionFromTree(invertedExpression);
              expressables.putIfAbsent(entry.id, () => entry);
            }
          }
        }
        index++;
      }
    }

    var minDigit = 0;
    var maxDigit = 9;
    if (digitConstraint != null) {
      var parts = digitConstraint.split(',');
      var valid = false;
      if (parts.length == 2) {
        var min = int.tryParse(parts[0]);
        var max = int.tryParse(parts[1]);
        if (min != null && max != null && min <= max) {
          this.puzzleConstraints.add(DigitRangeConstraint(min: min, max: max));
          valid = true;
          minDigit = min;
          maxDigit = max;
        }
      }
      if (!valid) {
        exception = true;
        print('Invalid digit constraint "$digitConstraint". Should be "min,max" with min <= max.');
      }
    }

    // Initial update of entry digits
    for (var grid in grids.values) {
      for (var row = 0; row < grid.rows; row++) {
        for (var col = 0; col < grid.cols; col++) {
          var cell = grid.cells[row][col];
          if (cell.acrossEntry != null && cell.downEntry != null) {
            if (cell.acrossEntry!.col == col && cell.downEntry!.row != row) {
              // The down entry cannot have zero in this row
              var entry = cell.downEntry!;
              var digit = row - entry.row;
              if (entry.possibleValues != null) {
                entry.possibleValues = entry.possibleValues!.where((v) => v.toString()[digit] != '0').toSet();
              }
            }
            if (cell.acrossEntry!.col != col && cell.downEntry!.row == row) {
              // The across entry cannot have zero in this row
              var entry = cell.acrossEntry!;
              var digit = col - entry.col;
              if (entry.possibleValues != null) {
                entry.possibleValues = entry.possibleValues!.where((v) => v.toString()[digit] != '0').toSet();
              }
            }
          }
          // Digit constraints
          if (minDigit > 0 || maxDigit < 9) {
            var digits = List.generate(maxDigit - minDigit + 1, (index) => "0123456789"[minDigit + index]);
            if (cell.acrossEntry != null) {
              var entry = cell.acrossEntry!;
              var digit = row - entry.row;
              if (entry.possibleValues != null) {
                entry.possibleValues = entry.possibleValues!.where((v) => digits.contains(v.toString()[digit])).toSet();
              }
            }
          }
        }
      }
    }

    registerPuzzleFunctions();

    if (exception) {
      throw PuzzleException('One or more clues could not be parsed.');
    }

    print(this);
  }

  bool checkGridReference(String type, String name) {
    var exception = false;
    if (name.contains('.')) {
      final names = name.split('.');
      if (!grids.containsKey(names[0])) {
        exception = true;
        print('$type $name has unknown grid prefix ${names[0]}');
      }
    } else if (isMultiGrid) {
      exception = true;
      print('$type $name should have grid prefix');
    }
    return exception;
  }

  List<ExpressableGroup> findExpressableGroups() {
    final expressableGroups = <ExpressableGroup>[];
    final expressableVariables = <String, List<String>>{};

    // Find variables for each clue
    for (var expressable in expressables.values) {
      final variables = <String>{};
      for (var constraint in expressable.constraints) {
        if (constraint is ExpressionConstraint) {
          variables.addAll(constraint.variables);
        }
      }
      if (variables.isNotEmpty) {
        var sortedVariables = variables.toList()..sort();
        expressableVariables[expressable.id] = sortedVariables;
      }
    }

    // Group expressables by common variables
    final variableGroups = <String, List<String>>{};
    for (var expressableId in expressableVariables.keys) {
      final variables = expressableVariables[expressableId]!.join(',');
      variableGroups.putIfAbsent(variables, () => []).add(expressableId);
    }

    // Create ExpressableGroup objects
    for (var group in variableGroups.keys) {
      var variables = group.split(',');
      if (variables.length == 1) continue; // Skip single variable groups
      final expressableIds = variableGroups[group]!;
      if (expressableIds.length > 1) {
        expressableGroups.add(ExpressableGroup(expressables: expressableIds, variables: variables));
      }
    }

    return expressableGroups;
  }

  PuzzleDefinition copyWith({
    String? name,
    Map<String, Grid>? grids,
    Map<String, Entry>? entries,
    Map<String, Clue>? clues,
    Map<String, Variable>? variables,
    Map<String, Statement>? statements,
    List<OrderingConstraint>? orderingConstraints,
    bool? mappingIsKnown,
    MappingFunction? mappingFunction,
  }) {
    return PuzzleDefinition(
      name: name ?? this.name,
      grids: grids ?? this.grids.map((key, value) => MapEntry(key, value.copyWith())),
      entries: entries ?? this.entries.map((key, value) => MapEntry(key, value.copyWith())),
      clues: clues ?? this.clues.map((key, value) => MapEntry(key, value.copyWith())),
      variables: variables ?? this.variables.map((key, value) => MapEntry(key, value.copyWith())),
      statements: statements ?? this.statements.map((key, value) => MapEntry(key, value.copyWith())),
      addNotStatements: addNotStatements,
      orderingConstraints: orderingConstraints ?? this.orderingConstraints,
      mappingIsKnown: mappingIsKnown ?? this.mappingIsKnown,
      mappingFunction: mappingFunction ?? this.mappingFunction,
    );
  }

  @override
  String toString() {
    var b = StringBuffer();
    b.writeln('Puzzle: $name');
    b.writeln('Grids: ${grids.keys}');
    b.writeln('Entries:{');
    for (var entry in entries.values) {
      b.writeln('  $entry');
    }
    b.writeln('}');
    b.writeln('Clues:{');
    for (var clue in clues.values) {
      b.writeln('  $clue');
    }
    b.writeln('}');
    b.writeln('Variables:{');
    for (var variable in variables.values) {
      b.writeln('  $variable');
    }
    b.writeln('}');
    return b.toString();
  }

  /// True when a clue id encodes an orientation hint.
  ///
  /// Single-letter ids such as `A` or `D` are clue labels, not orientation
  /// hints; treating them as hints would wrongly restrict the mapping.
  static bool clueHasOrientationHint(String id) {
    if (id.length <= 1) return false;
    return id.startsWith('A') || id.endsWith('A') || id.startsWith('D') || id.endsWith('D');
  }

  /// For each clue in [unmappedClues], find the list of possible entries
  /// from [availableEntries] that match the clue's length and constraints.
  Map<Clue, List<Entry>> getPossibleEntriesForClues(List<Clue> unmappedClues, List<Entry> availableEntries) {
    final Map<Clue, List<Entry>> cluePossibleEntries = {};
    for (var clue in unmappedClues) {
      var hasHint = clueHasOrientationHint(clue.id);
      var matchAcross = hasHint && (clue.id.startsWith('A') || clue.id.endsWith('A'));
      var matchDown = hasHint && (clue.id.startsWith('D') || clue.id.endsWith('D'));
      if (!matchDown && !matchAcross) {
        // No heuristic mapping
        matchAcross = true;
        matchDown = true;
      }
      final possibleEntries = availableEntries.where((entry) {
        // Check orientation
        if (!(matchAcross && entry.orientation == EntryOrientation.across ||
            matchDown && entry.orientation == EntryOrientation.down)) {
          return false;
        }
        // Check possible values, if known
        var entryValues = clue.possibleValues!;
        if (mappingFunction != null) {
          entryValues = clue.possibleValues!.map((v) => mappingFunction!(v)).toSet();
        }
        if (clue.possibleValues != null && entry.possibleValues != null) {
          assert(entry.possibleValues!.isNotEmpty);
          if (entryValues.intersection(entry.possibleValues!).isEmpty) {
            return false;
          }
        } else {
          // If entry has no possible values, but clue does, filter by length
          if (!entryValues.any((v) => v.toString().length == entry.length)) {
            return false;
          }
        }
        return true;
      }).toList();
      assert(possibleEntries.isNotEmpty);
      cluePossibleEntries[clue] = possibleEntries;
    }
    // Order the map by number of entries (fewest first)
    // var sortedEntries = cluePossibleEntries.entries.toList()
    //   ..sort((a, b) => a.value.length.compareTo(b.value.length));
    // Order the map by number of values (fewest first)
    var sortedEntries = cluePossibleEntries.entries.toList()
      ..sort((a, b) => a.key.possibleValues!.length.compareTo(b.key.possibleValues!.length));
    cluePossibleEntries
      ..clear()
      ..addEntries(sortedEntries);
    return cluePossibleEntries;
  }

  /// For each entry in [availableEntries], find the list of possible clues
  /// from [unmappedClues] that match the entry's length and constraints.
  Map<Entry, List<Clue>> getPossibleCluesForEntries(List<Clue> unmappedClues, List<Entry> availableEntries) {
    final Map<Entry, List<Clue>> entryPossibleClues = {};
    for (var entry in availableEntries) {
      final possibleClues = <Clue>[];
      for (var clue in unmappedClues) {
        var hasHint = clueHasOrientationHint(clue.id);
        var matchAcross = hasHint && (clue.id.startsWith('A') || clue.id.endsWith('A'));
        var matchDown = hasHint && (clue.id.startsWith('D') || clue.id.endsWith('D'));
        if (!matchDown && !matchAcross) {
          // No heuristic mapping
          matchAcross = true;
          matchDown = true;
        }
        // Check orientation
        if (!(matchAcross && entry.orientation == EntryOrientation.across ||
            matchDown && entry.orientation == EntryOrientation.down)) {
          continue;
        }
        // Filter by length if available
        if (clue.length != null && clue.length! != entry.length) {
          continue;
        }
        // Check possible values, if known
        if (clue.possibleValues != null && entry.possibleValues != null) {
          assert(entry.possibleValues!.isNotEmpty);
          var entryValues = clue.possibleValues!;
          if (mappingFunction != null) entryValues = clue.possibleValues!.map((v) => mappingFunction!(v)).toSet();
          if (entryValues.intersection(entry.possibleValues!).isEmpty) {
            continue;
          }
        }
        possibleClues.add(clue);
      }
      if (possibleClues.isEmpty) continue;
      entryPossibleClues[entry] = possibleClues;
    }
    // Order the map by number of clues (fewest first)
    var sortedEntries = entryPossibleClues.entries.toList()..sort((a, b) => a.value.length.compareTo(b.value.length));
    entryPossibleClues
      ..clear()
      ..addEntries(sortedEntries);
    return entryPossibleClues;
  }

  Expressable getExpressable(String expressableName) {
    if (expressableName.contains('.')) {
      // Grid-specific reference
      var expressable = entries[expressableName] ?? clues[expressableName];
      if (expressable != null) return expressable;
    }

    // Non-prefixed reference
    var expressable = variables[expressableName] as Expressable?;
    expressable ??= clues[expressableName];
    expressable ??= entries[expressableName];

    // Backward compatibility for single-grid puzzles
    if (expressable == null && grids.length == 1 && grids.keys.first == 'main') {
      // Already checked entries and clues without prefix
    }

    if (expressable == null) {
      throw PuzzleException('Expressable $expressableName not found.');
    }
    return expressable;
  }

  /// True when every solved entry agrees at every shared grid cell.
  ///
  /// This is a leaf check. Unclued entries can be skipped during propagation,
  /// so the engines must verify the intersections once every entry is solved.
  bool areGridIntersectionsConsistent() {
    for (final grid in grids.values) {
      for (var row = 0; row < grid.rows; row++) {
        for (var col = 0; col < grid.cols; col++) {
          final cell = grid.cells[row][col];
          final parts = <({Entry entry, int index})>[
            if (cell.acrossEntry != null) (entry: cell.acrossEntry!, index: cell.acrossIndex),
            if (cell.downEntry != null) (entry: cell.downEntry!, index: cell.downIndex),
            if (cell.upEntry != null) (entry: cell.upEntry!, index: cell.upIndex),
          ];
          if (parts.length < 2) continue;
          int? digit;
          for (final part in parts) {
            final solution = part.entry.solution;
            if (solution == null) return false;
            final text = solution.toString();
            if (part.index < 0 || part.index >= text.length) return false;
            final current = text.codeUnitAt(part.index) - 48;
            if (digit == null) {
              digit = current;
            } else if (digit != current) {
              return false;
            }
          }
        }
      }
    }
    return true;
  }

  bool isSolutionValid() {
    // Check if all expressables have a single value
    // print(
    //     'isSolutionValid solved ${allExpressables.where((expressable) => expressable.isSolved).length}');
    // if (!allExpressables.every((expressable) => expressable.isSolved)) {
    //   return false;
    // }

    // Check if all entries have a single value
    if (!entries.values.every((expressable) => expressable.isSolved)) {
      return false;
    }
    if (!areGridIntersectionsConsistent()) {
      return false;
    }

    // Check puzzle-specific constraints
    for (var constraint in puzzleConstraints) {
      if (!constraint.checkSolution(this)) {
        return false;
      }
    }
    return true;
  }

  static Entry updateEntry(Entry entry, Entry gridEntry, Grid grid) {
    var puzzleEntry = entry.copyWith(
      row: gridEntry.row,
      col: gridEntry.col,
      length: gridEntry.length,
      orientation: gridEntry.orientation,
      possibleValues: gridEntry.possibleValues,
    );
    grid.replaceEntry(puzzleEntry);
    return puzzleEntry;
  }

  void registerPuzzleFunctions() {
    // Register puzzle specific functions
    final MonadicFunctionRegistry monadicFunctionRegistry = MonadicFunctionRegistry();
    monadicFunctionRegistry.registerFunction('islowestacross', lowestAcross);
    monadicFunctionRegistry.registerFunction('ishighestacross', highestAcross);

    // Register puzzle specific functions
    final GeneratorRegistry generatorRegistry = GeneratorRegistry();
    generatorRegistry.register('sumdigits', SumDigitsGenerator(this));
    generatorRegistry.register('numberevendigits', NumberEvenDigitsDigitsGenerator(this));
  }

  List<int> lowestAcross(List<int> values, {int? max, int? min}) {
    // Remove values that are higher than a known across entry
    var lowestAcrossEntry = entries.values
        .where((e) => e.orientation == EntryOrientation.across)
        .map((e) => e.max)
        .whereType<int>()
        .fold<int?>(null, (prev, element) {
      if (prev == null) return element;
      return element < prev ? element : prev;
    });
    if (lowestAcrossEntry != null) {
      return values.where((v) => v <= lowestAcrossEntry).toList();
    }
    return values;
  }

  List<int> highestAcross(List<int> values, {int? max, int? min}) {
    // Remove values that are lower than a known across entry
    var highestAcrossEntry = entries.values
        .where((e) => e.orientation == EntryOrientation.across)
        .map((e) => e.min)
        .whereType<int>()
        .fold<int?>(null, (prev, element) {
      if (prev == null) return element;
      return element > prev ? element : prev;
    });
    if (highestAcrossEntry != null) {
      return values.where((v) => v >= highestAcrossEntry).toList();
    }
    return values;
  }
}

class SumDigitsGenerator extends Generator {
  final PuzzleDefinition puzzle;
  SumDigitsGenerator(this.puzzle);
  @override
  List<int> getValues(int min, int max) {
    var minSumAll = 0;
    var maxSumAll = 0;
    // Accumulate the min and max digit sums across all grids
    for (var gridName in puzzle.grids.keys) {
      var (minSum, maxSum) = puzzle.grids[gridName]!.getDigitSumRange();
      if (minSumAll == 0) {
        minSumAll = minSum;
        maxSumAll = maxSum;
      } else {
        minSumAll += minSum;
        maxSumAll += maxSum;
      }
    }
    if (minSumAll < min) minSumAll = min;
    if (maxSumAll > max) maxSumAll = max;
    return List.generate(maxSumAll - minSumAll + 1, (index) => minSumAll + index).toList();
  }
}

class NumberEvenDigitsDigitsGenerator extends Generator {
  final PuzzleDefinition puzzle;
  NumberEvenDigitsDigitsGenerator(this.puzzle);
  @override
  List<int> getValues(int min, int max) {
    var minCountAll = 0;
    var maxCountAll = 0;
    // Accumulate the min and max digit sums across all grids
    for (var gridName in puzzle.grids.keys) {
      var (minCount, maxCount) = puzzle.grids[gridName]!.getEvenDigitCountRange();
      if (minCountAll == 0) {
        minCountAll = minCount;
        maxCountAll = maxCount;
      } else {
        minCountAll += minCount;
        maxCountAll += maxCount;
      }
    }
    if (minCountAll < min) minCountAll = min;
    if (maxCountAll > max) maxCountAll = max;
    return List.generate(maxCountAll - minCountAll + 1, (index) => minCountAll + index).toList();
  }
}

/// An error thrown when the parser encounters a syntax error.
class PuzzleException implements Exception {
  String? msg;
  PuzzleException([this.msg]);
}
