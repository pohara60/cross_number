import 'package:test/test.dart';

import '../puzzles/allsquare.dart';

void main() {
  group('AllSquareConstraint', () {
    test('onBacktrackingStart tolerates unsolved bounding clues', () {
      final puzzle = allsquare();
      expect(() => AllSquareConstraint().onBacktrackingStart(puzzle),
          returnsNormally);
    });
  });
}
