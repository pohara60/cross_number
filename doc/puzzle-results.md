# Puzzle Results

End-to-end creation, verification and recording instructions: see
[`puzzle-workflow.md`](puzzle-workflow.md).

## Two-engine runtime table

Runtimes are the solver time reported inside each run; a run that does not finish within two
minutes is shown as `> 2 min`. Values are from the date of this phase and will vary with hardware.

| Puzzle | Legacy | SolverV2 | Notes |
|---|---|---|---|
| abcd | 7.8 s | 8.0 s | Clue expressions and variables. |
| abcde | 5.2 s | 4.7 s | Five ordered prime variables; expression entries. |
| absurd | 147 ms | 114 ms | Eleven prime variables; difference-of-squares entries. |
| after_nicholas | 3.5 s | 2.5 s | Known mapping; expression propagation. |
| all_change | 73 ms | 62 ms | Known mapping; many entries. |
| allsquare | 12.3 s | 1.9 s | Unknown mapping; 30 clues for 28 entries. |
| ascending_selfies | 281 ms | 289 ms | Unknown mapping; clue labels are grid entry numbers; L/P message tie-break. |
| asp | 653 ms | 579 ms | Known mapping; expression propagation. |
| borderseries | > 2 min | 14.2 s | Four-term square sum; arithmetic sequence; two unclued entries. |
| columns | 207 ms | 178 ms | Multiple solutions; v2 matches the published grid. |
| containing_pi | 827 ms | 168 ms | Known mapping; search after propagation. |
| couples_differences | > 2 min | 11.9 s | Reverse pairs, 4-digit subtraction and conjunctions. |
| cubesandwich | 182 ms | 92 ms | Cubes, triangulars and a reverse sum. |
| dicenets2 | 1.7 s | 1.4 s | Digits 1-6; dice-net generators and expression entries. |
| die_another_day | 1.2 s | 816 ms | Three grids; dice-face table propagation. |
| elementary_number_theory | 2.0 s | 1.7 s | Fifteen statement filters on 5-digit entries. |
| increasing_prime | 9.4 s | 9.4 s | Known mapping; search after propagation. |
| increasingfibonnaci | 1.7 s | 1.7 s | Ordered clues; products of Fibonacci triples. |
| letters | 5.7 s | 1.9 s | Nine distinct letter values; expression entries. |
| mathematical_inspiration | 2.4 s | 2.2 s | Known mapping; expression propagation. |
| nren_n | 2.6 s | 2.5 s | Eight-prime letter values; entry is answer ± reverse; `$nren` monadic. |
| numeriitaliano | 1.1 s | 1.0 s | Thirteen letter values; arithmetic and square-root terms. |
| onesumamuse | 11.9 s | 13.1 s | Clue reverse pairs enforced; unique solution. |
| powerplay | 27 ms | 43 ms | Squares, triangulars and a power expression. |
| primania | > 2 min | 1.9 s | Unknown mapping; 16 clues over 25 entries. |
| puzzle2 | 54 ms | 32 ms | Multiple valid solutions. |
| puzzle3 | 4.0 s | 2.0 s | Known mapping; expression propagation. |
| relationship | 9.9 s | 9.6 s | Known mapping; many entries. |
| simple_puzzle | 0 ms | 0 ms | Small; solved by propagation. |
| snakes_and_ladders | 4.2 s | 526 ms | Custom grid; known mapping. |
| splits | 2.6 s | 3.1 s | Single-letter clue ids; MRV in both engines. |
| sum_squares | 1.0 s | 140 ms | Unknown mapping; single-value clues. |
| summingsquares | 4.9 s | 3.0 s | Known mapping; expression propagation. |
| tetrahedral_die | 115 ms | 281 ms | Unknown mapping; 20 lettered clues for 20 entries; K derived from a 4-digit entry. |
| thirty | > 2 min | 14.3 s | Two grids; fifteen-pair custom constraint. |
| three_grids | 88 ms | 67 ms | Three grids; positional square/triangular/prime table constraint. |
| threes | 1.3 s | 1.0 s | Many valid solutions (7480). |
| transformation | 2.3 s | 1.3 s | Cubic letter values and arithmetic entries. |
| triples | 18.1 s | 21.2 s | Known mapping; many entries. |
| twosquares | 28 ms | 25 ms | Known mapping; custom distinct constraint. |
| what_a_year | 29 ms | 158 ms | No clues; every entry is a square with a square digit sum; solved by propagation. |
| wheels | 17.4 s | 16.8 s | Many variables and arithmetic constraints. |
| yet_another_sudoku | 1.0 s | 876 ms | Sudoku constraints. |
| yin_yang | 2.2 s | 1.8 s | Known mapping; global parity-connectivity leaf rule; unique solution. |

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
- **Global shading rules** (`yin_yang`): the parity of every entered digit fixes a two-colour
  grid pattern, with both colours required to be orthogonally connected and no monochrome 2x2
  block. This is checked at the leaf over the completed grid; both engines accept the same
  unique solution.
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
