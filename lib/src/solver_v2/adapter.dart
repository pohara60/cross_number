import 'dart:math';

import 'package:collection/collection.dart';
import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver_tracer.dart';

import 'constraints.dart';
import 'engine.dart';

/// Turns an existing [PuzzleDefinition] into an [EngineProblem] for SolverV2.
///
/// The adapter deliberately reuses the existing model. It mirrors the set-up
/// that the legacy [Solver] constructor performs (clue domains, grid
/// population and puzzle constraint initialisation) and then installs the
/// scoped constraints used by the new engine.
class PuzzleDefinitionAdapter {
  final PuzzleDefinition puzzle;
  final SolverTracer tracer;
  final V2Statistics statistics;

  PuzzleDefinitionAdapter(
    this.puzzle, {
    required this.tracer,
    V2Statistics? statistics,
  }) : statistics = statistics ?? V2Statistics();

  EngineProblem build() {
    _preparePuzzle();

    final domains = DomainStore(puzzle, statistics, Trail());
    final constraints = ConstraintStore();
    final problem = EngineProblem(puzzle, domains, constraints, statistics, tracer);

    _addConstraints(constraints);

    // Puzzle-specific initialise hooks may add derived domains. Run them
    // before the first propagation pass and then mark the resulting state as
    // the root of the trail.
    problem.initialise();
    domains.refresh();
    domains.clearTrail();

    return problem;
  }

  /// Mirrors the legacy solver's constructor set-up.
  void _preparePuzzle() {
    for (final grid in puzzle.grids.values) {
      grid.populate(puzzle.entries);
    }

    for (final clue in puzzle.clues.values) {
      final entry = _entryForClue(clue);
      if (entry == null || entry.length > 5) continue;
      final min = pow(10, entry.length - 1).toInt();
      final max = pow(10, entry.length).toInt() - 1;
      clue.possibleValues = List<int>.generate(max - min + 1, (index) => min + index).toSet();
    }
  }

  Entry? _entryForClue(Clue clue) {
    if (clue.entry != null) return clue.entry;
    return puzzle.entries.values.firstWhereOrNull((entry) => entry.clueId == clue.id);
  }

  void _addConstraints(ConstraintStore store) {
    _addExpressionConstraints(store);
    _addClueEntryConstraints(store);
    _addGridConstraints(store);
    _addDistinctConstraints(store);
    _addOrderingConstraints(store);
    _addPuzzleConstraints(store);
  }

  void _addExpressionConstraints(ConstraintStore store) {
    final groupedIds = <String>{};
    for (final group in puzzle.findExpressableGroups()) {
      final expressables = group.expressables.map((id) => puzzle.expressables[id]).whereType<Expressable>().toList();
      if (expressables.length < 2) continue;
      store.add(ExpressionGroupConstraint(expressables));
      groupedIds.addAll(expressables.map((expressable) => expressable.id));
    }

    for (final expressable in puzzle.expressables.values) {
      if (groupedIds.contains(expressable.id)) continue;
      if (expressable.expressionTrees.isEmpty) continue;
      store.add(ExpressionPropagationConstraint(expressable));
    }
  }

  void _addClueEntryConstraints(ConstraintStore store) {
    for (final entry in puzzle.entries.values) {
      final clueId = entry.clueId;
      if (clueId == null) continue;
      final clue = puzzle.clues[clueId];
      if (clue == null) continue;
      store.add(ClueEntryConstraint(clue, entry, mappingFunction: puzzle.mappingFunction));
    }

    if (puzzle.mappingIsKnown) return;

    // The clue-to-entry link is decided during the mapping search. Install a
    // conditional link for every structurally compatible pair so the chosen
    // mapping keeps propagating during the branch and the inner value search.
    final clues = puzzle.clues.values.where((clue) => clue.entry == null).toList();
    for (final entry in puzzle.entries.values) {
      if (entry.clueId != null) continue;
      for (final clue in clues) {
        if (!_structurallyCompatible(clue, entry)) continue;
        store.add(ConditionalClueEntryConstraint(clue, entry, puzzle.mappingFunction));
      }
    }
  }

  /// The orientation and length filter that the mapping search also applies.
  static bool _structurallyCompatible(Clue clue, Entry entry) {
    final hasHint = PuzzleDefinition.clueHasOrientationHint(clue.id);
    final matchAcross = hasHint && (clue.id.startsWith('A') || clue.id.endsWith('A'));
    final matchDown = hasHint && (clue.id.startsWith('D') || clue.id.endsWith('D'));
    final allowAcross = matchAcross || (!matchAcross && !matchDown);
    final allowDown = matchDown || (!matchAcross && !matchDown);

    final orientationMatches = (allowAcross && entry.orientation == EntryOrientation.across) ||
        (allowDown && entry.orientation == EntryOrientation.down);
    if (!orientationMatches) return false;

    if (clue.length != null && clue.length != entry.length) return false;
    return true;
  }

  void _addGridConstraints(ConstraintStore store) {
    for (final grid in puzzle.grids.values) {
      for (var row = 0; row < grid.rows; row++) {
        for (var col = 0; col < grid.cols; col++) {
          final constraint = gridIntersectionForCell(grid.cells[row][col]);
          if (constraint != null) store.add(constraint);
        }
      }
    }
  }

  void _addDistinctConstraints(ConstraintStore store) {
    final distinct = puzzle.distinctConstraint;
    if (distinct.allClues) {
      store.add(AllDifferentConstraint(puzzle.clues.values.toList(), 'clues'));
    }
    if (distinct.allVariables) {
      store.add(AllDifferentConstraint(puzzle.variables.values.toList(), 'variables'));
    }
    if (distinct.allEntries) {
      store.add(AllDifferentConstraint(puzzle.entries.values.toList(), 'entries'));
    }
  }

  void _addOrderingConstraints(ConstraintStore store) {
    for (final constraint in puzzle.orderingConstraints) {
      store.add(OrderingPropagationConstraint(orderingExpressables(puzzle, constraint)));
    }
  }

  void _addPuzzleConstraints(ConstraintStore store) {
    for (final constraint in puzzle.puzzleConstraints) {
      store.add(PuzzleConstraintAdapter(constraint));
    }
  }
}
