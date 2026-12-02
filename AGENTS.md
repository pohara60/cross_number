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
