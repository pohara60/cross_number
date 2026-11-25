// ignore_for_file: unused_import

import 'dart:io';

import 'package:args/args.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/models/puzzle_diagnostics.dart';
import 'package:crossnumber/src/models/snakes_and_ladders_grid.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_tracer.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import '../puzzles/abcd.dart';
import '../puzzles/after_nicholas.dart';
import '../puzzles/allsquare.dart';
import '../puzzles/asp.dart';
import '../puzzles/couples_differences.dart';
import '../puzzles/die_another_day.dart';
import '../puzzles/increasing_prime.dart';
import '../puzzles/mathematical_inspiration.dart';
import '../puzzles/onesumamuse.dart';
import '../puzzles/primania.dart';
import '../puzzles/puzzle2.dart';
import '../puzzles/puzzle3.dart';
import '../puzzles/relationship.dart';
import '../puzzles/simple_puzzle.dart';
import '../puzzles/snakes_and_ladders.dart';
import '../puzzles/splits.dart';
import '../puzzles/sum_squares.dart';
import '../puzzles/summingsquares.dart';
import '../puzzles/thirty.dart';
import '../puzzles/threes.dart';
import '../puzzles/twosquares.dart';
import '../puzzles/wheels.dart';
import '../puzzles/yet_another_sudoku.dart';
import '../puzzles/elementary_number_theory.dart';
import '../puzzles/all_square.dart';
import '../puzzles/containing_pi.dart';
import '../puzzles/triples.dart';
import '../puzzles/borderseries.dart';

final puzzleMap = <String, PuzzleDefinition Function()>{
  'abcd': abcd,
  'after_nicholas': afterNicholas,
  'allsquare': allsquare,
  'asp': asp,
  'couples_differences': couplesDifferences,
  'die_another_day': dieAnotherDay,
  'increasing_prime': increasingPrimes,
  'mathematical_inspiration': mathematicalInspiration,
  'onesumamuse': onesumamuse,
  'primania': primania,
  'puzzle2': puzzle2,
  'puzzle3': puzzle3,
  'relationship': relationship,
  'simple_puzzle': simplePuzzle,
  'snakes_and_ladders': snakesAndLadders,
  'splits': splits,
  'sum_squares': sumsquares,
  'thirty': thirty,
  'threes': threes,
  'twosquares': twosquares,
  'wheels': wheels,
  'summingsquares': summingsquares,
  'yet_another_sudoku': yetAnotherSudoku,
  'elementary_number_theory': elementary_number_theory,
  'all_square': all_square,
  'containing_pi': containing_pi,
  'triples': triples,
  'borderseries': borderseries,
};

/// Puzzles that are known to solve with the features implemented in SolverV2.
///
/// A puzzle is only added after the engine features it uses have stage tests
/// and the puzzle has a parity test against the legacy solver.
const v2Puzzles = <String>{
  'simple_puzzle',
  'abcd',
  'after_nicholas',
  'all_square',
  'allsquare',
  'asp',
  'borderseries',
  'containing_pi',
  'couples_differences',
  'elementary_number_theory',
  'increasing_prime',
  'mathematical_inspiration',
  'primania',
  'puzzle2',
  'puzzle3',
  'relationship',
  'snakes_and_ladders',
  'sum_squares',
  'summingsquares',
  'threes',
  'triples',
  'twosquares',
  'wheels',
  'yet_another_sudoku',
};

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

    var mappingStrategy = puzzleName == 'allsquare' ? MappingStrategy.entryPriority : MappingStrategy.cluePriority;

    solver.solve(null, mappingStrategy);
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
