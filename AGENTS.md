# Project Instructions

- When creating, solving, verifying or documenting a puzzle, follow `doc/puzzle-workflow.md`.
- When reading a puzzle from a PDF, follow `doc/puzzle-creation.md`: use
  `tool/pdf_grid.py` for the grid, check the inferred numbering against the printed clue
  numbers, and treat `X see Y` as "X is unclued but clue Y refers to it".
- The published solution for issue N is in issue N+1, with hints for issue N in issue N
  itself. Use those notes to fill `setAnswers` and check the clue interpretation.
- Keep `doc/puzzle-results.md` and the `_notes` map in `tool/benchmark_engines.dart` in sync.
- Run Dart with `--old_gen_heap_size=2048` and a timeout; never run more than one solver instance
  concurrently.
- After creating or solving a new puzzle, be sure to update the documentation files above with any
  new things you learned, to help with the next puzzle.
- If a new puzzle implementation makes no solver or engine changes, there is no need to run the
  full test suite. Run `dart analyze` and the focused puzzle tests instead.
- Keep `Expressable.checkAnswer` enabled during propagation and final solving. A propagated
  domain that excludes the published answer is a model, clue or answer bug, not a reason to
  suppress the check. Disable `checkAnswer` only while backtracking is trying candidate values
  that may be invalid.
