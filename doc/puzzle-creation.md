# Puzzle creation: reading a PDF puzzle

Practical notes for turning a Crossnumber Quarterly PDF page into a puzzle file.
The end-to-end checklist remains [`puzzle-workflow.md`](puzzle-workflow.md);
this page records the interpretation steps that are easy to get wrong.

## 1. Find the puzzle and its published solution

- The puzzle appears in issue **N**.
- The worked solution and notes for issue **N** are published in issue **N+1**, not in
  issue N.
- Issue N also contains hints for its own puzzles, usually near the back under
  `Hints CQ<N>`.

Examples:

- Issue 34 contains the solution notes for "All Change" (an issue 33 puzzle) and
  `Hints CQ34`.
- Issue 35 contains the solution notes for "Yin and Yang" (an issue 34 puzzle) and
  `Hints CQ35`.

Start by extracting text from both issues:

```sh
pdftotext -layout ~/Dropbox/Patrick/Puzzles/Crossnumber\ Quarterly/Issue35.pdf - \
  | grep -n -i "yin"
```

The solution notes are usually titled with the puzzle name and author, and often give
enough of the worked reasoning to recover every entry. Use them to fill `setAnswers`.
They are also the best check that the clue interpretation is right.

## 2. Read the grid with `tool/pdf_grid.py`

`pdftotext -layout` is reliable for the clue list but flattens the grid. Render the page
and measure the rules instead:

```sh
python3 tool/pdf_grid.py Issue34.pdf 8
```

The tool renders the page at 300 dpi, finds the grid rules, classifies each cell
boundary as a wall (thick) or an entry continuation (thin), and prints:

1. the vertical and horizontal wall maps;
2. the project's ASCII grid template;
3. the entry labels it inferred.

Useful options:

```sh
# inspect the rendered page
python3 tool/pdf_grid.py Issue34.pdf 8 --keep /tmp/opencode/i34-08.png

# override the detected rectangle and size
python3 tool/pdf_grid.py Issue34.pdf 8 --bbox 876,753,1726,1658 --rows 6 --cols 6
```

Dependencies are poppler's `pdftoppm` and Pillow.

### Check the result

- The inferred entry labels *may* match the printed clue numbers (see section 5). That is the main
  cross-check that walls and continuations were classified correctly.
- Render the page and look at it when a boundary is ambiguous.
- Map the wall maps to the template: a thick boundary is `|` (across) or `--`
  (down); a thin boundary is `:` (across) or `::` (down).
- Every multi-cell run of thin boundaries is an entry. Its length must be one the puzzle
  allows: either a printed clue length, or one of the entry lengths the grid provides when
  the puzzle gives no lengths.

## 3. Numbering
### 3.1 Entries are normally `A1`/`D1`, clues are `1A`/`1D`

A cell label such as `1` creates:

- entry `A1` if an across entry starts there;
- entry `D1` if a down entry starts there;
- the matching clue ids `1A` and `1D`.

So the same printed number identifies both directions:

| Object | Across id | Down id |
|---|---|---|
| Entry | `A1` | `D1` |
| Clue | `1A` | `1D` |

Expressions resolve bare identifiers through the puzzle's expressables:

- `A12` refers to entry 12 across;
- `12A` refers to clue 12 across;
- `@` refers to the owning entry or clue;
- a dotted id such as `L.A1` refers to an entry in a named grid.

In an entries-only puzzle, reference other entries (`A12`). In a puzzle with clues,
either the clue (`12A`) or the entry (`A12`) can be referenced, depending on which
object carries the value you mean. See section 5.

The numeric labels in the grid template determine which entries the grid creates. The
optional `entries` map overrides those entries and supplies their constraints; it does
not change the numbering.

### 3.2 Entries may be  `A`/`a`, clues may be `I`/`II`

The grid may number entries using alphabetic characters, with uppercase for
Across, and lowercase for Down. In such cases the clues may have to be mapped to
the entries, or they may provide constraints involving entry references, which
use the entry character labels.

When clues do not map directly to entries, they may be numbered with roman numerals,
or even alphabetic characters (if these are not used for entries).

In these cases, the entry and clue names used in the puzzle definition do not
follow the `A1`/`1A` convention, but use the alphabetic/roman number specified.

### 3.3 Grid numbering may be "for reference only"

Tetrahedral Die labels its grid entries 1-16 but letters its clues A-T. The printed
numbers identify entries, not clues, and the puzzle says so explicitly: *Grid numbering
is for reference only.* Do not pair entry 1 with clue A unless the puzzle says to.

