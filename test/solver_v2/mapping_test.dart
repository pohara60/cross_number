import 'package:crossnumber/src/solver_v2/mapping.dart';
import 'package:crossnumber/src/solver_v2/solver_v2.dart';
import 'package:test/test.dart';

import 'fixtures/mapping_fixture.dart';

void main() {
  group('SolverV2 mapping fixture', () {
    test('discovers the unique clue-to-entry mapping', () {
      final puzzle = mappingFixture();
      final result = SolverV2(puzzle).solve();

      expect(result.consistent, isTrue, reason: result.reason);
      expect(result.solved, isTrue, reason: result.reason);
      expect(result.mappingUsed, isTrue);
      expect(result.solutions, hasLength(1));

      final solution = result.solutions.single;
      expect(solution.clueEntries, {
        'p': 'A1',
        'q': 'A2',
        'r': 'D1',
        's': 'D2',
      });
      expect(solution.values['A1'], 12);
      expect(solution.values['A2'], 34);
      expect(solution.values['D1'], 13);
      expect(solution.values['D2'], 24);

      expect(result.statistics.mappingBacktrackingUsed, isTrue);
      expect(result.statistics.mappingBacktrackingNodes, greaterThan(0));
      expect(result.statistics.mappingSolutionsFound, 1);
    });

    test('applies the puzzle mapping function', () {
      final puzzle = mappingFixture(mappingFunction: true);
      final result = SolverV2(puzzle).solve();

      expect(result.solved, isTrue, reason: result.reason);
      final solution = result.solutions.single;
      // The clues keep their own values; the entries see the mapped values.
      expect(puzzle.clues['p']!.possibleValues, {12});
      expect(solution.values['A1'], 24);
      expect(solution.values['A2'], 68);
      expect(solution.values['D1'], 26);
      expect(solution.values['D2'], 48);
      expect(solution.clueEntries['p'], 'A1');
    });

    test('entry priority leaves surplus clues unmapped', () {
      // Two clues but a single entry. The mapping search must be allowed to
      // leave one clue unmapped rather than requiring a perfect matching.
      final puzzle = mappingFixture(entryCount: 1);
      final result = SolverV2(puzzle).solve();

      expect(result.solved, isTrue, reason: result.reason);
      expect(result.solutions, hasLength(1));
      final solution = result.solutions.single;
      expect(solution.clueEntries, {'p': 'A1'});
      expect(solution.values['A1'], 12);
    });

    test('counting mode enumerates both ambiguous mappings', () {
      var callbacks = 0;
      final puzzle = ambiguousMappingFixture();
      final result = SolverV2(
        puzzle,
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve(() {
        callbacks++;
        return true;
      });

      expect(result.solved, isTrue, reason: result.reason);
      expect(result.searchComplete, isTrue);
      expect(result.solutions, hasLength(2));
      expect(callbacks, 2);
      expect(result.statistics.mappingSolutionsFound, 2);

      final mappings = {
        for (final solution in result.solutions) (solution.clueEntries['p'], solution.clueEntries['q']),
      };
      expect(mappings, {('A1', 'A2'), ('A2', 'A1')});
    });

    test('callback can stop mapping before the first solution', () {
      var callbacks = 0;
      final result = SolverV2(
        ambiguousMappingFixture(),
        options: const SolveOptions(stopAfterFirstSolution: false),
      ).solve(() {
        callbacks++;
        return false;
      });

      expect(callbacks, 1);
      expect(result.solutions, hasLength(1));
      expect(result.searchComplete, isFalse);
    });

    test('mapping search restores the trail after exploring branches', () {
      final puzzle = ambiguousMappingFixture();
      final solver = SolverV2(puzzle);
      final problem = solver.initialise();
      problem.propagate();

      final mark = problem.domains.trail.mark;
      final outcome = MappingSolver(
        problem,
        stopAfterFirst: false,
      ).solve();

      expect(outcome.solutions, hasLength(2));
      expect(problem.domains.trail.mark, mark);
      expect(puzzle.clues['p']!.entry, isNull);
      expect(puzzle.clues['q']!.entry, isNull);
      expect(puzzle.entries['A1']!.clueId, isNull);
      expect(puzzle.entries['A2']!.clueId, isNull);
    });

    test('clue priority also solves the unique mapping', () {
      final puzzle = mappingFixture();
      final solver = SolverV2(puzzle);
      final problem = solver.initialise();
      problem.propagate();

      final outcome = MappingSolver(
        problem,
        strategy: MappingStrategy.cluePriority,
      ).solve();

      expect(outcome.consistent, isTrue);
      expect(outcome.solutions, hasLength(1));
      expect(outcome.solutions.single.clueEntries, {
        'p': 'A1',
        'q': 'A2',
        'r': 'D1',
        's': 'D2',
      });
    });

    test('node cap stops the search and reports the limit', () {
      final puzzle = ambiguousMappingFixture();
      final solver = SolverV2(puzzle);
      final problem = solver.initialise();
      problem.propagate();

      final outcome = MappingSolver(
        problem,
        stopAfterFirst: false,
        maxNodes: 1,
      ).solve();

      expect(outcome.nodeLimitReached, isTrue);
      expect(outcome.complete, isFalse);
    });
  });
}
