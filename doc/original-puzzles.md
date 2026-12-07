# Porting the original puzzle catalogue

## Purpose

The `main` tree contains the original class-based solver and 70 puzzle directories. The
`v2-refactor` tree contains the newer `PuzzleDefinition` model, the legacy engine and
`SolverV2`. Nine original puzzles have already been ported.

This document inventories the remaining original puzzles and proposes a migration order. It does
not change the solver. Each port must follow [`puzzle-workflow.md`](puzzle-workflow.md) and, when
reading a new PDF, [`puzzle-creation.md`](puzzle-creation.md).

## Current state

- Original puzzle directories: **70**
- Already ported: **19**
  - `abcd`
  - `abcde`
  - `absurd`
  - `afternicholas` → `after_nicholas`
  - `columns`
  - `cubesandwich`
  - `dicenets2`
  - `dieanotherday` → `die_another_day`
  - `increasingprime` → `increasing_prime`
  - `increasingfibonnaci`
  - `letters`
  - `numeriitaliano`
  - `powerplay`
  - `primania`
  - `summingsquares`
  - `sumsquares` → `sum_squares`
  - `thirty`
  - `transformation`
  - `wheels`
- Not ported: **51**
- Skipped older variants: **4** (`primecuts`, `root66`, `knights`, `dicenets`)
- In scope: **47**
- Current v2 catalogue: **44** puzzles

All original puzzle directories have a `README.md`, a `README.md` solution block and a
`*_output.txt`. Those are the starting point for `setAnswers` and for parity tests. Do not copy the
old class hierarchy; translate each puzzle into a `PuzzleDefinition` plus, where needed, a
`PuzzleConstraint` or a registered function/generator.

## Porting rules

1. **One puzzle at a time.** Add `puzzles/<name>.dart`, register it in
   `tool/puzzle_catalogue.dart`, and add `_notes` in `tool/benchmark_engines.dart`.
2. **Both engines where practical.** Follow `puzzle-workflow.md`: run legacy, then `--engine=v2`,
   one at a time, with `--old_gen_heap_size=2048` and a timeout. If legacy exceeds the two-minute
   cap, verify V2 against the published answers, record `> 2 min`, and note the limitation. Do not
   add a puzzle to `v2Puzzles` until the tests pass.
3. **Use the published answers.** Put the old README/output values in `setAnswers`. For a new PDF,
   derive them from the issue notes as described in `puzzle-creation.md`.
4. **Outputs are generated.** Create `puzzles/<name>_output.txt` from a normal run, without
   `--trace` or `--backtrace`.
5. **Tests are not optional.** Add a parity/answer test under `test/` or
   `test/solver_v2/expected_answers_test.dart`. Assert entry values and the solution count, not
   just `solved`.
6. **Keep the docs in sync.** Update `doc/puzzle-results.md` and `_notes` after the benchmark.
7. **No engine change without a fixture.** If a port needs a new model or engine feature, add a
   small stage fixture/test first, then port the puzzle.
8. **Thematic answers are recorded, not necessarily solved.** Where the old puzzle only asks for a
   highlighted cell, phrase or final message, the solver's job is the grid; record the thematic
   answer in the puzzle note and test it only when it is mechanically derivable.
9. **Regression scope.** If a port does not change engine, model, parser, evaluator or shared
   constraint code, do not rerun the full puzzle regression suite. Run `dart analyze` and the
   focused puzzle tests instead. Run the full suite only when shared code changed.

## Workstreams

The missing puzzles fall into five workstreams. The workstream is a planning label, not a
commitment to a particular implementation.

### A. Direct definition

The puzzle can be expressed with the current `PuzzleDefinition`, expression engine, variables,
generators, monadics, ordering and custom constraint hooks. Most of these are expression or
variable puzzles with a standard grid.

Examples: `abcde`, `columns`, `cubesandwich`, `letters`, `transformation`, `undersix`.

### B. Transform and mapping

The clue answer is not the entry value, or a clue has more than one value. Typical cases:

- answer → entry reversal, jumble, digit deletion or digit substitution;
- a letter with different across/down values;
- a clue with a separate Value/Prime/Grid component;
- ordered clues and unknown mappings.

These need either a reusable transform layer, a directional variable, or a puzzle-specific
constraint. Do not add a general transformation language unless at least two puzzles need it.

Examples: `couplets`, `different`, `evenodder`, `primecuts2`, `root66_2`, `no21`, `sixessevens`,
`virus`.

