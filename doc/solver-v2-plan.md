# SolverV2 plan

## 1. Decision

Build **`SolverV2` as a new engine layer** over the existing `PuzzleDefinition` model. Keep the
current `Solver` as the **legacy engine and fallback** until the new engine has parity.

This is a `solver_v2` in the sense that the search and propagation engine is new. It is **not** a
new model, parser, evaluator or grid implementation. The new engine consumes the existing
`PuzzleDefinition`, `Expressable`, `Entry`, `Clue`, `Variable`, `Grid`, `Cell`, `Evaluator`,
`Parser`, `ExpressionInverter`, registries, `PuzzleConstraint`, `OrderingConstraint`,
`DistinctConstraint`, `SolverStatistics`, `PuzzleDiagnostics` and `SolverTracer`.

The migration is incremental:

- The legacy solver remains the default and keeps existing behaviour.
- The new engine is selected with `--engine=v2`.
- A puzzle is migrated to the new engine only when all features it needs are implemented.
- The legacy solver remains available as a fallback until the new engine passes the full catalogue.

## 2. Baseline

- Branch: `feature/solver-recommendations`
- Commit: `0b563d7`
- Existing tests: 134 pass, 4 skipped.
- Existing recommendations: `doc/backtracking-solver.md`.
- The new engine should start from this baseline and must not regress the existing tests.

## 3. Goals and non-goals

### Goals

- A generic, scoped constraint-propagation and backtracking engine.
- A single source of truth for domains, using the existing `Expressable` values.
- A search that can choose variables dynamically, propagate after each assignment and undo with a
  trail.
- A mapping layer for unknown clue-to-entry mappings.
- A clear old-versus-new boundary.
- Solutions and statistics returned by the solver, not printed as a side effect.
- An incremental migration path with per-stage fixtures and per-puzzle parity tests.

### Non-goals

- A second puzzle model.
- A second expression parser, evaluator or inverter.
- A second generator or digit-extraction implementation.
- A second grid/intersection model.
- A full GUI.
- Replacing the legacy solver in one step.

## 4. Architecture

### New code

Create `lib/src/solver_v2/`:

| File | Responsibility |
|---|---|
| `solver_v2.dart` | `SolverV2`, `SolveOptions`, `SolveResult`, `Solution` |
| `engine.dart` | `EngineProblem`, `DomainStore`, `ConstraintStore`, `Trail`, `Search` |
| `constraints.dart` | `ScopedConstraint`, `ExpressionPropagationConstraint`, `CellIntersectionConstraint`, `AllDifferentConstraint`, `OrderingPropagationConstraint`, `PuzzleConstraintAdapter` |
| `adapter.dart` | `PuzzleDefinitionAdapter` |
| `mapping.dart` | `ClueMapping`, `MappingSolver` |

### Reused code

- `PuzzleDefinition`, `Expressable`, `Entry`, `Clue`, `Variable`, `Grid`, `Cell`
- `Evaluator`, `Parser`, `ExpressionInverter`
- `GeneratorRegistry`, `MonadicFunctionRegistry`, `PolyadicFunctionRegistry`
- `PuzzleConstraint`, `OrderingConstraint`, `DistinctConstraint`
- `SolverStatistics`, `SolverTracer`, `PuzzleDiagnostics`

### Explicitly not duplicated

- A second `Expressable`/`Entry`/`Problem`/`Variable` model.
- A second expression parser, evaluator or inverter.
- A second generator set or digit helper.
- A second grid or intersection implementation.

## 5. Old versus new boundary

| Area | Old `Solver` | New `SolverV2` |
|---|---|---|
| Public API | `Solver(puzzle).solve()` | `SolverV2(puzzle).solve()` |
| Known mapping | `_solveKnownMapping` | `Search` + `ConstraintStore` |
| Unknown mapping | `_solveUnknownMapping`, `_solveWithBacktrackingBy*` | `MappingSolver` |
| Propagation | `_propagateConstraints` monolith | `ConstraintStore` + scoped constraints |
| Value search | `_backtrack`, `_backtrackExpressables` | MRV/degree search + trail |
| State restore | `_saveState`/`_restoreState` full copies | `Trail` undo |
| Distinctness | `_enforceDistinctValues` | `AllDifferentConstraint` |
| Ordering | `_enforceOrderingConstraints` | `OrderingPropagationConstraint` |
| Custom rules | `PuzzleConstraint` lifecycle | `PuzzleConstraintAdapter` |
| Results | prints; returns `void` | `SolveResult` with solutions + statistics |
| Shared | model, expressions, grids, registries, diagnostics, stats | same |

The legacy solver stays in `lib/src/solver.dart`. The new engine lives in
`lib/src/solver_v2/`. The CLI chooses the engine with `--engine=legacy|v2`.

## 6. Engine design

### Domains

- `DomainStore` wraps the existing `Set<int>?` on `Expressable`.
- `null` means "not yet initialised".
- `DomainStore` is the single read/write view over `PuzzleDefinition`.
- A `Trail` records changes and restores them, instead of copying every domain on every
  assignment.
- `PuzzleConstraint` may mutate domains directly. The adapter syncs and records the diff.

### Constraints

```dart
abstract class ScopedConstraint {
  Set<String> get scope; // null means global
  (bool consistent, bool updated) propagate(EngineProblem problem);
  bool check(EngineProblem problem); // leaf/final validation
}
```

- `ConstraintStore` indexes constraints by variable ID.
- Propagation uses a queue of changed variables.
- A constraint is re-evaluated when its scope changes.
- Global constraints run on every pass.
- `updated` enqueues dependent constraints.

### Search

- Variable selection: minimum remaining values, tie-broken by degree, then ID.
- Value ordering: ascending initially; least-constraining-value later.
- After each assignment: propagate, then recurse; undo on backtrack.
- Collect all solutions or stop at the first, depending on the callback/option.
- At a leaf: call `PuzzleDefinition.isSolutionValid()` and every constraint's `check()`.
- Return `SolveResult`: solutions, count, statistics, complete flag, reason.

