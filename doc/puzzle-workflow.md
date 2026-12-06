# Puzzle Workflow: Create, Verify, Record

This is the end-to-end checklist for adding a puzzle to `puzzles/` and the catalogue. It assumes
the engine rules in `doc/solver-v2-plan.md`: the legacy engine remains supported, SolverV2 is the
preferred engine for verified puzzles, and `--engine=auto` selects SolverV2 only for names in
`v2Puzzles`.

## 0. Ground rules

- Run every Dart command with a heap cap and a timeout, for example
  `timeout 120s dart --old_gen_heap_size=2048 run ...`.
- Never run two solver instances concurrently. Run the legacy and SolverV2 checks one after the
  other.
- Keep both engines working. If a constraint genuinely needs different behaviour, branch on
  `puzzle.isV2`; otherwise keep the constraint engine-agnostic.
- Validation belongs in `PuzzleConstraint.checkSolution`. The solver callback is only a
  continue/stop signal: `true` keeps searching, `false` stops after the recorded solution.
- Output records are generated, not hand-written. Never use `--trace` or `--backtrace` when
  producing `puzzles/<name>_output.txt`.

## 1. Create the puzzle definition

### 1.1 Add the puzzle file

Create `puzzles/<name>.dart` with a function that returns a `PuzzleDefinition`:

```dart
PuzzleDefinition myPuzzle() {
  // ...
  return puzzle;
}
```

Start the file with a block comment containing the puzzle title and source, the puzzle
explanation/rules, and any lessons learned from the original implementation. Do not paste the grid,
clue list or solution into the comment; those live in the definition, `setAnswers` and the output
file. Existing puzzle files are the reference for the exact style.

Pick the closest existing modelling style:

| Style | Examples |
|---|---|
| Known mapping, expressions on entries, no clues | `puzzles/borderseries.dart`, `puzzles/onesumamuse.dart` |
| Known mapping, expressions on clues | `puzzles/after_nicholas.dart`, `puzzles/abcd.dart` |
| Unknown clue-to-entry mapping | `puzzles/splits.dart`, `puzzles/allsquare.dart` |
| Custom `PuzzleConstraint` | `puzzles/thirty.dart`, `puzzles/couples_differences.dart` |
| Multiple grids | `puzzles/thirty.dart`, `puzzles/die_another_day.dart` |
| Custom grid type | `puzzles/snakes_and_ladders.dart` |

### 1.2 Build the grid

Use `PuzzleDefinition.fromString` for grid-based puzzles. The grid string uses the same ASCII
conventions as the existing puzzle files:

- `:` between cells continues an across entry.
- `::` in a separator row continues a down entry.
- `--` walls off an entry.
- A numeric cell label such as `1` creates entry `A1` or `D1` and the matching clue id `1A` or `1D`.
- A letter cell label can create an entry whose id comes from the letter; this is used by puzzles
  with an unknown mapping or by puzzles that attach constraints directly to entries.

Important: if `entries` is omitted from `PuzzleDefinition.fromString`, grid-discovered entries keep
their default clue ids, which gives a known mapping. If `entries` is supplied (even `{}`), every
grid entry not listed in the map is added with `clueId: null`. That is how an unknown-mapping puzzle
avoids a default link. Supply explicit entries when an entry needs its own constraints. For a known
mapping with explicit entries, set `clueId` on each entry (for example `clueId: '1A'`), or attach the
rules directly to the entry and leave `clues` empty, as `borderseries` and `onesumamuse` do.

After registering the puzzle in the catalogue (section 1.6), run the CLI with `--diagnostics` to
check the parsed grid, entry lengths, clue domains and any modelling gaps:

```sh
timeout 120s dart --old_gen_heap_size=2048 run bin/cross_number_v2.dart -p <name> --engine=v2 --diagnostics
```

### 1.3 Define entries, clues and variables

- `Entry` holds a cell range and optional `constraints`.
- `Clue` holds the clue constraints and an optional `length`. Use an empty constraint list for an
  unclued or unknown clue, as in `splits`.
- `Variable` holds a named domain used by expressions.
- `ExpressionConstraint` is the usual clue or entry rule. Register puzzle-specific `$functions`
  and `#generators` in the registries, following an existing puzzle that uses the same feature.
- Use `OrderingConstraint`, `DistinctConstraint`, `Statement` and other model features when the
  puzzle rules call for them.
- Set `mappingIsKnown: false` when the clue-to-entry mapping must be discovered. Set
  `mappingFunction` when a clue value has to be transformed before it can be compared with an
  entry.
- Give every clue a `length` when the mapping is unknown; the mapping search uses it to reject
  incompatible entries.

### 1.4 Add custom rules only when propagation needs them

