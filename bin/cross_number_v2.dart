// ignore_for_file: unused_import

import 'dart:io';

import 'package:args/args.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/puzzle_diagnostics.dart';
import 'package:crossnumber/src/models/snakes_and_ladders_grid.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_tracer.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import '../tool/puzzle_catalogue.dart';

void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('puzzle', abbr: 'p', help: 'The name of the puzzle to solve.')
    ..addFlag('list', abbr: 'l', negatable: false, help: 'List available puzzles.')
    ..addFlag('trace', abbr: 't', help: 'Enable solver tracing.')
    ..addFlag('backtrace', abbr: 'b', help: 'Enable backtrace tracing.')
    ..addFlag('diagnostics', abbr: 'd', negatable: false, help: 'Report modelling gaps before solving.')
    ..addOption('engine',
        abbr: 'e',
        allowed: ['auto', 'legacy', 'v2'],
        defaultsTo: 'auto',
        help: 'Solver engine. auto (default) uses v2 for the verified catalogue and legacy '
            'otherwise; legacy is kept as a fallback.')
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Show this help.');

  try {
    final results = parser.parse(arguments);

    if (results['help'] as bool) {
      print('Cross Number Solver v2 CLI');
      print('Usage: dart run bin/cross_number_v2.dart [options]');
      print(parser.usage);
      return;
    }

    if (results['list'] as bool) {
      print('Available puzzles:');
      print(puzzleMap.keys.join('\n'));
      return;
    }

    final puzzleName = results['puzzle'] as String?;
    if (puzzleName == null) {
      print('Please specify a puzzle using --puzzle or -p.');
      print('Use --list to see available puzzles.');
      exit(1);
    }

    if (!puzzleMap.containsKey(puzzleName)) {
      print('Unknown puzzle: $puzzleName');
      print('Use --list to see available puzzles.');
      exit(1);
    }

    print('Cross Number Solver v2 CLI');
    print('Loading puzzle: $puzzleName');

    final puzzle = puzzleMap[puzzleName]!();

    // Special handling for Snakes and Ladders pre-processing
    if (puzzleName == 'snakes_and_ladders') {
      final grid = puzzle.grids['main']! as SnakesAndLaddersGrid;
      grid.populate(puzzle.entries);
      final result = grid.getWinningRolls();
      print('Winning die rolls: $result');
    }

    print('Puzzle: ${puzzle.name}');

    final tracer = SolverTracer(
      traceSolve: results['trace'] as bool,
      traceBacktrace: results['backtrace'] as bool,
    );

    final requestedEngine = results['engine'] as String;
    final engine = requestedEngine == 'auto' ? (v2Puzzles.contains(puzzleName) ? 'v2' : 'legacy') : requestedEngine;
    print('Engine: $engine');

    if (engine == 'v2') {
      final solver = SolverV2(puzzle, tracer: tracer);

      // Run after the engine has applied `initialise` hooks, because those hooks
      // may derive domains that the diagnostic should see.
      solver.initialise();
      if (results['diagnostics'] as bool) {
        print(diagnose(puzzle));
      }

      final result = solver.solve();
      print(result);

      // Search restores the root domains when it finishes. Put the first
      // solution back on the model so the grid, entries and clues below show
      // the answer instead of the unsolved domains.
      if (result.solutions.isNotEmpty) {
        result.solutions.first.applyToPuzzle(puzzle);
      }

      // Unknown-mapping puzzles only reveal the clue-to-entry mapping in the
      // solution. Print it once, in the same form as the legacy engine.
      if (result.solutions.isNotEmpty && result.solutions.first.clueEntries.isNotEmpty) {
        final mapping =
            result.solutions.first.clueEntries.entries.map((entry) => '${entry.key}->${entry.value}').join(', ');
        print('Clue mapping: $mapping');
      }

      for (final grid in puzzle.grids.values) {
        print(grid);
      }
      print('Entries:');
      for (final entry in puzzle.entries.values) {
        final value = entry.solution;
        print('${entry.id}: ${value ?? '${entry.possibleValues?.length ?? 0} values'}');
      }
      print('Clues:');
      for (final clue in puzzle.clues.values) {
        final value = clue.solution;
        print('${clue.id}: ${value ?? '${clue.possibleValues?.length ?? 0} values'}');
      }
      return;
    }

    var useTransitiveGrouping = ['asp', 'borderseries'].contains(puzzleName);

    final solver =
        Solver(puzzle, allowBacktracking: true, tracer: tracer, useTransitiveGrouping: useTransitiveGrouping);

    // Run after the Solver constructor, because `initialise` hooks may add
    // entries or derive domains that the diagnostic should see.
    if (results['diagnostics'] as bool) {
      print(diagnose(puzzle));
    }

    final mappingStrategy = puzzleName == 'allsquare'
        ? MappingStrategy.entryPriority
        : puzzle.clues.length == puzzle.entries.length
            ? MappingStrategy.entryMrv
            : MappingStrategy.cluePriority;

    // Stop after the first solution, matching the SolverV2 CLI.
    solver.solve(() => false, mappingStrategy);
  } on FormatException catch (e) {
    print(e.message);
    print('');
    print(parser.usage);
    exit(1);
  } on PuzzleException catch (e) {
    print('Error loading puzzle: ${e.msg}');
    exit(1);
  }
}