### Constraint types

- **Expression**: reuse `Evaluator` on parsed expression trees. Parse once. Update the owner and
  its variables. Do not inject or remove builtins from live solver state.
- **Grid intersections**: one `CellIntersectionConstraint` per cell with two or more entries.
  Check all pairs (across/down/up) and both directions using `Cell` indices and
  `Entry.possibleValues`.
- **All-different**: one `AllDifferentConstraint` per group. Port the N-values-for-N-variables
  and solved-value elimination logic. Make groups explicit and configurable.
- **Ordering**: `OrderingPropagationConstraint` with forward/backward min/max passes.
- **Puzzle constraints**: `PuzzleConstraintAdapter` calls `initialise`, `propagate`,
  `enforceDistinct`, `checkSolution` and `onBacktrackingStart`. A null scope means global.

Table-like and reverse-pair rules do not need separate constraint classes in this model. The
reverse of a value is the `'` unary operator, and a look-up table is a registered monadic or
polyadic function; both are `ExpressionConstraint`s and are handled by expression propagation.
`KnownGridDigitsConstraint` is the reusable table-driven grid constraint and is adapted like any
other `PuzzleConstraint`.

### Mapping

- `ClueMapping` carries `isKnown`, `transform`, `orderedClueIds` and `allowedEntries`.
- Reuse `getPossibleEntriesForClues` and `getPossibleCluesForEntries`.
- Run propagation after each clue-to-entry assignment.
- First version: a two-level search, mapping outer and value inner. Unify later if needed.

Implemented in `mapping.dart` as `MappingSolver`:

- Two strategies. `entryPriority` assigns entries in grid-intersection order and can leave
  surplus clues unmapped, which is required when a puzzle has more clues than entries
  (`allsquare`). `cluePriority` chooses the clue with the smallest value domain first and requires
  every clue to be mapped.
- `SolverV2` tries entry priority first with a node cap (`_entryPriorityNodeCap`). If the cap is
  reached without a solution, it discards the branch and retries with clue priority.
- The mapping solver sets `clue.entry` and `entry.clueId`, and the adapter installs a
  `ConditionalClueEntryConstraint` for every structurally compatible pair. The constraint is inert
  unless the pair is the current mapping, so a chosen mapping keeps propagating in both directions
  during the branch and the inner value search.
- Small clue domains are tried value by value. Domains above `_structuralThreshold` are narrowed
  structurally instead: the mapped clue values are intersected with the entry domain, set on both,
  and propagated once. This is required for `splits`-style clues with thousands of values.
- `mappingFunction` is applied when comparing clue values with entry values.
- A failed branch restores the trail and the clue/entry links; the mapping search reuses the
  `onBacktrackingStart` state prepared by `SolverV2`.

### Statistics

- Reuse `SolverStatistics`.
- Add constraint checks, domain removals, first empty domain and maximum depth.
- `SolveResult` returns solutions and statistics; printing becomes optional.
- Preserve `Expressable.checkAnswer` and restore it in a `finally` block.

## 7. Stage fixtures

Create small fixtures in `test/solver_v2/fixtures/`. They are unit tests for the engine, not
catalogue puzzles. They are not added to the CLI `puzzleMap`.

| Stage | Fixture | What it exercises |
|---|---|---|
| 1 | `expression_fixture.dart` | Expression propagation, known mapping, variables, unique answer |
| 2 | `grid_fixture.dart` | Across/down/up intersections, symmetric propagation, leading-zero rules |
| 3 | `distinct_fixture.dart` | All-different groups, N-values-for-N-variables, solved-value elimination |
| 4 | `ordering_fixture.dart` | Forward/backward ordering propagation |
| 5 | `search_fixture.dart` | Backtracking, MRV/degree selection, trail/undo, first/all solutions |
| 6 | `mapping_fixture.dart` | Unknown mapping, `mappingFunction`, mapping order, mapping propagation |
| 7 | `custom_constraint_fixture.dart` | `PuzzleConstraint` lifecycle, scope skipping, leaf check, propagation |
| 8 | `multigrid_fixture.dart` | Two grids, cross-grid references, both directions |
| 9 | `reverse_table_fixture.dart` | Registered look-up function, reverse operator; `table_constraint_test.dart` covers `KnownGridDigitsConstraint` |

Each fixture is a small `PuzzleDefinition` with:

- a known unique solution;
- a known answer;
- a legacy-engine test and a v2 test;
- a parity test asserting the same solution(s) and count;
- a "constraint disabled" test proving the constraint does work;
- a statistics test where relevant.

The fixtures are stable and fast. They are not real puzzles. They are the engine's regression
suite.

## 8. Real-puzzle migration

The migration list and the puzzle catalogue live in `tool/puzzle_catalogue.dart`:

```dart
const v2Puzzles = <String>{
  'simple_puzzle',
  'abcd',
  'after_nicholas',
  'all_square',
  'allsquare',
  'asp',
  'borderseries',
  'containing_pi',
  'couples_differences',
  'die_another_day',
  'elementary_number_theory',
  'increasing_prime',
  'mathematical_inspiration',
  'onesumamuse',
  'primania',
  'puzzle2',
  'puzzle3',
  'relationship',
  'snakes_and_ladders',
  'splits',
  'sum_squares',
  'summingsquares',
  'thirty',
  'threes',
  'triples',
  'twosquares',
  'wheels',
  'yet_another_sudoku',
};
```

A puzzle is added to this list only when the engine supports every feature it uses. Until then,
it runs on the legacy solver.

