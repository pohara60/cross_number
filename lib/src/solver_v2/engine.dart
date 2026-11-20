import 'package:collection/collection.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/expressable.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';
import 'package:crossnumber/src/solver_statistics.dart';
import 'package:crossnumber/src/solver_tracer.dart';

/// A constraint that participates in the SolverV2 propagation engine.
///
/// [scope] lists the expressable ids whose domains the constraint reads. A
/// `null` scope means "may touch anything" and the constraint is run on every
/// propagation pass.
///
/// [propagate] must only ever narrow domains. It returns whether the current
/// state is still consistent and whether it changed any domain. A constraint
/// that reports `updated: true` without changing a domain will keep the engine
/// looping, so implementations should return the result of the domain writes.
///
/// [check] is called once at a complete solution. It is for validation only;
/// it must not change domains.
abstract class ScopedConstraint {
  Set<String>? get scope;

  void initialise(EngineProblem problem) {}

  (bool consistent, bool updated) propagate(EngineProblem problem);

  bool check(EngineProblem problem) => true;

  /// Called once when a mapping search starts. Puzzle constraints use this to
  /// apply rules that only make sense after the initial propagation pass.
  void onBacktrackingStart(EngineProblem problem) {}
}

/// Statistics specific to the SolverV2 engine.
///
/// It extends the shared [SolverStatistics] so callers can treat both engines
/// the same, and adds counters that are only meaningful for the new engine.
class V2Statistics extends SolverStatistics {
  /// Number of constraint propagations attempted.
  int constraintChecks = 0;

  /// Number of values removed from domains.
  int domainRemovals = 0;

  /// The first expressable whose domain became empty, if any.
  String? firstEmptyDomain;

  /// The deepest search depth reached. The propagation-only phase keeps this
  /// at zero; search will update it.
  int maxSearchDepth = 0;

  @override
  void reset() {
    super.reset();
    constraintChecks = 0;
    domainRemovals = 0;
    firstEmptyDomain = null;
    maxSearchDepth = 0;
  }

  @override
  String toString() {
    final buffer = StringBuffer(super.toString());
    buffer.write(', checks=$constraintChecks');
    buffer.write(', removals=$domainRemovals');
    if (firstEmptyDomain != null) {
      buffer.write(', firstEmptyDomain=$firstEmptyDomain');
    }
    return buffer.toString();
  }
}

class _DomainChange {
  final Expressable expressable;
  final Set<int>? previous;

  _DomainChange(this.expressable, this.previous);
}

/// Records domain changes so a search can undo them without copying the whole
/// puzzle state.
class Trail {
  final List<_DomainChange> _changes = [];

  int get mark => _changes.length;

  bool get isEmpty => _changes.isEmpty;

  void add(Expressable expressable, Set<int>? previous) {
    _changes.add(_DomainChange(
      expressable,
      previous == null ? null : Set<int>.from(previous),
    ));
  }

  _DomainChange _removeLast() => _changes.removeLast();

  void clear() => _changes.clear();
}

const _setEquality = SetEquality<int>();

/// The single read/write view over the domains stored on the existing
/// [Expressable] objects.
///
/// A `null` domain means "not initialised yet". Every change is recorded on the
/// [Trail] so a later search can undo it. External code (notably
/// [PuzzleConstraint] implementations) may write domains directly; callers
/// should use [sync] around those writes so the change is recorded.
class DomainStore {
  final PuzzleDefinition puzzle;
  final V2Statistics statistics;
  final Trail trail;

  final Map<String, Expressable> _byId = {};
  final Map<String, int> _revisions = {};

  /// Bumped on every domain change and every undo. Constraints with a `null`
  /// scope use it to decide whether they need to run again.
  int globalRevision = 0;

  DomainStore(this.puzzle, this.statistics, this.trail) {
    // Match PuzzleDefinition.getExpressable: variables, then clues, then
    // entries when an id is ambiguous.
    for (final variable in puzzle.variables.values) {
      _byId[variable.id] = variable;
    }
    for (final clue in puzzle.clues.values) {
      _byId.putIfAbsent(clue.id, () => clue);
    }
    for (final entry in puzzle.entries.values) {
      _byId.putIfAbsent(entry.id, () => entry);
    }
  }

  Iterable<Expressable> get expressables => _byId.values;

  Iterable<String> get ids => _byId.keys;

