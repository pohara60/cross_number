import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crossnumber/src/models/snakes_and_ladders_grid.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';

import 'puzzle_catalogue.dart';

/// Runs every catalogue puzzle with both engines and prints a Markdown table.
///
/// Each run happens in its own isolate, one at a time. A run that does not
/// finish within [runTimeout] is killed and reported as `> 2 min`.
Future<void> main(List<String> arguments) async {
  final names = arguments.isEmpty ? puzzleMap.keys.toList() : arguments;
  stdout.writeln('| Puzzle | Legacy | SolverV2 | Notes |');
  stdout.writeln('|---|---|---|---|');
  for (final name in names) {
    if (!puzzleMap.containsKey(name)) {
      stdout.writeln('| $name | - | - | unknown puzzle |');
      continue;
    }
    final legacy = await _run(name, 'legacy');
    final v2 = await _run(name, 'v2');
    stdout.writeln('| $name | ${_format(legacy)} | ${_format(v2)} | ${_notes[name] ?? ''} |');
    stdout.flush();
  }
}

const runTimeout = Duration(minutes: 2);

class _RunResult {
  final int elapsedMs;
  final bool solved;
  final int solutions;
  final String? error;
  final bool timedOut;

  const _RunResult({
    required this.elapsedMs,
    required this.solved,
    required this.solutions,
    this.error,
  }) : timedOut = false;

  const _RunResult.timeout()
      : elapsedMs = 0,
        solved = false,
        solutions = 0,
        error = null,
        timedOut = true;
}

Future<_RunResult?> _run(String name, String engine) async {
  final port = ReceivePort();
  final isolate = await Isolate.spawn(_worker, [port.sendPort, name, engine]);
  try {
    final message = await port.first.timeout(runTimeout, onTimeout: () => null);
    if (message == null) {
      isolate.kill(priority: Isolate.immediate);
      return const _RunResult.timeout();
    }
    final values = message as List<Object?>;
    return _RunResult(
      elapsedMs: values[0] as int,
      solved: values[1] as bool,
      solutions: values[2] as int,
      error: values.length > 3 ? values[3] as String? : null,
    );
  } finally {
    port.close();
  }
}

void _worker(List<Object?> arguments) {
  final send = arguments[0] as SendPort;
  final name = arguments[1] as String;
  final engine = arguments[2] as String;
  runZoned(
    () {
      final puzzle = puzzleMap[name]!();
      if (name == 'snakes_and_ladders') {
        final grid = puzzle.grids['main']! as SnakesAndLaddersGrid;
        grid.populate(puzzle.entries);
        grid.getWinningRolls();
      }
      final watch = Stopwatch()..start();
      try {
        if (engine == 'legacy') {
          var solutions = 0;
          Solver(puzzle).solve(() {
            solutions++;
            return false;
          });
          watch.stop();
          send.send([watch.elapsedMilliseconds, solutions > 0 || puzzle.isSolutionValid(), solutions]);
        } else {
          final result = SolverV2(puzzle).solve();
          watch.stop();
          send.send([watch.elapsedMilliseconds, result.solved, result.solutions.length, result.reason]);
        }
      } catch (error) {
        watch.stop();
        send.send([watch.elapsedMilliseconds, false, 0, error.toString()]);
      }
    },
    zoneSpecification: ZoneSpecification(print: (_, __, ___, ____) {}),
  );
}

String _format(_RunResult? result) {
  if (result == null || result.timedOut) return '> 2 min';
  if (result.error != null) return 'error';
  final seconds = result.elapsedMs / 1000;
  final time = seconds < 1 ? '${result.elapsedMs} ms' : '${seconds.toStringAsFixed(1)} s';
  if (!result.solved) return '$time (no solution)';
  return time;
}

const _notes = <String, String>{
  'abcd': 'Clue expressions and variables.',
  'abcde': 'Five ordered prime variables; expression entries.',
  'absurd': 'Eleven prime variables; difference-of-squares entries.',
  'after_nicholas': 'Known mapping; expression propagation.',
  'all_change': 'Known mapping; many entries.',
  'allsquare': 'Unknown mapping; 30 clues for 28 entries.',
  'ascending_selfies': 'Unknown mapping; clue labels are grid entry numbers; L/P message tie-break.',
  'asp': 'Known mapping; expression propagation.',
  'borderseries': 'Four-term square sum; arithmetic sequence; two unclued entries.',
  'columns': 'Multiple solutions; v2 matches the published grid.',
  'containing_pi': 'Known mapping; search after propagation.',
  'couples_differences': 'Reverse pairs, 4-digit subtraction and conjunctions.',
  'cubesandwich': 'Cubes, triangulars and a reverse sum.',
  'dicenets2': 'Digits 1-6; dice-net generators and expression entries.',
  'die_another_day': 'Three grids; dice-face table propagation.',
  'elementary_number_theory': 'Fifteen statement filters on 5-digit entries.',
  'increasing_prime': 'Known mapping; search after propagation.',
  'increasingfibonnaci': 'Ordered clues; products of Fibonacci triples.',
  'letters': 'Nine distinct letter values; expression entries.',
  'mathematical_inspiration': 'Known mapping; expression propagation.',
  'nren_n': 'Eight-prime letter values; entry is answer +/- reverse; \$nren monadic.',
  'numeriitaliano': 'Thirteen letter values; arithmetic and square-root terms.',
  'onesumamuse': 'Clue reverse pairs enforced; unique solution.',
  'powerplay': 'Squares, triangulars and a power expression.',
  'primania': 'Unknown mapping; 16 clues over 25 entries.',
  'puzzle2': 'Multiple valid solutions.',
  'puzzle3': 'Known mapping; expression propagation.',
  'relationship': 'Known mapping; many entries.',
  'simple_puzzle': 'Small; solved by propagation.',
  'snakes_and_ladders': 'Custom grid; known mapping.',
  'splits': 'Single-letter clue ids; MRV in both engines.',
  'sum_squares': 'Unknown mapping; single-value clues.',
  'summingsquares': 'Known mapping; expression propagation.',
  'tetrahedral_die': 'Unknown mapping; 20 lettered clues for 20 entries; K derived from a 4-digit entry.',
  'thirty': 'Two grids; fifteen-pair custom constraint.',
  'three_grids': 'Three grids; positional square/triangular/prime table constraint.',
  'threes': 'Many valid solutions (7480).',
  'transformation': 'Cubic letter values and arithmetic entries.',
  'triples': 'Known mapping; many entries.',
  'twosquares': 'Known mapping; custom distinct constraint.',
  'what_a_year': 'No clues; every entry is a square with a square digit sum; solved by propagation.',
  'wheels': 'Many variables and arithmetic constraints.',
  'yet_another_sudoku': 'Sudoku constraints.',
  'yin_yang': 'Known mapping; global parity-connectivity leaf rule; unique solution.',
};