| Stage | Engine features | Real puzzles to migrate |
|---|---|---|
| 1 | Expressions, known mapping | `simple_puzzle`, `abcd`, `after_nicholas`, `wheels`, `relationship`, `mathematical_inspiration`, `puzzle2`, `puzzle3`, `threes` |
| 2 | Grid intersections | `all_square`, `asp`, `twosquares`, `summingsquares`, `couples_differences`, `increasing_prime`, `triples`, `elementary_number_theory`, `containing_pi`, `yet_another_sudoku` |
| 3 | Distinctness, ordering | `sum_squares`, `splits`, `allsquare`, `primania` |
| 4 | Search | Puzzles that need backtracking after propagation |
| 5 | Unknown mapping | `allsquare`, `primania`, `sum_squares`, `splits`, `borderseries` |
| 6 | Custom constraints | `snakes_and_ladders`, `containing_pi`, `yet_another_sudoku`, `couples_differences`, `relationship`, `borderseries`, `triples`, `elementary_number_theory` |
| 7 | Multi-grid | `thirty`, `die_another_day` |
| 8 | Table/reverse pair | `onesumamuse`, `triples`, `snakes_and_ladders` |

The order within a stage is flexible. The rule is: do not migrate a puzzle until its features
are implemented and the fixture for those features passes.

## 9. Phased roadmap

### Phase 0: Baseline and guardrails

- Confirm the branch and commit baseline.
- Keep all existing tests green.
- Add a benchmark/solution-capture harness so both engines can be compared.
- Add a parity test skeleton: same solutions, same count, no regressions.

### Phase 1: Engine core and adapter

- Add `SolverV2`, `DomainStore`, `Trail`, `ConstraintStore` and `ScopedConstraint`.
- Add `PuzzleDefinitionAdapter` and expression, grid, distinct, ordering and puzzle-constraint
  adapters.
- Implement known-mapping propagation only.
- Add `--engine=v2` to `bin/cross_number_v2.dart`.
- Run on `simple_puzzle`, `abcd`, `all_square` and `asp`.
- Compare propagation results with legacy.

### Phase 2: Generic search for known mappings

- Add MRV/degree search, propagation after each assignment, trail/undo and leaf validation.
- Migrate all known-mapping puzzles.
- Add parity and benchmark tests per puzzle.
- Keep legacy as default until parity is proven.

### Phase 3: Unknown mapping

- Add `MappingSolver` and `ClueMapping`.
- Reuse the existing mapping heuristics and `mappingFunction`.
- Enable propagation after mapping assignments.
- Migrate `allsquare`, `primania`, `sum_squares` and `splits`.

### Phase 4: New constraints and hard puzzles

- Add multi-grid fixtures and cross-grid propagation coverage (stage 8).
- Add reverse-operator and table coverage (stage 9). The model expresses the reverse pair
  with the `'` operator and the look-up table with a registered polyadic function;
  `KnownGridDigitsConstraint` is the reusable table-driven grid constraint.
- Migrate the leaf-only puzzles that pass parity.
- Convert leaf-only checks into propagation where possible.
- Keep `checkSolution` for validation only.

### Phase 5: Default switch and cleanup

- Run the full catalogue through v2 and compare solutions and counts.
- Switch the CLI default to v2 once all migrated puzzles pass.
- Keep legacy as `--engine=legacy` for a deprecation period.
- Retire or adapt the standalone `lib/src/backtracking_solver.dart` model.
- Update the documentation and remove the old engine when safe.

## 10. Acceptance criteria

- All existing tests pass with the legacy engine unchanged.
- New engine unit tests pass for expressions, grid intersections, distinctness, ordering,
  custom constraints and statistics.
- Every migrated puzzle has a parity test: same solution(s) and same count.
- The new engine returns solutions and statistics; it does not print unless requested.
- No duplicate model, parser, evaluator or grid implementation.
- `setAnswers` and `Expressable.checkAnswer` are preserved and restored after solving.
- Legacy remains the default until every migrated puzzle passes.

## 11. Risks and mitigations

| Risk | Mitigation |
|---|---|
| `Evaluator` reads mutable `PuzzleDefinition` domains | Use a trail and current domains; do not mutate during evaluation. |
| `PuzzleConstraint` mutates domains directly | Wrap and sync before/after; a null scope means global. |
| Unknown mapping is complex | Start with a two-level search and reuse the existing mapping helpers. |
| Performance regression | Measure propagation and search separately; keep legacy as a fallback. |
| Answer checks disabled during search | Restore `Expressable.checkAnswer` in a `finally` block. |
| Leaf validation incomplete | Call `isSolutionValid()` and every `check()` at each leaf. |
| New engine duplicates existing code | Adapter-only design; no second model. |

## 12. First milestone

Implement Phase 1 only:

1. Create `lib/src/solver_v2/` with `SolverV2`, `DomainStore`, `Trail`, `ConstraintStore`,
   `ScopedConstraint` and the adapter.
2. Add `--engine=v2` to `bin/cross_number_v2.dart`.
3. Run `simple_puzzle`, `abcd`, `all_square` and `asp` through v2 propagation and compare with
   legacy.
4. Add v2 unit tests for expression, grid, distinct, ordering and custom-constraint propagation.
5. Keep the legacy solver untouched and default.

This gives a small, testable, reversible step before adding search.

## 13. Decisions

- Confirm whether `SolverV2` is a separate class in `lib/src/solver_v2/` (recommended) or
  `Solver` delegates internally behind a flag. Decision: Separate class
- Confirm whether legacy stays the default until all puzzles pass, or v2 becomes the default
  for known-mapping puzzles as soon as Phase 2 is green. Decision: when the necessary features are implemented and working, migrate puzzles
- Confirm whether the stage fixtures are in the test tree (recommended) or also added as
  catalogue puzzles. The recommendation is to keep them in the test tree. Decision: test tree

## 14. Implementation status

### Phase 1 complete

- `lib/src/solver_v2/engine.dart`: `ScopedConstraint`, `V2Statistics`, `Trail`, `DomainStore`,
  `ConstraintStore`, `EngineProblem`.