  /// Adds expressables that were created after this store was built.
  ///
  /// A puzzle constraint's `initialise` hook may add entries. The root trail is
  /// cleared straight afterwards, so only future changes to the new domains
  /// need recording.
  void refresh() {
    for (final variable in puzzle.variables.values) {
      _byId.putIfAbsent(variable.id, () => variable);
    }
    for (final clue in puzzle.clues.values) {
      _byId.putIfAbsent(clue.id, () => clue);
    }
    for (final entry in puzzle.entries.values) {
      _byId.putIfAbsent(entry.id, () => entry);
    }
  }

  Expressable lookup(String id) {
    final cached = _byId[id];
    if (cached != null) return cached;
    final expressable = puzzle.getExpressable(id);
    _byId[id] = expressable;
    return expressable;
  }

  Set<int>? domain(String id) => lookup(id).possibleValues;

  /// Monotonic revision counter used to decide when a scoped constraint must
  /// run again. Undo also bumps the revision so constraints cannot skip a
  /// restored domain.
  int revision(String id) => _revisions[id] ?? 0;

  void _bump(String id) {
    _revisions[id] = revision(id) + 1;
    globalRevision++;
  }

  /// Replaces [expressable]'s domain. Returns true when the domain changed.
  bool set(Expressable expressable, Set<int>? values) {
    final current = expressable.possibleValues;
    if (current == null && values == null) return false;
    if (current != null && values != null && _setEquality.equals(current, values)) {
      return false;
    }

    trail.add(expressable, current);
    _recordRemovals(expressable, current, values);
    expressable.possibleValues = values == null ? null : Set<int>.from(values);
    _bump(expressable.id);
    return true;
  }

  /// Narrows [expressable]'s domain to the values in [allowed].
  ///
  /// A `null` current domain is initialised to [allowed].
  bool intersect(Expressable expressable, Iterable<int> allowed) {
    final current = expressable.possibleValues;
    if (current == null) {
      final values = allowed is Set<int> ? allowed : allowed.toSet();
      return set(expressable, values);
    }
    final allowedSet = allowed is Set<int> ? allowed : allowed.toSet();
    if (allowedSet.length >= current.length && current.every(allowedSet.contains)) {
      return false;
    }
    return set(expressable, current.where(allowedSet.contains).toSet());
  }

  /// Removes every value in [values] from [expressable]'s domain.
  bool removeAll(Expressable expressable, Set<int> values) {
    final current = expressable.possibleValues;
    if (current == null || current.isEmpty) return false;
    if (!current.any(values.contains)) return false;
    return set(expressable, current.where((value) => !values.contains(value)).toSet());
  }

  /// Keeps only the values accepted by [test].
  bool retainWhere(Expressable expressable, bool Function(int value) test) {
    final current = expressable.possibleValues;
    if (current == null) return false;
    final filtered = current.where(test).toSet();
    return set(expressable, filtered);
  }

  /// Records a domain that was changed directly by external code.
  ///
  /// [before] must be a copy of the domain taken before the external call.
  bool sync(Expressable expressable, Set<int>? before) {
    final current = expressable.possibleValues;
    if (_setEquality.equals(before, current)) return false;
    trail.add(expressable, before);
    _recordRemovals(expressable, before, current);
    _bump(expressable.id);
    return true;
  }

  /// Restores every domain recorded after [mark].
  void undoTo(int mark) {
    while (trail.mark > mark) {
      final change = trail._removeLast();
      change.expressable.possibleValues = change.previous == null ? null : Set<int>.from(change.previous!);
      _bump(change.expressable.id);
    }
  }

  /// Forgets the trail without restoring anything. Used to mark the root state
  /// after puzzle initialisation.
  void clearTrail() => trail.clear();

  void _recordRemovals(Expressable expressable, Set<int>? before, Set<int>? after) {
    if (after != null && after.isEmpty) {
      statistics.firstEmptyDomain ??= expressable.id;
    }
    if (before == null || after == null) return;
    if (after.length < before.length) {
      statistics.domainRemovals += before.length - after.length;
    }
  }
}

/// Indexes constraints by expressable id and decides which constraints need to
/// run on the next propagation pass.
class ConstraintStore {
  final List<ScopedConstraint> constraints = [];
  final Map<String, List<ScopedConstraint>> _byId = {};
  final Map<ScopedConstraint, Map<String, int>> _seenRevisions = {};
  final Map<ScopedConstraint, int> _seenGlobal = {};