Model this as an unknown mapping:

- keep the grid labels as the entry ids (`A1`, `D1`, ...);
- define the lettered clues separately;
- set `mappingIsKnown: false`;
- let the mapping search pair the clues with the entries.

The clue order is not the entry order. In Tetrahedral Die the mapping is
`A->D6, B->D14, ..., T->A5`.

### 3.4 A printed cell label may not start an entry

Three Grids prints a bold `4` in the middle cell of each grid. It is not an entry:
the cell is the second digit of `2dn`. The entry labels are only 1, 2, 3 and 5.
Before adding a label to the template, check whether an across or down run starts
there. If not, use a blank cell; do not create a spurious 1-cell entry.


## 4. Interpret the clue text

- The bracketed number, for example `[3]`, is the entry length. Set it as the clue
  `length` and check it against the grid run.
- `10ac` means clue 10 across and `2dn` means clue 2 down. In the model those clue
  ids are `10A` and `2D`. These are answers, which in an unjumbled puzzle are also the
  entered values.
- `reverse of 12ac`, `multiple of 21ac`, `same digit sum as 5dn`,
  `11ac x 11ac`, `3dn - 12ac` are arithmetic relations between clue answers.
- `unclued` means there is no clue at all. The value is fixed by intersections,
  other clues and any global rule.
- A jumbling puzzle may distinguish the **answer** from the **entry**. Read the
  preamble: if answers are jumbled, permuted or deranged before entry, the clue value
  is not the entry value.

### `X see Y`

`X see Y` is a simple referral: **clue Y refers to X**. It does not mean `X = Y`.

Consequences:

- X is unclued. It has no definition of its own.
- X still participates in clue Y, so its value is inferred while solving Y.
- Model X as an entry with no direct expression, and mark it `unclued: true` so
  diagnostics do not report a missing constraint.
- Do not write `X = Y`.

Yin Yang examples:

| Clue text | Meaning | Result |
|---|---|---|
| `1 see 14dn` | clue 14dn is `1dn x 19dn + 8ac`; it refers to 1dn | `1dn` is inferred while solving 14dn |
| `11 see 10ac` | clue 10ac is `11ac x 11ac`; it refers to 11ac | `11ac` is the root used by 10ac |
| `21 see 2dn` | clue 2dn is `multiple of 21ac`; it refers to 21ac | `21ac` is the factor used by 2dn |

The equality reading fails immediately for `1 see 14dn`: it would give
`14dn = 14dn x 19dn + 8ac`, which has no positive 2-digit solution.

### Clue answers of more than one length

A clue does not always determine a single length. In Tetrahedral Die the clue is a
4-digit die roll, partitioned three ways; each partition gives a different entry, and
the three candidates can have different lengths:

```text
A = 2211  ->  88, 105, 44      (2- and 3-digit candidates)
D = 1122  ->  44, 60, 88       (all 2-digit, so length 2 is safe)
```

Rules:

- Set `Clue.length` only when **every** candidate has the same length. A single
  length on a mixed clue would discard valid entries.
- Put the exact candidate set in `possibleValues`, usually in the custom
  constraint's `initialise`, and filter it to the lengths actually present in the
  grid.
- Do not confuse the 4-digit clue text with the answer. The answer is the derived
  entry, and that is what ordering and mapping use.

### A clue derived from an entry

Tetrahedral Die has no die-roll clue for K. Instead, one of the 4-digit entries is
used as K's clue: K is a partition of that entry's value. This is not a simple
expression because the source is whichever 4-digit entry fits.

A workable model:

1. Give K an initial domain containing every partition of every value that could be
   a 4-digit entry (the 4-digit candidates of the other clues), filtered to grid
   lengths.
2. At the leaf, require K's value to be a partition of one of the 4-digit entries,
   excluding the entry K itself is mapped to.
3. Let ordering and mapping narrow the candidates; do not hard-code the source.

The leaf rule is enough for correctness. Add propagation only if the mapping search
becomes slow.

## 5. When to define entries and when to define clues

Use the simplest model that keeps the clue-to-entry mapping visible and the rules
where the value lives.

### Entries only (`clues: {}`)

Choose this for a known mapping where the clue text defines the entry value directly,
with no separate answer domain. Put the expressions on the entries and reference other
entries.

Examples: `borderseries`, `yin_yang`.

```dart
entries: {
  'A7': Entry(id: 'A7', constraints: [ExpressionConstraint(r'@ IF ($digitsum @) = 14')]),
  'D16': Entry(id: 'D16', constraints: [ExpressionConstraint(r'A1 + A3')]),
},
clues: {},
```