- `lib/src/solver_v2/constraints.dart`: expression and expression-group propagation, clue-entry,
  grid intersection, all-different, ordering and `PuzzleConstraintAdapter`.
- `lib/src/solver_v2/adapter.dart`: `PuzzleDefinitionAdapter` mirroring the legacy constructor
  setup.
- `lib/src/solver_v2/solver_v2.dart`: `SolveOptions`, `SolverSolution`, `SolveResult`,
  `SolverV2`.
- `bin/cross_number_v2.dart`: `--engine=auto|legacy|v2`, with `auto` using v2 for `v2Puzzles`
  and legacy otherwise.

Tests:

- `test/solver_v2/solver_v2_test.dart`: stage fixtures for expression, grid, distinct,
  ordering and custom constraints, plus `Expressable.checkAnswer` restoration.
- `test/solver_v2/target_puzzles_test.dart`: legacy/v2 domain parity for `simple_puzzle`,
  `abcd`, `all_square` and `asp`, using `allowBacktracking: false` for the legacy side.

Results:

- `dart analyze bin lib test/solver_v2` reports no issues.
- Full `dart test` passes: 144 tests, 4 skipped.
- All four migrated puzzles solve with `--engine=v2`; entry and clue values match legacy.
- `all_square` leaves `7A` and `19D` with two values and `asp` leaves none; this matches legacy,
  which also regards them as valid final states.

Known Phase 1 limits:

- `Search` is not implemented. `SolveResult.searchUsed` and `searchComplete` are always false.
- Unknown clue-to-entry mapping is not implemented; the migrated puzzles all have known mapping.
- Multi-grid cross references and table/reverse-pair constraints are not yet covered by fixtures.

### Phase 2 complete: generic search

- `EngineProblem.search` branches on the unassigned expressable with the fewest values (MRV),
  tie-broken by degree and id.
- Each assignment propagates to a fixed point, then the trail is undone on backtrack.
- Leaf validation calls every constraint's `check` and `PuzzleDefinition.isSolutionValid`.
- `SolveOptions.stopAfterFirstSolution` and the `solve` callback control first-solution versus
  exhaustive search.
- `SearchOutcome` reports the solutions and whether the search was exhaustive.
- `DomainStore.refresh` picks up expressables added by a puzzle constraint's `initialise` hook.
- Expression and expression-group propagation now mirror the legacy update rule: a new set only
  replaces a domain when it is strictly smaller. This matters on partially known expressions.
- A group that exceeds the evaluator's combination limit no longer reports an inconsistency. It
  is left untouched and retried when its inputs change, matching the legacy fallback.

Tests:

- `test/solver_v2/fixtures/search_fixture.dart`: propagation leaves the puzzle ambiguous; a
  leaf-only constraint makes the solution unique; exhaustive search finds three solutions
  without it.
- Search tests cover MRV selection indirectly, trail undo, first-solution stopping, callback
  stopping, exhaustive counting and legacy solution-count parity.

Verified known-mapping parity against legacy on the first solution:

| Puzzle | Search used | Result |
|---|---|---|
| `simple_puzzle`, `abcd`, `all_square`, `asp` | no | existing Phase 1 parity |
| `after_nicholas` | no | 20/20 entries match |
| `containing_pi` | yes | 20/20 entries match |
| `increasing_prime` | yes | 19/19 entries match |
| `mathematical_inspiration` | yes | 12/12 entries match |
| `puzzle3` | yes | 8/8 entries match |
| `relationship` | yes | 32/32 entries match |
| `snakes_and_ladders` | yes | 17/17 entries match |
| `summingsquares` | yes | 8/8 entries match |
| `triples` | no | 36/36 entries match |
| `twosquares` | no | 28/28 entries match |
| `wheels` | no | 18/18 entries match |
| `yet_another_sudoku` | yes | 32/32 entries match |

`puzzle2` and `threes` have multiple valid solutions. Phase 4 adds exhaustive-solution parity for
both, so they are migrated. `onesumamuse` also has multiple valid final states and stays on
legacy. `couples_differences`, `elementary_number_theory`, `borderseries`, `thirty` and
`die_another_day` still take too long in search and stay on legacy.

### Phase 3 complete: unknown mapping

- `lib/src/solver_v2/mapping.dart`: `MappingSolver`, `MappingStrategy`, `MappingSolution` and
  `MappingOutcome`, with entry-priority and clue-priority search, node caps, structural narrowing
  for wide domains and mapping statistics.
- `lib/src/solver_v2/constraints.dart`: `ConditionalClueEntryConstraint` scoped to a clue/entry
  pair; it only applies while the pair is the current mapping. `ClueEntryConstraint` now takes the
  puzzle `mappingFunction` and validates the link at a leaf.
- `lib/src/solver_v2/adapter.dart`: installs conditional links for every structurally compatible
  pair when the mapping is unknown.
- `lib/src/solver_v2/solver_v2.dart`: `SolverV2.solve` runs the mapping branch before the plain
  solution check, applies the puzzle's `onBacktrackingStart` hooks once, and reports
  `mappingUsed`, `SolverSolution.clueEntries` and `MappingOutcome`.
- `SolveResult.mappingUsed` distinguishes mapping runs from plain search runs.

Performance work that the wide domains made necessary:

- `DomainStore.globalRevision` lets a `null`-scope puzzle constraint run once per domain change
  rather than on every propagation pass.
- `PuzzleConstraintAdapter` stores domains above 2000 values by reference instead of copying them
  on every call; `AllDifferentConstraint` only removes solved values from domains of at most 64
  values.
- Mapping branches that change neither domain skip the redundant propagation pass.

Tests:

- `test/solver_v2/fixtures/mapping_fixture.dart`: unique mapping, ambiguous mapping, mapping
  function and surplus clues.
- `test/solver_v2/mapping_test.dart`: unique/ambiguous mapping, `mappingFunction`, partial
  entry-priority mapping, exhaustive counting, callback stopping, trail restoration and the node
  cap.
