# Ascending Selfies — decision log

Puzzle: **Ascending Selfies by Oyler**, Crossnumber Quarterly issue 34, page 7.
Source: `puzzles/ascending_selfies.dart`.

## Reading the puzzle

The grid is 6×6 with 24 entries: 12 across and 12 down. The printed labels 1–20
are entry references; 24 entries means four labels start both an across and a down
entry. The clue list has 24 rows, each with a letter label and an expression.

The 20 distinct letters are A–W excluding F, J and Q. They are a permutation of
1..20. Juxtaposition means multiplication (`BW` = B×W); a superscript means
exponentiation (`R^U U^R` = R^U × U^R).

## The key rule

The printed letter before each clue is the **grid entry number** that the clue
maps to. That single observation replaces a search over 20!.

The grid gives the entry lengths for each number:

- 1, 3, 13 and 18 each have both a 2-digit and a 3-digit entry;
- 9 and 14 have a 4-digit entry;
- 2 and 8 have a 5-digit entry;
- 4, 10, 11, 12, 17 and 20 have only 2-digit entries;
- 5, 6, 7, 15, 16 and 19 have only 3-digit entries.

The clue list gives the length class of each label:

- `B, I, O, V` appear in both the 2- and 3-digit groups, so their values are
  `{1, 3, 13, 18}`;
- `E, M` are the 4-digit labels, so their values are `{9, 14}`;
- `R, U` are the 5-digit labels, so their values are `{2, 8}`;
- `A, H, N, P, T, W` are 2-digit-only, so `{4, 10, 11, 12, 17, 20}`;
- `C, D, G, K, L, S` are 3-digit-only, so `{5, 6, 7, 15, 16, 19}`.

These are exactly the domains the Issue 35 notes list. They follow from the grid
and the clue structure, not from the word list.

## Lengths and symmetry

The grid has 10 two-digit, 10 three-digit, 2 four-digit and 2 five-digit entries.
Because the clues are sorted ascending, clues 1–10 are two-digit, 11–20
three-digit, 21–22 four-digit and 23–24 five-digit. Those lengths are fixed by
position.

`L` and `P` are symmetric in every clue, so swapping them leaves all clue values
and the grid unchanged. The message check breaks the tie:

```text
BRINK CLUMP WAVED GHOST   (intended)
BRINK CPUML WAVED GHOST   (L/P swapped)
```

## Evaluator note

The C24 clue is `R^U U^R + U + U + U`. The evaluator previously returned no
result for `16384 + U + U` and similar large-left repeated-variable plus chains.
The operand-range inversion now handles them, and `test/evaluator_test.dart` keeps
the regression test; the clue can use its literal form.

## Verification

- SolverV2: one solution, mapping used, values match the published notes.
- Legacy: same solution.
- Benchmark: legacy 250 ms, SolverV2 299 ms.
- Focused test checks all letter, clue and entry values, the clue mapping and the
  message.
- Unknown-mapping parity test compares every variable, clue and entry with legacy.