  void add(ScopedConstraint constraint) {
    constraints.add(constraint);
    final scope = constraint.scope;
    if (scope == null) return;
    for (final id in scope) {
      _byId.putIfAbsent(id, () => []).add(constraint);
    }
  }

  void addAll(Iterable<ScopedConstraint> values) {
    for (final constraint in values) {
      add(constraint);
    }
  }

  List<ScopedConstraint> forExpressable(String id) => _byId[id] ?? const [];

  /// True when the constraint has never run or one of its inputs changed.
  bool shouldRun(ScopedConstraint constraint, DomainStore domains) {
    final scope = constraint.scope;
    if (scope == null) {
      // A null scope means "may read anything", so run it after any change but
      // not repeatedly within an unchanged propagation pass.
      return _seenGlobal[constraint] != domains.globalRevision;
    }
    final seen = _seenRevisions[constraint];
    if (seen == null) return true;
    for (final id in scope) {
      if (seen[id] != domains.revision(id)) return true;
    }
    return false;
  }

  /// Must be called before [ScopedConstraint.propagate]. Recording the input
  /// revisions first means changes made by the constraint itself schedule
  /// another run, which is what a fixed point needs.
  void markSeen(ScopedConstraint constraint, DomainStore domains) {
    final scope = constraint.scope;
    if (scope == null) {
      _seenGlobal[constraint] = domains.globalRevision;
      return;
    }
    _seenRevisions[constraint] = {
      for (final id in scope) id: domains.revision(id),
    };
  }
}

/// The state shared by the adapter, constraints and search.
class EngineProblem {
  final PuzzleDefinition puzzle;
  final DomainStore domains;
  final ConstraintStore constraints;
  final V2Statistics statistics;
  final SolverTracer tracer;

  /// Number of passes made by the last [propagate] call.
  int propagationPasses = 0;

  /// Safety valve for a constraint that never reaches a fixed point.
  static const maxPropagationPasses = 10000;

  EngineProblem(
    this.puzzle,
    this.domains,
    this.constraints,
    this.statistics,
    this.tracer,
  );

  /// Runs the one-off initialisation hooks. This is called once by the adapter
  /// before the first propagation pass.
  void initialise() {
    for (final constraint in constraints.constraints) {
      constraint.initialise(this);
    }
  }

  /// Notifies constraints that a mapping search is starting and propagates any
  /// domains they changed.
  bool notifyBacktrackingStart() {
    for (final constraint in constraints.constraints) {
      constraint.onBacktrackingStart(this);
    }
    return propagate();
  }

  /// Runs propagation to a fixed point.
  ///
  /// Returns false as soon as a constraint reports an inconsistency.
  bool propagate() {
    final stopwatch = Stopwatch()..start();
    var pass = 0;
    try {
      while (true) {
        pass++;
        var anyUpdated = false;
        for (final constraint in constraints.constraints) {
          if (!constraints.shouldRun(constraint, domains)) continue;
          constraints.markSeen(constraint, domains);
          statistics.constraintChecks++;
          final (consistent, updated) = constraint.propagate(this);
          if (!consistent) return false;
          if (updated) anyUpdated = true;
        }
        if (!anyUpdated) return true;
        if (pass >= maxPropagationPasses) {
          throw StateError('SolverV2 propagation did not reach a fixed point after $pass passes.');
        }
      }
    } finally {
      stopwatch.stop();
      propagationPasses = pass;
      statistics.propagationTime += stopwatch.elapsed;
      statistics.propagationIterations += pass;
    }
  }

  /// Validates a complete assignment. This is the leaf check for search and
  /// the final validation for the propagation-only phase.
  bool checkSolution() {
    // Puzzle constraints often assume every entry is solved, so mirror the
    // legacy order and stop before calling them on a partial state.
    if (!puzzle.entries.values.every((entry) => entry.isSolved)) return false;

    // `PuzzleDefinition.isSolutionValid` only checks entries. A fixture or a
    // puzzle without entries would therefore look complete while its clues and
    // variables are still ambiguous.
    if (puzzle.entries.isEmpty) {
      final cluesSolved = puzzle.clues.values.every((clue) => clue.isSolved);
      final variablesSolved = puzzle.variables.values.every((variable) => variable.isSolved);
      if (!cluesSolved || !variablesSolved) return false;
    }

    for (final constraint in constraints.constraints) {
      if (!constraint.check(this)) return false;
    }
    return puzzle.isSolutionValid();
  }