- `test/solver_v2/unknown_mapping_parity_test.dart`:
  - `allsquare` matches legacy entry by entry;
  - `sum_squares` and `primania` match the published answers, because legacy does not finish them
    in reasonable time.

Migrated in this phase: `allsquare`, `primania`, `sum_squares`.

Verified run times with `--engine=v2`: `allsquare` ~0.5 s (entry priority), `sum_squares` ~0.2 s
(entry priority), `primania` ~4 s (entry-priority cap, then clue priority).

`splits` stays on legacy. Its clue domains are mostly one or two values but `X` and `Y` have 5817
and 81142 values, and both mapping orders still explore tens of thousands of mappings before a
solution. The legacy engine also exceeds five minutes on it.

### Next: Phase 4

- Add fixtures and parity for multi-grid cross references (stage 8).
- Add fixtures and parity for table and reverse-pair constraints (stage 9).
- Revisit `splits` once the mapping search can defer wide-domain values without exploring every
  mapping.
- Re-test the slow legacy puzzles (`couples_differences`, `elementary_number_theory`,
  `borderseries`, `thirty`, `die_another_day`) after the wide-domain performance work.

### Phase 4 complete: multi-grid and table coverage

Features:

- Multi-grid cross references already worked in the shared model and evaluator. Phase 4 adds
  stage 8 coverage and checks that both directions of a cross-grid reference propagate.
- The reverse operator (`'`) and registered look-up functions are ordinary
  `ExpressionConstraint`s, and `KnownGridDigitsConstraint` is the reusable table-driven grid
  constraint. No new constraint classes were needed.
- Fixed the shared evaluator's reverse bound. `'X` used to evaluate `X` over the owner's current
  min/max, so once the owner narrowed to `{821}` the operand was also restricted to 821 and the
  expression became empty. The operand is now searched over its digit range and the reversed
  results are filtered by the owner's range. Legacy output is unchanged.

Tests:

- `test/solver_v2/fixtures/multigrid_fixture.dart` and `test/solver_v2/multigrid_test.dart`:
  cross-grid propagation, the disabled-constraint case and the solution count.
- `test/solver_v2/fixtures/reverse_table_fixture.dart`: a registered look-up function and the
  reverse operator, plus the disabled-constraint case.
- `test/solver_v2/table_constraint_test.dart`: `KnownGridDigitsConstraint` pruning, wildcards,
  contradictions and leaf validation.
- `test/evaluator_test.dart`: regression test for the reverse operand range.
- `test/solver_v2/multi_solution_parity_test.dart`: exhaustive entry-set parity for `puzzle2`
  (8 solutions) and `threes` (7480 solutions).

Migrated in this phase: `puzzle2`, `threes`, completing the Phase 2 multi-solution backlog.

### Phase 4 follow-up: expression performance and published answers

The answers added to `borderseries`, `couples_differences` and `elementary_number_theory` made
it possible to check the published solutions. `elementary_number_theory` now solves; the other
two still need a more efficient expression evaluator.

Shared evaluator and generator fixes:

- A root `NOT` now takes its candidates from the owner's remaining domain instead of the whole
  `min`..`max` range. Without this, five-digit statement entries enumerated 90 000 values per
  negated statement.
- A negated generator is evaluated by membership (`contains`) instead of materialising the
  generator's value list.
- `CachedGenerator` tracks the largest requested bound separately from its last generated value.
  Sparse generators (sums/products of two primes) were re-extending on every lookup because their
  largest value is below the requested maximum.
- The two-prime generators deduplicate their results in a set before sorting. They previously
  added one entry per prime pair, which produced tens of millions of duplicates.
- The `limit` monadic heuristic now widens the operand range to the owner's maximum. `digitsum`
  on a five-digit entry was capped at 10 000 and returned no values.
- Self-referencing expressions prefer the candidate search. `@ IF @ % 4 = 1` otherwise
  cross-producted the condition and value (billions of pairs).
- `ExpressionGroupConstraint` falls back to per-member propagation when its variable cross
  product exceeds 200 000. Grouped comparisons such as `A11 < D3` no longer enumerate every
  valid pair.

Result: `elementary_number_theory` solves by propagation alone in about 1.2 s and is migrated.
`test/solver_v2/expected_answers_test.dart` checks it against the published entry answers. The
same test records the expected answers for `borderseries` and `couples_differences` but skips
them:

- `borderseries`: the four-term `$isSquare(A1+A11+D3+D6)` constraint exceeds the evaluator's
  combination cap, so the main pruning rule never runs and search does not finish in 60 s.
- `couples_differences`: `isDivisibleNine(A9-D6) = #triangular` evaluates 4-digit subtraction
  over the full cross product (about 81 million pairs) on every pass.

Remaining on legacy:

- `thirty`: propagation alone takes about 9.5 s and leaves 20 entries unresolved; the custom
  fifteen-pairs constraint dominates every pass, and search does not finish. Its legacy test is
  disabled too.
- `die_another_day`: propagation takes about 0.8 s but search does not finish in two minutes.
  Its legacy test is disabled too.
- `onesumamuse`: v2 finds a valid solution in about 14 s, but exhaustive enumeration for parity
  does not finish in a reasonable time, and the puzzle has multiple final states.
- `splits`: unchanged from Phase 3.
- `borderseries`, `couples_differences`: expected answers are recorded; both need a
  range-aware expression evaluation that avoids full cross products.

### Phase 5 complete: catalogue run and expression performance

Catalogue run with `--engine=v2`, first solution, 60 s per puzzle:

