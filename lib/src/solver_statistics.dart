/// Measurements collected while `Solver.solve` runs.
///
/// The counters are additive: they do not affect solving and are only
/// populated when a puzzle is solved. They let a caller tell propagation cost
/// apart from search cost, which is the first step in deciding whether to
/// improve the model or the engine.
class SolverStatistics {
  /// Time spent propagating constraints before backtracking.
  Duration propagationTime = Duration.zero;

  /// Time spent in value backtracking.
  Duration backtrackingTime = Duration.zero;

  /// Time spent in clue-to-entry mapping backtracking.
  Duration mappingBacktrackingTime = Duration.zero;

  /// Number of fixed-point passes over the propagation loop.
  int propagationIterations = 0;

  /// Number of value-backtracking nodes visited.
  int backtrackingNodes = 0;

  /// Number of values tried during value backtracking.
  int backtrackingValueAssignments = 0;

  /// Number of mapping-backtracking nodes visited.
  int mappingBacktrackingNodes = 0;

  /// Number of complete solutions accepted by value backtracking.
  int solutionsFound = 0;

  /// Number of complete mappings accepted by mapping backtracking.
  int mappingSolutionsFound = 0;

  /// Whether value backtracking ran at all.
  bool backtrackingUsed = false;

  /// Whether clue-to-entry mapping backtracking ran at all.
  bool mappingBacktrackingUsed = false;

  /// Whether `Solver.solve` returned normally.
  bool completed = false;

  /// Resets every counter and duration.
  void reset() {
    propagationTime = Duration.zero;
    backtrackingTime = Duration.zero;
    mappingBacktrackingTime = Duration.zero;
    propagationIterations = 0;
    backtrackingNodes = 0;
    backtrackingValueAssignments = 0;
    mappingBacktrackingNodes = 0;
    solutionsFound = 0;
    mappingSolutionsFound = 0;
    backtrackingUsed = false;
    mappingBacktrackingUsed = false;
    completed = false;
  }

  @override
  String toString() {
    final buffer = StringBuffer('SolverStatistics(');
    buffer.write('propagation=${propagationTime.inMilliseconds}ms');
    buffer.write(', iterations=$propagationIterations');
    if (backtrackingUsed) {
      buffer.write(', backtracking=${backtrackingTime.inMilliseconds}ms');
      buffer.write(', nodes=$backtrackingNodes');
      buffer.write(', values=$backtrackingValueAssignments');
      buffer.write(', solutions=$solutionsFound');
    }
    if (mappingBacktrackingUsed) {
      buffer.write(', mapping=${mappingBacktrackingTime.inMilliseconds}ms');
      buffer.write(', mappingSolutions=$mappingSolutionsFound');
    }
    buffer.write(', completed=$completed)');
    return buffer.toString();
  }
}