A custom rule is a subclass of `PuzzleConstraint` or `PuzzleConstraintBase`:

- `scope` lists the expressables the rule reads. Return `null` only for a genuinely global rule.
- `initialise` runs once before the first propagation pass. Use it to set up derived domains.
- `propagate` must only narrow domains and must return `(consistent, updated)`.
- `checkSolution` is the leaf/final validation. Put every validity rule here, including rules that
  are too expensive to propagate.
- `enforceDistinct` and `onBacktrackingStart` are available for special cases.

If the two engines need different propagation, guard the new branch with `if (puzzle.isV2)` and
leave the legacy branch unchanged. `BorderSeriesConstraint` in `puzzles/borderseries.dart` is the
reference example.

### 1.5 Store published answers

Add a `setAnswers(puzzle)` function when the answer is known:

```dart
void setAnswers(PuzzleDefinition puzzle) {
  puzzle.entries['A1']!.answer = 114;
  // ...
}
```

`answer` is a diagnostic value: the solver does not read it, but it checks that a narrowed domain
still contains the published answer, and tests use it as the reference solution. Set answers on
whichever objects the source publishes them for. For an unknown mapping, that is often the entries
after placement, and sometimes the clues as well.

When the answer is known, as it will be when the puzzle is first created, set the answer for all
entries and perhaps clues to null, so the user can easily update the answers when known.

### 1.6 Register the puzzle in the catalogue

In `tool/puzzle_catalogue.dart`:

1. Import the new puzzle file.
2. Add `'<name>': <puzzleFunction>,` to `puzzleMap`.
3. Do **not** add the name to `v2Puzzles` yet. Auto-routing stays on legacy until both engines and
   the tests have been verified.

Optionally add a note for the benchmark table in `tool/benchmark_engines.dart`:

```dart
const _notes = <String, String>{
  // ...
  '<name>': 'Short description of the puzzle and its engine features.',
};
```

The CLI can now load the puzzle with `-p <name>`.

## 2. Verify with both engines

### 2.1 Run each engine explicitly

Run the legacy engine first, then SolverV2:

```sh
timeout 120s dart --old_gen_heap_size=2048 run bin/cross_number_v2.dart -p <name> --engine=legacy
timeout 120s dart --old_gen_heap_size=2048 run bin/cross_number_v2.dart -p <name> --engine=v2
```

What to check:

- The process exits with status 0.
- The legacy output shows `Engine: legacy`, a grid, and every entry with a single value, followed
  by `Solve time`.
- The SolverV2 output shows `Engine: v2`, `Engine: SolverV2`, `Consistent: true`,
  `Solved: true`, a `Solution:` line, a grid filled with digits, and every entry and clue with a
  single value. Unknown-mapping puzzles also print a `Clue mapping:` line.
- Both engines produce the same values. For a puzzle with multiple solutions, compare the first
  solution consistently and record that choice in the test.

If a run is inconsistent or unsolved, fix the definition or constraint; do not record its output.

### 2.2 When legacy is impractical

Some catalogue puzzles take the legacy engine longer than two minutes. `tool/benchmark_engines.dart`
reports those as `> 2 min`. In that case:

- Do not claim legacy parity from a timed-out run.
- Verify SolverV2 against the published answers stored in the puzzle file, if available.
- Record `> 2 min` in the results table and explain the limitation in the notes.

A new puzzle should normally be made to solve in legacy as well. If it cannot, treat the timeout as
a known limitation rather than silently dropping legacy support.

### 2.3 Add automated tests

Put the permanent test in `test/`, not in a scratch script. Use the existing patterns:

- **Known mapping with legacy parity:** add a case to
  `test/solver_v2/known_mapping_parity_test.dart`.
- **Unknown mapping with legacy parity:** add a case to
  `test/solver_v2/unknown_mapping_parity_test.dart`.
- **Published answers only:** add a case to `test/solver_v2/expected_answers_test.dart`.
- **Unique or multiple solutions:** use `SolveOptions(stopAfterFirstSolution: false)` in SolverV2
  and assert `searchComplete` and the number of solutions. For legacy, use a callback that returns
  `true` and check `statistics.solutionsFound`.
- **Custom rule or grid behaviour:** add a focused `test/<name>_test.dart`, or extend the existing
  puzzle-specific test.

Assert the actual entry and clue values, not just `solved`. For a unique puzzle, assert there is
exactly one solution. For a multiple-solution puzzle, assert the expected count and the first
solution.

Run the focused test, then format and analyze:

```sh
timeout 300s dart --old_gen_heap_size=2048 test test/solver_v2/known_mapping_parity_test.dart
dart format <changed files>
dart analyze
```

### 2.4 Enable auto-routing