- All verified puzzles solve: `simple_puzzle` (0 ms), `twosquares` (28 ms), `all_square` (90 ms),
  `sum_squares` (114 ms), `containing_pi` (330 ms), `snakes_and_ladders` (586 ms), `asp`
  (628 ms), `threes` (1.0 s), `allsquare` (1.2 s), `yet_another_sudoku` (1.2 s), `primania`
  (1.7 s), `elementary_number_theory` (2.0 s), `mathematical_inspiration` (2.1 s),
  `after_nicholas` (2.4 s), `summingsquares` (3.0 s), `abcd` (8.1 s), `increasing_prime` (9.0 s),
  `relationship` (9.5 s), `couples_differences` (12.6 s), `wheels` (16.3 s), `triples` (21.2 s).
- Still on legacy: `borderseries`, `thirty`, `die_another_day`, `onesumamuse`, `splits`.

Expression performance work in `lib/src/expressions/`:

- **Equality ordering**: an equality evaluates the cheaper side first. The cost estimate uses the
  expression structure and the variable domain sizes.
- **Equality range bounding**: the first side is evaluated only inside the other side's possible
  value range. This stops `$multiple(X)` from enumerating its whole 1..100000 output.
- **Conjunction pinning**: `A7 < D10 & A7 = 'D10` evaluates the cheaper side, then pins its
  variables while evaluating the other side. It no longer enumerates every comparison pair.
- **Conditional pinning**: `IF` pins the condition's variables while evaluating the value, so
  `@ IF @ % 4 = 1` no longer cross-products the condition and value.
- **Direct evaluation**: roots that pin their own variables (equality, conjunction, conditional,
  negation) skip `_internalEvaluate`, which would enumerate every combination first. The direct
  path is limited to at most three unpinned variables so it cannot bypass the safety cap for
  wide expressions.
- **`MonadicMaxOp.same`**: filter functions (`isSquare`, `isPrime`, `isTriangular`, ...) pass the
  result range to their operand. `isDivisibleNine` in `couples_differences` uses it too.
- **Sorted domain lookups**: large domains are sorted once and range-searched, instead of scanned
  for every candidate of the other operand.

Result: `couples_differences` solves in about 13 s and is migrated. `test/solver_v2/expected_answers_test.dart`
checks it against the published entry and clue answers.

`borderseries` still needs a discrete-target sum projection. `$isSquare(A1+A11+D3+D6)` has four
3-digit variables and the target is the 22 squares in `A7`'s domain; the current range-based
evaluation hits the combination cap, so the main pruning rule never runs.

`onesumamuse` solves with v2 in about 18 s but has 18 valid final states. Exhaustive parity is
still too slow, so it stays on legacy.

CLI default: `--engine=auto` (the default) selects v2 for every puzzle in `v2Puzzles` and legacy
otherwise. `--engine=legacy` remains available for the deprecation period.

Tests:

- `test/evaluator_test.dart`: conjunction pinning, equality range bounding and negated generators.
- `test/solver_v2/expected_answers_test.dart`: `couples_differences` and
  `elementary_number_theory`; `borderseries` remains recorded but skipped.

### Phase 6 complete: sum projection and grid validation

Features:

- **Discrete-target sum projection**: `Evaluator.evaluateSumProjection` recognises a filter
  applied to a `+` chain of variables and projects it against a small target set with a
  meet-in-the-middle over the operands. `ExpressionPropagationConstraint` applies the projection
  when it is available, so `$isSquare(A1+A11+D3+D6)` prunes `borderseries` instead of hitting the
  combination cap.
- **Grid intersection leaf validation**: `GridIntersectionConstraint.check` verifies every pair of
  solved entries at a shared cell. Unclued entries were skipped during propagation, so a leaf
  could previously accept entries that disagreed at a digit.
- **`BorderSeriesConstraint`** now enforces the full arithmetic sequence in one pass over feasible
  `(first value, difference)` pairs, is scoped to the four sequence entries, and validates the
  sequence at the leaf. The puzzle statement's arithmetic rule was previously only approximated by
  an increasing-minimum pass.

Results:

- `borderseries` solves in about 30 s and is migrated. It matches the published answers for all
  14 entries.
- `test/solver_v2/expected_answers_test.dart` now covers `borderseries`, `couples_differences` and
  `elementary_number_theory`.
- Full suite: 193 passed, 4 skipped.

Still on legacy:

- `splits`: the unknown-mapping search over the two wide clues remains too slow.
- `onesumamuse`: v2 finds a solution in about 18 s, but exhaustive parity over 18 final states
  still does not finish in the test budget.
- `thirty`, `die_another_day`: their custom constraints dominate propagation and search; both
  legacy tests are disabled.

### Phase 7 complete: engine selection and two-engine catalogue

The legacy engine is kept as a supported option. Every catalogue puzzle can be run with either
engine through the CLI:

```sh
dart run bin/cross_number_v2.dart --engine=legacy -p <puzzle>
dart run bin/cross_number_v2.dart --engine=v2     -p <puzzle>
```

`--engine=auto` (the default) uses v2 for `v2Puzzles` and legacy otherwise.

Engine selection:

- `lib/src/solver_engine.dart` adds `SolverEngine { legacy, v2 }`.
- `PuzzleDefinition.solverEngine` records the engine for the current run and
  `PuzzleDefinition.isV2` is a convenience check. Both are set by the solver before puzzle
  constraints are initialised: `Solver` sets `legacy`, `SolverV2` sets `v2`.
- Engine-specific puzzle behaviour must branch on `puzzle.isV2`. The only such branch today is
  `BorderSeriesConstraint`: v2 uses the exact arithmetic-progression propagation and leaf check,
  while legacy keeps its original increasing-minimum pass and unchecked leaf.
- `test/solver_engine_test.dart` covers the default flag, both solvers setting it, and the
  engine-gated `BorderSeriesConstraint` behaviour.

Catalogue tooling:

- `tool/puzzle_catalogue.dart` is the single source of truth for `puzzleMap` and `v2Puzzles`; the
  CLI and the benchmark both use it.
- `tool/benchmark_engines.dart` runs every puzzle with both engines in separate isolates, one at a
  time, with a two-minute cap per run. It prints the table below.

