import 'package:crossnumber/src/models/puzzle_definition.dart';

import '../puzzles/abcd.dart';
import '../puzzles/abcde.dart';
import '../puzzles/absurd.dart';
import '../puzzles/after_nicholas.dart';
import '../puzzles/all_change.dart';
import '../puzzles/allsquare.dart';
import '../puzzles/ascending_selfies.dart';
import '../puzzles/asp.dart';
import '../puzzles/borderseries.dart';
import '../puzzles/containing_pi.dart';
import '../puzzles/columns.dart';
import '../puzzles/couples_differences.dart';
import '../puzzles/cubesandwich.dart';
import '../puzzles/dicenets2.dart';
import '../puzzles/die_another_day.dart';
import '../puzzles/elementary_number_theory.dart';
import '../puzzles/increasing_prime.dart';
import '../puzzles/increasingfibonnaci.dart';
import '../puzzles/letters.dart';
import '../puzzles/mathematical_inspiration.dart';
import '../puzzles/nren_n.dart';
import '../puzzles/numeriitaliano.dart';
import '../puzzles/onesumamuse.dart';
import '../puzzles/powerplay.dart';
import '../puzzles/primania.dart';
import '../puzzles/puzzle2.dart';
import '../puzzles/puzzle3.dart';
import '../puzzles/relationship.dart';
import '../puzzles/simple_puzzle.dart';
import '../puzzles/snakes_and_ladders.dart';
import '../puzzles/splits.dart';
import '../puzzles/sum_squares.dart';
import '../puzzles/tetrahedral_die.dart';
import '../puzzles/summingsquares.dart';
import '../puzzles/thirty.dart';
import '../puzzles/three_grids.dart';
import '../puzzles/threes.dart';
import '../puzzles/transformation.dart';
import '../puzzles/triples.dart';
import '../puzzles/twosquares.dart';
import '../puzzles/what_a_year.dart';
import '../puzzles/wheels.dart';
import '../puzzles/yet_another_sudoku.dart';
import '../puzzles/yin_yang.dart';

/// Every catalogue puzzle, keyed by its CLI name.
final puzzleMap = <String, PuzzleDefinition Function()>{
  'abcd': abcd,
  'abcde': abcde,
  'absurd': absurd,
  'after_nicholas': afterNicholas,
  'all_change': allChange,
  'allsquare': allsquare,
  'ascending_selfies': ascendingSelfies,
  'asp': asp,
  'borderseries': borderseries,
  'columns': columns,
  'containing_pi': containingPi,
  'couples_differences': couplesDifferences,
  'cubesandwich': cubesandwich,
  'dicenets2': dicenets2,
  'die_another_day': dieAnotherDay,
  'elementary_number_theory': elementaryNumberTheory,
  'increasing_prime': increasingPrimes,
  'increasingfibonnaci': increasingFibonacci,
  'letters': letters,
  'mathematical_inspiration': mathematicalInspiration,
  'nren_n': nrenN,
  'numeriitaliano': numeriItaliano,
  'onesumamuse': onesumamuse,
  'powerplay': powerplay,
  'primania': primania,
  'puzzle2': puzzle2,
  'puzzle3': puzzle3,
  'relationship': relationship,
  'simple_puzzle': simplePuzzle,
  'snakes_and_ladders': snakesAndLadders,
  'splits': splits,
  'sum_squares': sumsquares,
  'summingsquares': summingsquares,
  'tetrahedral_die': tetrahedralDie,
  'thirty': thirty,
  'three_grids': threeGrids,
  'threes': threes,
  'transformation': transformation,
  'triples': triples,
  'twosquares': twosquares,
  'what_a_year': whatAYear,
  'wheels': wheels,
  'yet_another_sudoku': yetAnotherSudoku,
  'yin_yang': yinYang,
};

/// Puzzles that are known to solve with the features implemented in SolverV2.
///
/// A puzzle is only added after the engine features it uses have stage tests
/// and the puzzle has a parity test against the legacy solver or its published
/// answers.
const v2Puzzles = <String>{
  'simple_puzzle',
  'abcd',
  'abcde',
  'absurd',
  'after_nicholas',
  'all_change',
  'allsquare',
  'ascending_selfies',
  'asp',
  'borderseries',
  'columns',
  'containing_pi',
  'couples_differences',
  'cubesandwich',
  'dicenets2',
  'die_another_day',
  'elementary_number_theory',
  'increasing_prime',
  'increasingfibonnaci',
  'letters',
  'mathematical_inspiration',
  'nren_n',
  'numeriitaliano',
  'onesumamuse',
  'powerplay',
  'primania',
  'puzzle2',
  'puzzle3',
  'relationship',
  'snakes_and_ladders',
  'splits',
  'sum_squares',
  'summingsquares',
  'tetrahedral_die',
  'thirty',
  'three_grids',
  'threes',
  'transformation',
  'triples',
  'twosquares',
  'what_a_year',
  'wheels',
  'yet_another_sudoku',
  'yin_yang',
};
