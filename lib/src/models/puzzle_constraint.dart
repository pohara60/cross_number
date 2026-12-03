import 'package:crossnumber/src/models/puzzle_definition.dart';

/// The lifecycle hooks for a puzzle-specific constraint.
///
/// A constraint is created by a puzzle and runs at well-defined points in the
/// solver lifecycle. See [PuzzleConstraintBase] for a version with no-op
/// defaults, which is the recommended base class for new constraints.
///
/// Constraints should stay engine-agnostic. When a rule genuinely needs
/// different behaviour in one engine, branch on
/// [PuzzleDefinition.solverEngine] or the `isV2` convenience getter. Both
/// solvers set the engine before running [initialise].
abstract class PuzzleConstraint {
  /// The IDs of the expressables that this constraint reads or writes.
  ///
  /// A `null` scope means "may touch any expressable" and preserves the
  /// original behaviour where every constraint is evaluated on every pass.
  /// When a constraint returns a non-null scope, solvers can use it to skip
  /// the constraint when none of its inputs changed and diagnostics can report
  /// how broadly it operates.
  Set<String>? get scope => null;

  /// True when this constraint is an unimplemented template stub.
  ///
  /// Generated puzzle files start with a constraint whose methods all return
  /// constants. Overriding this to return `true` lets `PuzzleDiagnostics`
  /// distinguish scaffolding that was never filled in from a real rule that
  /// happens to be a no-op on the current puzzle state. See
  /// `templates2/abcd.dart.jinja`.
  bool get isPlaceholder => false;

  void initialise(PuzzleDefinition puzzle, {bool trace = false});
  (bool consistent, bool updated) propagate(PuzzleDefinition puzzle,
      {bool trace = false});
  (bool consistent, bool updated) enforceDistinct(PuzzleDefinition puzzle,
      {bool trace = false});
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false});
  void onBacktrackingStart(PuzzleDefinition puzzle, {bool trace = false});
}

/// A [PuzzleConstraint] with no-op defaults for every lifecycle hook.
///
/// New constraints only need to override the hooks they actually implement,
/// and the diagnostic can tell when a subclass has implemented nothing by
/// leaving [isPlaceholder] at its default `false`.
abstract class PuzzleConstraintBase extends PuzzleConstraint {
  @override
  void initialise(PuzzleDefinition puzzle, {bool trace = false}) {}

  @override
  (bool, bool) propagate(PuzzleDefinition puzzle, {bool trace = false}) => (true, false);

  @override
  (bool, bool) enforceDistinct(PuzzleDefinition puzzle, {bool trace = false}) => (true, false);

  @override
  bool checkSolution(PuzzleDefinition puzzle, {bool trace = false}) => true;

  @override
  void onBacktrackingStart(PuzzleDefinition puzzle, {bool trace = false}) {}
}