#### Two-engine runtime table

Runtimes are the solver time reported inside each run; a run that does not finish within two
minutes is shown as `> 2 min`. Values are from the date of this phase and will vary with hardware.

| Puzzle | Legacy | SolverV2 | Notes |
|---|---|---|---|
| abcd | 7.8 s | 8.0 s | Clue expressions and variables. |
| after_nicholas | 3.5 s | 2.5 s | Known mapping; expression propagation. |
| allsquare | 12.3 s | 1.9 s | Unknown mapping; 30 clues for 28 entries. |
| all_square | 73 ms | 62 ms | Known mapping; many entries. |
| asp | 653 ms | 579 ms | Known mapping; expression propagation. |
| borderseries | > 2 min | 14.2 s | Four-term square sum; arithmetic sequence; two unclued entries. |
| containing_pi | 827 ms | 168 ms | Known mapping; search after propagation. |
| couples_differences | > 2 min | 11.9 s | Reverse pairs, 4-digit subtraction and conjunctions. |
| die_another_day | 1.2 s | 816 ms | Three grids; dice-face table propagation. |
| elementary_number_theory | 2.0 s | 1.7 s | Fifteen statement filters on 5-digit entries. |
| increasing_prime | 9.4 s | 9.4 s | Known mapping; search after propagation. |
| mathematical_inspiration | 2.4 s | 2.2 s | Known mapping; expression propagation. |
| onesumamuse | 11.9 s | 13.1 s | Clue reverse pairs enforced; unique solution. |
| primania | > 2 min | 1.9 s | Unknown mapping; 16 clues over 25 entries. |
| puzzle2 | 54 ms | 32 ms | Multiple valid solutions. |
| puzzle3 | 4.0 s | 2.0 s | Known mapping; expression propagation. |
| relationship | 9.9 s | 9.6 s | Known mapping; many entries. |
| simple_puzzle | 0 ms | 0 ms | Small; solved by propagation. |
| snakes_and_ladders | 4.2 s | 526 ms | Custom grid; known mapping. |
| splits | 2.6 s | 3.1 s | Single-letter clue ids; MRV in both engines. |
| sum_squares | 1.0 s | 140 ms | Unknown mapping; single-value clues. |
| summingsquares | 4.9 s | 3.0 s | Known mapping; expression propagation. |
| thirty | > 2 min | 14.3 s | Two grids; fifteen-pair custom constraint. |
| threes | 1.3 s | 1.0 s | Many valid solutions (7480). |
| triples | 18.1 s | 21.2 s | Known mapping; many entries. |
| twosquares | 28 ms | 25 ms | Known mapping; custom distinct constraint. |
| wheels | 17.4 s | 16.8 s | Many variables and arithmetic constraints. |
| yet_another_sudoku | 1.0 s | 876 ms | Sudoku constraints. |

#### Puzzle properties that drive the difference

- **Unknown clue-to-entry mapping** (`allsquare`, `primania`, `sum_squares`, `splits`): v2's
  `MappingSolver` uses entry-priority with a node cap and a clue-priority fallback. Legacy uses
  its own mapping search. v2 is much faster except for `splits`, where both engines struggle with
  the two wide clues.
- **Wide domains and arithmetic cross products** (`borderseries`, `couples_differences`): v2
  bounds equality sides by the other side's range, pins conjunction/conditional variables and
  projects filtered sums. Legacy still enumerates the cross product and times out.
- **Unclued entries at grid intersections** (`borderseries`, `onesumamuse`, `allsquare`): v2 now
  propagates an intersection when either side is active and validates every intersection at the
  leaf. Legacy skips an intersection when either entry is unclued and does not validate at the
  leaf. This fix also made `thirty` tractable in v2.
- **Multiple solutions** (`puzzle2`, `threes`, `onesumamuse`): the table reports the first
  solution. `puzzle2` and `threes` also have exhaustive entry-set parity tests; `onesumamuse` is
  covered by a grid-consistency test rather than exhaustive parity.
- **Custom constraints** (`thirty`, `die_another_day`, `borderseries`, `couples_differences`):
  the custom rule can dominate propagation. `die_another_day` now propagates its dice-face
  table, so it solves in about a second in both engines. `borderseries` has an engine-gated
  exact progression constraint.
- **Statement filters** (`elementary_number_theory`): fifteen negated generator/function
  statements per entry. v2 evaluates a negated generator by membership and projects root `NOT`
  over the remaining domain.
- **Reverse pairs and conjunctions** (`couples_differences`, `onesumamuse`): the reverse operand
  is inverted when the result is fixed, and conjunctions pin their shared variables.
- **Multi-grid** (`thirty`, `die_another_day`): cross-grid references work in both engines; both
  now have propagating custom constraints.
- **Search-heavy known mapping** (`increasing_prime`, `relationship`, `triples`, `wheels`): both
  engines spend most of their time in backtracking; v2 is similar or slightly slower on
  `triples`.

Migrated in this phase: `thirty`, after the grid-intersection propagation fix and a grid parity
test against the published solution.

All 28 catalogue puzzles are now in `v2Puzzles`, so `auto` uses v2 for the whole catalogue.
Legacy remains available for every puzzle with `--engine=legacy`.

### Phase 8 complete: the three remaining puzzles

- **`die_another_day`** — added a propagating dice-face table. Each cell is one of the 24
  orientations of a standard die, so digits that cannot appear in any face are removed
  immediately. The custom `F.D2`/`F.D3` answers were corrected: the published data mislabelled
  `F.D3 = 1122` as `F.D2`; the grid gives `F.D2 = 4552` and `F.D3 = 1122`. The puzzle now solves
  in about 1 second in both engines and has a published-answer parity test.
- **`onesumamuse`** — v2 finds a grid-consistent solution in about 27 seconds. Exhaustive parity
  over its 18 final states is still too slow, so it is covered by a grid-consistency test and is
  now in `v2Puzzles`.
