/// The solver engine that is running a puzzle.
///
/// Puzzle constraints can read [PuzzleDefinition.solverEngine] when a rule needs
/// different behaviour in one engine. Prefer engine-agnostic logic; use this
/// only for genuine engine-specific work.
enum SolverEngine {
  /// The original solver in `lib/src/solver.dart`.
  legacy,

  /// The scoped propagation and search engine in `lib/src/solver_v2/`.
  v2,
}