This keeps diagnostics quiet and avoids duplicating every answer as both a clue and an
entry. Entries that are genuinely unclued, or only referred to by another clue, get
`unclued: true` and no expression.

### Clues plus entries

Choose this when clues need their own values, lengths or identities:

- the mapping is unknown, so `mappingIsKnown: false`; give each clue a `length` only when
  all of its derived answers share one length, otherwise leave `length` null and supply the
  exact `possibleValues`;
- the answer is transformed before entry, for example a jumble or derangement:
  define the clue as the answer and the entry with the transformation, such as
  `$derange 1A` in `all_change`;
- a clue reference has to use the clue id rather than the entry id;
- the puzzle publishes answers separately from entries.

When a known mapping needs an explicit link, set `clueId` on the entry:

```dart
'A1': Entry(id: 'A1', clueId: '1A', constraints: [...]),
```

If `entries` is supplied but `clues` is empty, leave `clueId` unset: there is no clue
object to link to.

### Unclued and referred entries

- `unclued: true` tells diagnostics the omission is intentional.
- An entry with no expression, no clue and no `unclued` flag is reported as an
  unconstrained entry.
- A referred entry (`X see Y`) is unclued but is still constrained indirectly: clue Y's
  expression references X, and the solver propagates through that reference.

### A puzzle with no clue list

Some puzzles have no clue text at all. Every entry is defined by a property instead.
What a Year requires every entry to be a square whose digit sum is also a square.

Model it with a custom constraint:

1. In `initialise`, enumerate the values of each entry length that satisfy the
   property.
2. Assign them to `entry.possibleValues`.
3. Set `entry.forcePropagation = true` so grid intersections are propagated.
4. Use `clues: {}` and no `ExpressionConstraint`s.

The property check in `checkSolution` is then defensive: the domains already enforce
it. Diagnostics must run **after** `initialise`; otherwise every entry still looks
unconstrained. Either run the CLI with `--diagnostics`, or construct the solver and
call `initialise()` before `diagnose`.

## 6. Expression-language pitfalls

These cost time on Yin Yang:

- A monadic function consumes a whole expression as its operand.
  `$digitsum @ = 14` parses as `digitsum(@ = 14)`. Write
  `@ IF ($digitsum @) = 14`.
- A filter expression returns the filtered value, not the owning entry. For a
  self-referencing filter use the conditional form:
  `@ IF $isOdd $digitproduct @`, not `$isOdd $digitproduct @`.
- `$power 4` keeps increasing the exponent in the current implementation; do not use
  it for "exactly a fourth power". `@ IF $isSquare $squareroot @` expresses that
  cleanly.
- `$multiple X`, `$digitsum X` and friends evaluate X over each possible value and
  merge the variable bindings, so they work with multi-valued entries.
- Default `DistinctConstraint` enforces distinct clues, entries and variables. Check
  which set the rule actually applies to.
- Domains for `n`-digit entries exclude leading zero automatically.

### Reuse the shared monadics and generators

Before adding a helper to a puzzle file, check the shared expression registries:

- `monadic.dart` provides `isSquare`, `isTriangular`, `isPrime` and `digitSum`,
  backed by the cached generators.
- `generators.dart` provides `squaresOfLength(n)` and `triangularsOfLength(n)`,
  which return the generated values with exactly `n` digits.
- The `#square`, `#triangular`, `#prime`, `#fibonacci` and other generators, and
  the `$digitsum`, `$digitproduct`, `$multiple` and other monadics, are available
  through the normal expression syntax.

Reuse these rather than copying the logic into a puzzle. Add a puzzle-local
function only when the behaviour is unique to that puzzle and unlikely to be
reused, such as `firstdigit` in Yin Yang or `split` in Splits. If a helper is
generally useful, add it to `monadic.dart` or `generators.dart` so the next
puzzle can reuse it.

### Transformation puzzles

NrenN makes each entry a function of a clue answer: either
`answer + reverse(answer)` or `answer * reverse(answer)`, with the entry length
selecting which.

- Put the whole transformation on the entry: `$nren (answer expression)`.
- Register a puzzle-local monadic `nren` that computes both candidates and keeps
  only those inside the entry's `min`/`max` range.
- Reuse the shared `reverse` helper from `monadic.dart`.
- No separate clue objects are needed; the entry expression is the whole rule.