  /// Runs a backtracking search over the current domains.
  ///
  /// The search branches on the unassigned expressable with the fewest
  /// remaining values, breaking ties by the number of scoped constraints that
  /// touch it and then by id. After every assignment it propagates to a fixed
  /// point and undoes the assignment with the trail on backtrack.
  ///
  /// [accept] is called once per complete solution and may return false to stop
  /// the search early. [stopAfterFirst] stops after the first solution without
  /// calling [accept] for anything else.
  SearchOutcome search({
    bool stopAfterFirst = true,
    bool Function()? accept,
  }) {
    final stopwatch = Stopwatch()..start();
    final solutions = <Map<String, int>>[];
    var stopped = false;

    statistics.backtrackingUsed = true;

    void recordSolution() {
      final values = <String, int>{};
      for (final expressable in domains.expressables) {
        final possibleValues = expressable.possibleValues;
        if (possibleValues != null && possibleValues.length == 1) {
          values[expressable.id] = possibleValues.single;
        }
      }
      solutions.add(values);
      statistics.solutionsFound++;
      tracer.logBacktrace('Search: solution ${solutions.length} found.');
    }

    void recurse(int depth) {
      if (stopped) return;

      statistics.backtrackingNodes++;
      if (depth > statistics.maxSearchDepth) statistics.maxSearchDepth = depth;

      final candidate = _selectSearchExpressable();
      if (candidate == null) {
        if (checkSolution()) {
          recordSolution();
          final proceed = accept?.call() ?? true;
          if (!proceed || stopAfterFirst) stopped = true;
        }
        return;
      }

      final values = candidate.possibleValues!.toList()..sort();
      final entry = candidate is Entry ? candidate : null;
      for (final value in values) {
        if (stopped) break;

        final mark = domains.trail.mark;
        statistics.backtrackingValueAssignments++;
        tracer.logBacktrace('Search: trying ${candidate.id}=$value.');

        domains.set(candidate, {value});

        // The legacy engine forces propagation for an entry that is assigned
        // directly. Grid intersections otherwise skip entries with no clue or
        // expression, which are exactly the entries search has to decide.
        final forcedPropagation = entry != null && !entry.forcePropagation;
        if (forcedPropagation) entry.forcePropagation = true;
        var consistent = false;
        try {
          consistent = propagate();
        } finally {
          if (forcedPropagation) entry.forcePropagation = false;
        }

        if (consistent) recurse(depth + 1);
        domains.undoTo(mark);
      }
    }

    recurse(0);
    stopwatch.stop();
    statistics.backtrackingTime += stopwatch.elapsed;

    return SearchOutcome(
      solutions: solutions,
      complete: !stopped,
    );
  }

  /// The unassigned expressable with the smallest domain, tie-broken by degree
  /// and then id. Returns null when every domain is null or a singleton.
  Expressable? _selectSearchExpressable() {
    Expressable? best;
    var bestSize = 0;
    var bestDegree = 0;

    for (final expressable in domains.expressables) {
      final values = expressable.possibleValues;
      if (values == null || values.length <= 1) continue;

      final size = values.length;
      final degree = constraints.forExpressable(expressable.id).length;
      final better = best == null ||
          size < bestSize ||
          (size == bestSize && degree > bestDegree) ||
          (size == bestSize && degree == bestDegree && expressable.id.compareTo(best.id) < 0);
      if (better) {
        best = expressable;
        bestSize = size;
        bestDegree = degree;
      }
    }
    return best;
  }

  /// A stable snapshot of every expressable domain.
  Map<String, Set<int>?> domainSnapshot() {
    return {
      for (final expressable in domains.expressables)
        expressable.id: expressable.possibleValues == null ? null : Set<int>.from(expressable.possibleValues!),
    };
  }
}

/// The result of one [EngineProblem.search] call.
class SearchOutcome {
  /// Complete assignments found, each keyed by expressable id.
  final List<Map<String, int>> solutions;

  /// True when the search exhausted the tree. False when it stopped early
  /// after the first solution or because the caller's callback returned false.
  final bool complete;

  const SearchOutcome({
    required this.solutions,
    required this.complete,
  });
}