Only after the engine checks and the tests pass, add the name to `v2Puzzles` in
`tool/puzzle_catalogue.dart`. Legacy parity is required where practical; if legacy exceeds the
two-minute cap, record that limitation and verify V2 against the published answers. Then check that
auto now selects SolverV2:

```sh
timeout 120s dart --old_gen_heap_size=2048 run bin/cross_number_v2.dart -p <name>
```

The engine line should read `Engine: v2`. If the puzzle intentionally needs legacy, leave it out of
`v2Puzzles` and note why.

## 3. Create the output record

Generate the output with SolverV2 and no tracing:

```sh
timeout 120s dart --old_gen_heap_size=2048 run bin/cross_number_v2.dart -p <name> --engine=v2 \
  > puzzles/<name>_output.txt 2>&1
```

Use the catalogue name exactly for the filename. Keep the whole run output, including setup
diagnostics, but do not include solver traces.

Verify the file before committing:

- It contains `Solved: true` and a `Solution:` line.
- The grid contains the solution digits, not a blank grid.
- Every entry and clue shows a single value.
- If the solution carries a clue-to-entry mapping, it prints a `Clue mapping:` line; check it
  against the expected mapping.
- There are no `--trace`/`--backtrace` records (for example `Backtracking:` or `Trying ...`).

If the grid is blank or entries still show “N values”, the solution was not applied to the model.
Fix the display path (the CLI calls `SolverSolution.applyToPuzzle`) rather than editing the file by
hand.

The CLI stops after the first solution by default. If the puzzle has multiple solutions, the output
records the first one; note that in the results table and in the test.

The legacy CLI also prints solved entries, but it does not print the `Solution:` summary. Prefer
the SolverV2 record for `puzzles/<name>_output.txt`. If a legacy record is explicitly wanted, put it
in a separate file and say which engine produced it.

## 4. Add the puzzle to `doc/puzzle-results.md`

Run the two-engine benchmark for the puzzle:

```sh
timeout 300s dart --old_gen_heap_size=2048 run tool/benchmark_engines.dart <name>
```

Copy the printed Markdown row into the `Two-engine runtime table` in `doc/puzzle-results.md`,
near its alphabetical neighbours. Use the same formatting as the existing rows:

- Milliseconds below one second, otherwise seconds with one decimal place.
- `> 2 min` when the engine timed out.
- A short note covering known/unknown mapping, custom rules, unique/multiple solutions, and any
  engine-specific feature that matters.

If the puzzle demonstrates a new or important property, add a bullet under
“Puzzle properties that drive the difference” and mention the engine difference.

Keep `tool/benchmark_engines.dart`’s `_notes` map in sync with the table, so regenerating the table
does not lose the note.

`doc/puzzle-results.md` records runtimes and properties. The full solution stays in
`puzzles/<name>_output.txt`. If the puzzle required new engine features or changed migration
status, also update `doc/solver-v2-plan.md`.

## 5. Final verification and commit

Run the checks from smallest to largest. A definition-only port does not need the full puzzle
regression suite; run it only when engine, model, parser, evaluator or shared constraint code
changed.

```sh
dart format <changed Dart files>
dart analyze
timeout 300s dart --old_gen_heap_size=2048 test <focused test files>

# Only when shared code changed:
timeout 900s dart --old_gen_heap_size=2048 test
```

Check the working tree before committing:

```sh
git status --short
git diff --stat
```

Remove temporary probe scripts and scratch files. Do not commit files under `/tmp/opencode`, and do
not leave a `bin/_probe_*` script behind.

Commit the definition, catalogue changes, tests, `puzzles/<name>_output.txt`, and the
`doc/puzzle-results.md` row together. Use a descriptive message and include the final test count,
for example `Full suite: 213 passed, 4 skipped.`

## Quick checklist

- [ ] `puzzles/<name>.dart` defines the grid, entries, clues, variables and custom rules.
- [ ] Published answers are set with `setAnswers` where available.
- [ ] `tool/puzzle_catalogue.dart` imports the puzzle and adds it to `puzzleMap`.
- [ ] The legacy engine solves the puzzle and prints single-valued entries.
- [ ] SolverV2 solves the puzzle, returns `Solved: true`, and matches the legacy/published values.
- [ ] A permanent test covers legacy parity, published answers, or the custom rule.
- [ ] The puzzle is added to `v2Puzzles` only after the engine checks (legacy where practical) and
  tests pass.
- [ ] `puzzles/<name>_output.txt` contains the SolverV2 output with a solution and no trace.
- [ ] The runtime row is added to `doc/puzzle-results.md` and the benchmark notes are in sync.
- [ ] `dart format`, `dart analyze` and the focused tests pass. Run the full suite only when shared
  engine/model code changed.
- [ ] Temporary scripts are removed and the commit contains all of the above.