This is a good case for a puzzle-local function: the sum-or-product transform is
specific to NrenN and unlikely to be reused.

### Letter-permutation puzzles

Ascending Selfies makes 20 letters a permutation of 1..20 and writes 24 clues as
arithmetic over those letters.

- **The printed letter before each clue is the grid entry number it maps to.**
  This is the key to the puzzle. Derive the letter domains from the grid and the
  clue-length classes:
  - a label appearing in both the 2- and 3-digit clue groups must be a grid
    number with both a 2-digit and a 3-digit entry (1, 3, 13, 18 here);
  - a 4-digit-only label must be a number whose entries are all 4-digit (9, 14);
  - a 5-digit-only label must be a number whose entries are all 5-digit (2, 8);
  - the remaining 2-digit-only labels are the 2-digit entry numbers that are not
    also 3-digit (4, 10, 11, 12, 17, 20), and similarly for 3-digit-only.
- Set those domains in `initialise`. No search over 20! is needed; the engine's
  expression, ordering and mapping constraints solve the rest.
- Juxtaposition is multiplication (`BW` is `B*W`); a superscript is
  exponentiation (`R^U * U^R`).
- Clues sorted ascending plus known entry-length counts fix the clue lengths by
  position: 10 two-digit, 10 three-digit, 2 four-digit and 2 five-digit here.
- Check for symmetries. Ascending Selfies has L and P symmetric in every clue, so
  the letter assignment is not unique. The preamble's statement that the letters
  in numerical order spell a message breaks the tie; encode that message check as
  a final filter/leaf rule.
- Large-left repeated-variable sums such as `16384 + U + U` and
  `R^U * U^R + U + U + U` are covered by the evaluator's operand-range
  inversion. `test/evaluator_test.dart` keeps a regression test for them.

## 7. Ordering and diagnostics details

- `OrderingConstraint(allClues: true)` follows the **insertion order** of the clues
  map, not lexicographic id order. Insert the clues in the order the puzzle states
  (A, B, ..., T).
- "Given in ascending order of their answers" means the derived entry values, not
  the clue text or the 4-digit die rolls.
- An unknown-mapping puzzle normally reports diagnostics warnings such as
  "unconstrained entries" and "clues without constraints". `splits` reports the same.
  Do not treat those warnings as modelling errors when the entries are intentionally
  unmapped and the clue domains are supplied in `initialise`. The real checks are a
  unique solution, legacy parity and the `Clue mapping:` line.
- A puzzle solved entirely by propagation reports `searchUsed == false` and
  `searchComplete == false`: there is no search tree to exhaust. Show uniqueness with
  singleton domains (`result.domains[id]` has one value) and
  `statistics.solutionsFound == 1`, not with `searchComplete`.

## 8. Global grid rules

Rules such as Yin/Yang shading, connectivity, regions or "no 2x2 block" are not
expressible as per-entry expressions. Implement them in a `PuzzleConstraint`:

- `checkSolution` is the correctness gate; put the full rule there.
- Add `propagate` only when it genuinely narrows domains.
- Return `null` from `scope` when the rule reads the whole grid; otherwise list the
  expressables it touches.
- Read digits from the completed grid cells, not from a hand-built string.

### Multi-grid positional table constraints

Three Grids uses the same entry positions in grids `A`, `B` and `C`. Entries at the
same position satisfy:

```text
a + b is a square
a + c is in {6, 66, 666}
b + c is a prime
```

Model it with `gridNames: ['A', 'B', 'C']` and prefixed ids (`A.A1`, `B.A1`, ...).
Implement a custom constraint:

1. In `initialise`, set any per-position domains (here `1ac` squares and `5ac`
   triangulars) and force propagation for every entry.
2. In `propagate`, join the three domains. Loop over the tightest relation first:
   `a + c` has only three allowed sums, so for each `a` there is at most one `c`;
   then loop `b`. A naive cubic loop over three 900-value domains is too slow.
3. In `checkSolution`, revalidate every positional relation and the distinctness of
   all entries across all grids.

## 9. Verification checklist for a newly read puzzle

- `--diagnostics` reports no unexpected warnings. Unknown-mapping entry/clue warnings are
  expected; intentional omissions are marked.
- Legacy and SolverV2 both solve.
- The first SolverV2 solution matches the published answers.
- For a unique puzzle, either search completes with exactly one solution, or
  propagation leaves every domain singleton; a propagation-only solve reports
  `searchComplete == false` by design.
- The output record contains the solution grid, single values and no trace.
- The test suite covers the interpretation that was hardest to get right.