### C. Global and table constraints

A rule applies to the whole grid or to a table of positions, not just one entry. The existing
`PuzzleConstraint`, `KnownGridDigitsConstraint` and custom `PuzzleConstraintBase` patterns are the
starting point.

Examples: `factors`, `fourseasons`, `magicarray`, `pandigitalia`, `frequency`, `twobytwo`.

### D. Custom grid or geometry

The puzzle is not a rectangular array of one-digit cells with ordinary across/down entries. It
needs a custom grid type, a tour or tiling constraint, or paired grids.

Examples: `knights2`, `primeknight`, `tetromino`, `twentyfive`, `gallivanting`.

Reuse the `SnakesAndLaddersGrid` pattern: a custom grid class plus a `PuzzleConstraint` that owns
the geometry, with a stage fixture before the puzzle port.

### E. Variant or duplicate

The directory is an older implementation of another puzzle, or a second version of the same
puzzle. Port only the chosen version unless the user wants both.

Candidates: `primecuts` vs `primecuts2`, `root66` vs `root66_2`, `knights` vs `knights2`,
`dicenets` vs `dicenets2`.

`workingback` and `workingback2` are distinct puzzles, not variants.

## Proposed batches

### Batch 1 — direct expression/variable ports

These should need little or no engine work. Start here to grow the catalogue and to expose any
small expression-language gaps.

| Old directory | Title | Notes |
|---|---|---|
| `abcde` | ABCDE | Five primes; expressions and variables. |
| `absurd` | Absurd | Primes and a difference-of-squares simplification. |
| `columns` | It's All About Columns | Expressions; thematic connection is a note, not a solve rule. |
| `combinations` | Combinations | Needs registered NCk/sum-next-primes/product-next-primes functions. |
| `cubesandwich` | Cube Sandwich | Cubes, triangulars and reverse. |
| `cyclingprimes` | Cycling Primes | Unknown mapping; cyclic-prime entry set. |
| `dicenets2` | Dice Nets 2 | Digit range 1–6; expression solver. |
| `inbetweeners` | Inbetweeners | Variables are the first ten primes; inequalities. |
| `increasingfibonnaci` | Ten Increasing Clues | Ordered clues; Fibonacci variable values. |
| `letters` | Letters | Variables 1–9; expressions. |
| `numeriitaliano` | Numeri in Italiano | Variables 1–13; square-root terms. |
| `partners` | Partners in Prime | Reverse/sum-to-prime constraints. |
| `powerplay` | Power Play | Powers and squares. |
| `prime` | Prime | Square-root expressions; thematic message is a note. |
| `transformation` | Transformation | Variables are cubes; expressions. |
| `undersix` | Everything Under Six | Digit range 1–6. |
| `almostfermat` | Almost Fermat | Cube relation; expressions with variables. |

### Batch 2 — transforms, ordering and multi-value clues

Add one reusable feature at a time, with a stage fixture, then port the puzzles that use it.

| Old directory | Title | Main gap |
|---|---|---|
| `evenodder` | EvenOdder | A letter has different even/odd values in across and down clues. |
| `twoprimes` | PRIMES | A letter represents a pair of primes; clues choose either value. |
| `couplets` | Versed Couplets | Across/down reverse-pair clues. |
| `different` | Different | Clues are ordered by differences between entries. |
| `primecuts2` | Prime Cuts 2 | Clue Value/Prime/Grid transform; two values per clue. |
| `root66_2` | Root 66 | Clue answer is a BCEF value or a G value; entry is the other. |
| `no21` | No 21 | Seven cells contain two digits; ordered clues; post-processing. |
| `opposingdigitsum` | Add Opposing Digit Sum | Entry = answer + digit sum of the opposite entry. |
| `sixessevens` | At Sixes and Sevens | Answers containing 6 or 7 are jumbled. |
| `virus` | KV Virus | Key/viral digit substitution. |
| `decisions` | Decisions | One answer per row/column is reversed. |
| `distancing` | Dice Nets (distancing) | Dice-net digit set and manual clue rules. |
| `anagrams` | Anagrams | Initial grid plus anagram counterparts. |
| `workingback` | Working Back | Thematic 4-digit numbers are transformed into entries. |
| `workingback2` | Working Back II | Same family as `workingback`, distinct clues. |
| `triangularpairs` | Symmetric Triangular Pairs | Symmetric pairs; orientation choice. |

Potential reusable features:

- **Directional value**: a variable or expressable with separate across/down domains.
- **Entry transform**: a `mappingFunction`-style hook for reverse/jumble/digit-delete/substitute
  when the transform is one-to-one; otherwise a puzzle-specific constraint.
- **Ordered mapping**: confirm that the existing `OrderingConstraint`/mapping search covers the
  “clues in ascending answer order” pattern before adding anything new.
- **Multi-digit cell**: only `no21` needs it. Treat as a model extension with its own fixture, not
  as part of the general transform layer.

### Batch 3 — global and table constraints

| Old directory | Title | Main gap |
|---|---|---|
| `chessboard` | Chessboard Challenge | Digits cannot appear in both shaded and unshaded squares. |
| `sevenrules` | 7 Rules | Every entry has digit sum divisible by 7. |
| `factors` | Factored Greatest Common Factors | Two grids; GCF of crossing entries; prime factor labels. |
| `fourseasons` | Four Seasons | HCF of crossing entries depends on the quadrant. |
| `magicarray` | 5 x 5 Magic Array | Global magic-property check on the completed grid. |
| `needlematch` | A Needle Match | Golf-scorecard reading of digits; match result. |
| `pandigitalia` | Pandigitalia | Six pandigital sets with symmetric 2/4-digit pairing. |
| `pandigitals` | Perplexing Pandigitals | S/T/P variable group and table of five clues. |
| `taketwoorthree` | Take Two or Three | Thematic triples and triangular-root equations. |
| `eraser` | 5 x 5 | Erase cells so row/column digit sums match letters. |
| `instruction` | Instruction | Ambiguous clue readings resolved by a thematic phrase. |
| `particular` | A Particular Takeaway | Two missing clues and a thematic title. |
| `excuses` | Excuses, Excuses | Error-value letters around the perimeter. |
| `justthejob` | Just The Job | Letter/digit equivalences and a thematic replacement. |
| `knowyouronion` | Know Your Onion | Clue first element is a patterned XYZXY number. |
| `frequency` | Frequency | Even/odd digits have distinct frequencies. |
| `twobytwo` | 2 x 2 = 3 | 3-digit entries are products of 2-digit entries. |
| `squarestriangles` | Squares and Triangles | Across squares, down triangulars, root properties. |
| `sequences` | Sequences | Three sequences with a shared rule; custom variable sets. |

Most of these should be `PuzzleConstraint`s. `checkSolution` carries the full rule; add
`propagate` only when the rule can prune cheaply (see `puzzle-workflow.md` section 1.4).

### Batch 4 — custom grid and geometry

| Old directory | Title | Main gap |
|---|---|---|
| `gallivanting` | Knights Go Gallivanting Again | Six knight tours filling the grid. |
| `knights2` | Knights Still on the Move | Knight-tour geometry. |
| `primeknight` | The Prime Knight | Knight's tour concatenated into 2-digit primes. |
| `tetromino` | Tetromino Tiling | Seven one-sided tetrominoes plus two holes. |
| `twentyfive` | Twentyfive | Two grids paired by 25 (even, odd) digit pairs. |

These need a custom grid or a constraint that owns a move graph. Add a fixture for the geometry
before writing the puzzle definition.

### Batch 5 — skipped variants

These directories are older implementations of puzzles already covered by a newer variant. They
are out of scope; port the newer variant only.

| Old directory | Relationship | Decision |
|---|---|---|
| `primecuts` | Earlier `primecuts2` | Skip; port `primecuts2`. |
| `root66` | Earlier `root66_2` | Skip; port `root66_2`. |
| `knights` | Earlier `knights2` | Skip; port `knights2`. |
| `dicenets` | Earlier `dicenets2` | Skip; port `dicenets2`. |

`workingback` and `workingback2` are separate puzzles and both are in Batch 2.

### Progress

Batch 1 is partially complete:

- Ported: `abcde`, `absurd`, `columns`, `cubesandwich`, `dicenets2`,
  `increasingfibonnaci`, `letters`, `numeriitaliano`, `powerplay`, `transformation`.
- Remaining in Batch 1: `combinations`, `cyclingprimes`, `inbetweeners`, `almostfermat`,
  `partners`, `prime`, `undersix`.
- Engine fix: expression evaluation can now opt in to the declared entry/clue
  length when `possibleValues` is null, so six- and seven-digit results are not
  truncated by the old 1..99999 fallback. This fixed `transformation`.
