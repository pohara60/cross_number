import 'package:test/test.dart';

import 'solver_v2/fixtures/grid_fixture.dart';

void main() {
  group('grid intersection validation', () {
    test('detects a mismatched shared digit at a solved leaf', () {
      final puzzle = gridFixture();
      for (final grid in puzzle.grids.values) {
        grid.populate(puzzle.entries);
      }

      // A1=57 and D1=53 share the leading digit 5.
      puzzle.entries['A1']!.possibleValues = {57};
      puzzle.entries['D1']!.possibleValues = {53};
      expect(puzzle.areGridIntersectionsConsistent(), isTrue);
      expect(puzzle.isSolutionValid(), isTrue);

      // A1=57 and D1=43 disagree at the top-left cell.
      puzzle.entries['D1']!.possibleValues = {43};
      expect(puzzle.areGridIntersectionsConsistent(), isFalse);
      expect(puzzle.isSolutionValid(), isFalse);
    });
  });
}
