# Yin Yang — decision log

Puzzle: **Yin Yang by Nod**, Crossnumber Quarterly issue 34, page 8.
Catalogue name: `yin_yang`. Source file: `puzzles/yin_yang.dart`.

This is a concise record of the decisions behind the implementation, not a
transcript of the solver search.

## 1. Starting point

The original request was for `all_change.dart` from issue 33. That puzzle was
already implemented as `puzzles/all_square.dart` (since renamed to
`puzzles/all_change.dart`): same title in the header,
same 7×7 grid and the same clue list. Rather than duplicate or rename an
existing verified puzzle, the task was redirected to `Yin Yang` in issue 34.

## 2. Reading the grid

`pdftotext -layout` gave the clues reliably but flattened the grid. The page
was rendered with `pdftoppm` and the rules were measured directly:

- 300 dpi page, grid rectangle approximately `(876, 753)` to `(1726, 1658)`.
- Seven vertical and seven horizontal rules, i.e. a 6×6 grid.
- Rule thickness separates walls (about 10–13 px) from entry continuations
  (1–3 px).

The resulting wall maps were:

```text
V walls (row: boundary before column 0..N)
0 #.#.#.#
1 #..#..#
2 ##..#.#
3 #.#..##
4 #..#..#
5 #.#.#.#

H walls (boundary above row 0..N)
0 ######
1 ......
2 ##..#.
3 ..##..
4 .#..##
5 ......
6 ######
```

Numbering cells row-major at the start of each across/down entry reproduced the
printed clue numbers exactly (1–22), which was the main cross-check that the
wall interpretation was correct. The reusable extractor is
`tool/pdf_grid.py`; it renders the page, finds the rules, classifies walls and
prints the project's ASCII grid template. Usage:

```sh
python3 tool/pdf_grid.py Issue34.pdf 8
```

## 3. Interpreting the clues

The `see N` clues were the only real ambiguity:

- `1dn see 14dn`
- `11ac see 10ac`
- `21ac see 2dn`

They do **not** mean equality. They mark entries with no definition of their
own; the entry value participates in the referenced clue. The issue 35
solution notes confirm this:

- `1dn` participates in `14dn = 1dn × 19dn + 8ac`, giving `1dn = 19`.
- `11ac` participates in `10ac = 11ac × 11ac`, giving `11ac = 20`.
- `21ac` participates in `2dn = multiple of 21ac`, giving `21ac = 17`.

The unclued entries are `15ac` and `22ac`. The five entries with no direct
expression (`A11`, `A21`, `D1`, `A15`, `A22`) are marked `unclued: true` so
diagnostics treat their omission as intentional rather than as a modelling
gap.

## 4. Modelling choices

The puzzle uses one known-mapping grid, so the expressions are attached
directly to entries and `clues` is empty, following `puzzles/borderseries.dart`.
References such as `A12`, `D3` resolve directly to entries.

Two expression-language details mattered:

1. A monadic function consumes a whole expression as its operand.
   `$digitsum @ = 14` parses as `digitsum(@ = 14)`, which is not the intended
   test. The constraints use parentheses and the conditional form instead:
   `@ IF ($digitsum @) = 14`.
2. A bare generator/function expression returns the generated value, not the
   owning entry. For a self-referencing filter the conditional form is needed:
   `@ IF $isOdd $digitproduct @`, not `$isOdd $digitproduct @`.

`$power 4` was avoided for the fourth-power clue because the shared `power`
function intentionally keeps increasing the exponent. `@ IF $isSquare
$squareroot @` expresses "the square root is itself a square" and yields only
16 and 81.

A puzzle-local monadic function, `firstdigit`, was registered in the existing
`MonadicFunctionRegistry` for the "first digit odd" clue.

## 5. Yin/Yang rule

The shading rule is global, so it is implemented as a `PuzzleConstraintBase`
with a leaf `checkSolution`:

- Read every entered digit from the completed grid.
- Blue = even, orange = odd.
- A 2×2 block with one colour is rejected.
- BFS over each colour checks orthogonal connectivity across the whole grid,
  ignoring bars.

Scope is `null` because the rule reads every cell. No propagation was added:
both engines solve quickly with the leaf check.

## 6. Published answers

The issue 35 notes give enough of the solution to fix every entry:

```text
A1=13    A3=16    A5=22    A7=941   A8=130   A10=400  A11=20
A12=31   A13=191  A15=322  A17=444  A20=79   A21=17   A22=73
D1=19    D2=34    D3=110   D4=610   D5=23    D6=2000  D9=7337
D10=41   D11=21   D13=121  D14=947  D16=29   D18=47   D19=43
```

These are stored with `setAnswers` and asserted by the tests.

## 7. Verification

- SolverV2: consistent, solved, search complete, exactly one solution.
- Legacy: same values, one solution.
- Shading pattern of the solution:

```text
111000
101110
100000
111110
100000
111111
```

where `1` is odd/orange and `0` is even/blue. Both colour regions are
connected and every 2×2 block is mixed.

- Benchmark: legacy 2.2 s, SolverV2 1.8 s.
- Added `yin_yang` to `v2Puzzles`; auto-routing now selects SolverV2.
- `test/yin_yang_test.dart` covers the published answers, uniqueness, the
  shading pattern and legacy agreement. `known_mapping_parity_test.dart` also
  compares legacy and SolverV2 entry by entry.
- Full suite after the change: 216 passed, 4 skipped.

## 8. Files

- `puzzles/yin_yang.dart`
- `puzzles/yin_yang_output.txt`
- `test/yin_yang_test.dart`
- `test/solver_v2/known_mapping_parity_test.dart`
- `tool/pdf_grid.py`
- `tool/puzzle_catalogue.dart`
- `tool/benchmark_engines.dart`
- `doc/puzzle-results.md`
- `doc/solver-v2-plan.md`
