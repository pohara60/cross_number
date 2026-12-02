# Ascending Selfies — decision log

Puzzle: **Ascending Selfies by Oyler**, Crossnumber Quarterly issue 34, page 7.
Source: `puzzles/ascending_selfies.dart`.

## Reading the puzzle

The grid is 6×6 with 24 entries: 12 across and 12 down. The printed labels 1–20
are entry references; 24 entries means four labels start both an across and a down
entry. The clue list has 24 rows, each with a letter label and an expression.

The 20 distinct letters are A–W excluding F, J and Q. They are a permutation of
1..20. In the expressions:

- juxtaposition means multiplication (`BW` = B×W);
- a superscript means exponentiation (`R^U U^R` = R^U × U^R);
- `+` and `-` are ordinary arithmetic.

## Lengths from the ascending order

The grid has 10 two-digit, 10 three-digit, 2 four-digit and 2 five-digit entries.
The clues are sorted ascending, so clues 1–10 are two-digit, 11–20 three-digit,
21–22 four-digit and 23–24 five-digit. These lengths are fixed by position and
make the mapping search much smaller.

## L/P symmetry and the message

Every clue expression containing L also contains P, so swapping L and P leaves
all clue values and the grid unchanged. The letter-only CSP therefore has two
grid solutions, differing only in the message:

```text
BRINK CLUMP WAVED GHOST   (intended)
BRINK CPUML WAVED GHOST   (L/P swapped)
```

The preamble says the letters in numerical order spell something useful. The
constraint encodes that message and filters out the swapped assignment.

## Solving the letter permutation

A direct 20! search is impractical. The custom constraint enumerates letter
assignments with forward checking:

- each clue gets the possible values allowed by its length;
- the ascending order prunes values with no smaller predecessor or larger
  successor;
- variable supports are applied clue by clue, so later clues see narrowed
  domains;
- the search branches on the most constrained variable.

This finds all 38 letter assignments satisfying the expressions and order. After
filtering by the message, the union of the surviving assignments is written to
the variable and clue domains. The engine's mapping solver then selects the one
that fits the grid.

## Evaluator workaround

The C24 clue is `R^U U^R + U + U + U`. The evaluator returns no result for
`16384 + U + U` and similar large-left repeated-variable plus chains. Writing the
same arithmetic as `3*U + R^U * U^R` evaluates correctly. The fast local clue
closures are validated against the parsed expressions before use.

## Verification

- SolverV2: one solution, mapping used, final values match the published notes.
- Legacy: same solution.
- Benchmark: legacy 5.1 s, SolverV2 5.0 s.
- Focused test checks all letter, clue and entry values, the clue mapping and the
  message.
- Unknown-mapping parity test compares every variable, clue and entry with legacy.