- **`splits`** — the definition and answers are now consistent. `X` is five-digit and the answers
  form a perfect clue-to-entry matching with ascending clue values. The two unclued entries are
  `D9 = 13872` and `A12 = 21964`, both multiples of `D13 = 1156`. `SplitsConstraint.checkSolution`
  was checking the unclued clues' huge domains instead of the mapped entries; it now requires the
  two mapped unclued entries to be multiples of one other solved entry and rejects a wrong
  multiple. `test/splits_consistency_test.dart` verifies lengths, grid digits, the perfect
  matching, the clue order and the multiple rule.

The legacy engine is retained as a first-class option; nothing was retired.

### Phase 9 complete: splits mapping search

The `splits` mapping search now finds the verified solution in about 5 seconds under v2.

Root cause: the clue-to-entry orientation heuristic treated any clue id starting or ending with
`A` or `D` as an orientation hint. `splits` names its clues with single letters, so clue `D` was
restricted to down entries and clue `A` to across entries. The verified mapping requires
`D → A5` (across) and `A → D4` (down), so both engines pruned the only solution.

- `PuzzleDefinition.clueHasOrientationHint` now ignores single-character ids. The legacy
  `getPossibleEntriesForClues`/`getPossibleCluesForEntries` helpers, the v2 mapping `_compatible`
  check and the adapter's conditional links all use it.
- Added `MappingStrategy.entryMrv`: for puzzles with equal clue and entry counts, pick the unmapped
  entry with the fewest compatible clue values, using the current grid digit domains, with
  intersection degree as the tie-break.
- `SolverV2` uses `entryMrv` for equal counts and keeps entry priority (with a clue-priority
  fallback) for puzzles with surplus clues.
- `test/solver_v2/expected_answers_test.dart` now checks the full `splits` mapping and every entry
  answer. The consistency test from Phase 8 remains.

`entryMrv` finds the solution in 124 mapping nodes; v2 reports about 2.7 s of mapping time and
2.3 s of propagation. Legacy still exceeds two minutes because its mapping search has no equivalent
MRV ordering, but it remains available with `--engine=legacy`.

Exhaustive parity for `onesumamuse` is still too slow; it remains covered by the grid-consistency
test.

### Phase 10 complete: legacy leaf validation and MRV mapping

- **Shared leaf validation.** `PuzzleDefinition.areGridIntersectionsConsistent()` checks every
  solved entry pair at every shared cell. `isSolutionValid()` calls it, so the legacy engine now
  rejects grid-inconsistent leaves instead of accepting them. `test/grid_validation_test.dart`
  covers the positive and negative cases.
- **Legacy `MappingStrategy.entryMrv`.** The legacy mapping search now has an MRV order: pick the
  unmapped entry with the fewest compatible clue values using the current grid digit domains,
  with intersection degree as the tie-break. It uses the cheap digit forward check and does not
  copy all domains per value. When the mapping is complete but huge-domain clues still need
  values, the base case runs the known-mapping solver for them.
- **Legacy default.** `Solver.solve` chooses `entryMrv` when clue and entry counts are equal and
  `entryPriority` otherwise. The CLI uses the same rule.
- **`splits` now finishes quickly in both engines:** legacy 4.6 s, v2 3.0 s. The legacy MRV test is
  in `test/splits_consistency_test.dart`; both engines find the verified answers.
- **`onesumamuse`** remains at legacy 23.4 s / v2 26.6 s for the first solution; both are now
  grid-validated.
- Full suite: 206 passed, 4 skipped.

### Phase 11 complete: One Sum Amuse clue reverse pairs

`OneSumAmuseConstraint` now enforces the missing rule: the four clue pairs (I/II, III/IV, V/VI,
VII/VIII) must have reverse-set related 3-digit numbers.

- `pairsMatchValues` checks the four pairs: `{e,G,L}` reversed equals `{b,G',H+j}`, and so on for
  the other three pairs.
- `propagate` prunes direct entries whose reverse cannot match any possible value on the other side
  of their pair. Ranges are used for the composite terms (`H+j`, `M-c`, `E+f+H`, `L-F`, `7D/12`,
  `f-b/2`).
- `checkSolution` enforces the rule at the leaf in both engines.
- The per-pass propagation is gated to SolverV2 (`puzzle.isV2`); the legacy engine's search order
  degrades when these domains are filtered during backtracking. Legacy still enforces the rule at
  the leaf.

Results: SolverV2 13.3 s, legacy 23.7 s; both find a solution satisfying all four pairs.
Exhaustive enumeration finds **exactly one** solution in both engines. The earlier multiple final
states were caused by the missing reverse-pair rule. `test/onesumamuse_test.dart` now runs both
engines exhaustively, asserts a single solution and checks the pairs, plus the negative case.

Callback semantics: the legacy callback is a continue/stop signal. It is called after
`isSolutionValid` (including `PuzzleConstraint.checkSolution`); the solution is recorded, printed
and counted; returning false stops the whole search. The old code returned from the current leaf
only, so false did not actually stop the search, and no puzzle used the callback to veto a
solution. Validation belongs to `PuzzleConstraint.checkSolution`;
`test/solver_callback_test.dart` covers stop-after-first, full enumeration and
constraint-before-callback. The legacy CLI stops after the first solution, matching v2.

### Phase 12 status

Phase 12 was a list of optional follow-ups rather than a required migration stage. Its substantive
items are complete:

- `onesumamuse` uniqueness: both engines enumerate exhaustively and find exactly one solution;
  `test/onesumamuse_test.dart` asserts it.
- The shared leaf-validation change and the callback semantics are covered by
  `test/solver_callback_test.dart`, and the affected benchmark rows were re-measured.

The only remaining items were housekeeping: re-run the full two-engine benchmark to update timings 
and ensure that <puzzle>_output.txt has the puzzle output with solution. These are now complete.