- Evaluator regression fixed: ordinary plus/minus evaluation keeps the historical
  small-clue range, while opaque left operands (generators/monadics) still use
  result-range inversion. This restored `increasing_primes` from a hang to about
  7 seconds.
- Still needs propagation work: `prime`, `inbetweeners`, `undersix`.
- `dicenets2` uses distinct primes for `#product3primes`; allowing repeated
  primes produced a second solution with D3 = 12.
- `prime` is blocked by the square-root equality propagation: A1 reaches an
  empty domain instead of admitting the published 30313.
- `undersix` is blocked by the A/a label parsing/intersection: the down entry
  `a` empties before its 3-digit domain can be used.
- Regression status: full suite passes with 249 tests and 4 skipped.

## Suggested milestones

### Milestone 1 — catalogue growth

Complete Batch 1. This gives 17 new verified puzzles and exercises the expression, variable,
generator, monadic and unknown-mapping features. No engine change is expected except for
`combinations` functions and any small gap found by a direct port.

### Milestone 2 — transforms and mapping

Complete Batch 2. Add only the reusable features that at least two puzzles need. Keep
puzzle-specific transforms in the puzzle file until a second use appears.

### Milestone 3 — global rules

Complete Batch 3. Prefer `checkSolution`-only constraints; add propagation only where a benchmark
shows it is necessary. Keep the two-engine benchmark table updated after each sub-batch.

### Milestone 4 — custom geometry

Complete Batch 4. Each custom grid gets a fixture and a focused geometry test before the puzzle
definition. Reuse the `SnakesAndLaddersGrid` pattern.

### Milestone 5 — polish and final catalogue run

The older variants are decided and skipped. Run the two-engine benchmark over the whole catalogue,
refresh `doc/puzzle-results.md`, and update `_notes` for every new row.

## Definition of done for one port

1. `puzzles/<name>.dart` exists with a source header, rules, grid, clues and `setAnswers`.
2. The puzzle is in `tool/puzzle_catalogue.dart`.
3. `--engine=v2` solves, and legacy also solves where practical. If legacy exceeds the two-minute
   cap, record the limitation and verify V2 against the published answers.
4. `puzzles/<name>_output.txt` is generated without tracing.
5. A focused test asserts the published entry values and the expected solution count.
6. The puzzle is added to `v2Puzzles` only after the test passes.
7. `doc/puzzle-results.md` and `_notes` are updated.
8. `dart analyze` and the focused test pass. Run the full suite only if engine, model, parser,
   evaluator or shared constraint code changed.

## Risks

- **Old manual solvers are not a specification.** The README and published output are the source
  of truth; old solve methods sometimes contain post-processing or puzzle-specific shortcuts.
- **Two values per clue is a real model gap.** `evenodder`, `twoprimes`, `primecuts2` and
  `root66_2` should not be forced into a single-value variable. Decide whether to add a
  directional variable or model two variables plus a link constraint.
- **Multi-digit cells are a model gap.** `no21` is the only clear case. Defer it until Batch 2 is
  otherwise complete.
- **Custom grids are expansive.** `knights`, `tetromino` and `twentyfive` can each become a
  mini-project. Keep them behind a fixture and do not let them block simple catalogue growth.
- **Thematic answers are easy to confuse with solve rules.** Many old puzzles print a message,
  highlighted cell or phrase after solving. Record it; do not add propagation for it.
- **Legacy performance.** Some old puzzles may exceed the two-minute legacy cap. Follow
  `puzzle-workflow.md` section 2.2: verify V2, record `> 2 min`, and note the limitation.

## Decisions

1. **Duplicate variants.** Port the newer implementation only. Skip `primecuts`, `root66`,
   `knights` and `dicenets`.
2. **Dice-net puzzles.** In scope: `dicenets2`, `distancing` and `frequency`.
3. **Legacy parity.** Require both engines where practical. If legacy exceeds the two-minute cap,
   verify V2 against the published answers and record the limitation.
4. **Post-processing.** Solve and verify the completed grid. Record the thematic answer in the
   puzzle note; add a derived-answer check only when it is cheap and mechanically defined.
5. **Naming.** Keep the old CLI names (`primecuts2`, `root66_2`, `evenodder`, `twoprimes`) so
   parity and old output files are easy to match.
6. **Priority.** Use the batch order above.

Note: the most time-consuming part of puzzle implementation is regression tests. Unless an existing
engine feature has been changed, it is not necessary to run the old puzzle regression suite. Use
`dart analyze` and the focused puzzle tests for definition-only ports.