import 'package:crossnumber/src/models/puzzle_diagnostics.dart';
import 'package:crossnumber/src/solver.dart';
import 'package:test/test.dart';

import '../puzzles/triples.dart';

void main() {
  group('Triples', () {
    test('solves once the unclued entries propagate and XII is unordered', () {
      final puzzle = triples();
      final diagnostics = diagnose(puzzle);
      expect(diagnostics.isComplete, isTrue, reason: diagnostics.toString());
      expect(diagnostics.unconstrainedEntries, isEmpty);
      expect(diagnostics.placeholderConstraints, isEmpty);

      final solver = Solver(puzzle)..solve();

      expect(solver.statistics.backtrackingUsed, isFalse);
      expect(puzzle.entries['A']!.solution, 261);
      expect(puzzle.entries['D']!.solution, 834);
      expect(puzzle.entries['G']!.solution, 159);
      expect(puzzle.entries['U']!.solution, 726);
      expect(puzzle.entries['k']!.solution, 216);
      expect(puzzle.entries['m']!.solution, 945);
      expect(puzzle.entries['n']!.solution, 729);
      expect(puzzle.entries['p']!.solution, 378);
      expect(puzzle.entries['q']!.solution, 435);
      expect(puzzle.entries['r']!.solution, 861);
    });

    test('twoTriangularOneSquare accepts every assignment of the roles', () {
      // q, r and n are triangular, triangular and square in some order.
      expect(twoTriangularOneSquare([435, 861, 729]), [1]);
      expect(twoTriangularOneSquare([435, 729, 861]), [1]);
      expect(twoTriangularOneSquare([729, 435, 861]), [1]);
    });

    test('twoTriangularOneSquare rejects the wrong multiset', () {
      // No square.
      expect(twoTriangularOneSquare([435, 861, 496]), isEmpty);
      // Only one triangular number.
      expect(twoTriangularOneSquare([729, 784, 435]), isEmpty);
    });
  });
}
