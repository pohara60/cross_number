import 'package:crossnumber/src/models/clue.dart';
import 'package:crossnumber/src/models/entry.dart';
import 'package:crossnumber/src/models/grid.dart';
import 'package:crossnumber/src/models/puzzle_definition.dart';

import 'engine.dart';

/// The order in which [MappingSolver] assigns clues to entries.
enum MappingStrategy {
  /// Map entries in grid-intersection order. This handles puzzles that have
  /// more clues than entries because extra clues can be left unmapped.
  entryPriority,

  /// Map clues in value-domain order. This is useful when the clue domains are
  /// small and the entries are dense.
  cluePriority,

  /// Pick the unmapped entry with the fewest compatible clue values, using the
  /// current grid digit domains. Entries with the most intersections break ties.
  /// This handles jigsaw-style mappings such as `splits`.
  entryMrv,
}

/// A complete solution found by [MappingSolver].
class MappingSolution {
  /// Every expressable that has a single value, keyed by expressable id.
  final Map<String, int> values;

  /// The clue-to-entry mapping used for this solution.
  final Map<String, String> clueEntries;

  const MappingSolution({
    required this.values,
    required this.clueEntries,
  });
}

/// The result of one [MappingSolver.solve] call.
class MappingOutcome {
  /// The complete solutions found.
  final List<MappingSolution> solutions;

  /// True when the initial `onBacktrackingStart` propagation was consistent.
  final bool consistent;

  /// True when the mapping tree was exhausted. False when the search stopped
  /// after the first solution or a callback returned false.
  final bool complete;

  /// True when the search stopped because it reached [MappingSolver.maxNodes].
  final bool nodeLimitReached;

  const MappingOutcome({
    required this.solutions,
    required this.consistent,
    required this.complete,
    this.nodeLimitReached = false,
  });
}

/// Searches for a clue-to-entry mapping, then solves the values under it.
///
/// Candidate values are checked against entries that are already assigned in
/// the branch, mirroring the legacy mapping search. Propagation runs once per
/// complete mapping; running it for every candidate value is far too expensive
/// because puzzle constraints copy large entry domains.
///
/// Once every entry (or clue) is handled, the inner loop is the engine's normal
/// value search for anything that is still undecided, such as an intentionally
/// unclued entry.
class MappingSolver {
  final EngineProblem problem;
  final MappingStrategy strategy;
  final bool stopAfterFirst;
  final bool Function(MappingSolution solution)? accept;

  /// Optional cap on mapping nodes. When the cap is reached the search stops
  /// and [MappingOutcome.nodeLimitReached] is true. The caller can then retry
  /// with a different strategy.
  final int? maxNodes;

  /// Whether [solve] should apply the puzzle's `onBacktrackingStart` hooks.
  /// A fallback attempt reuses the state prepared by the first attempt, so it
  /// passes false.
  final bool notifyStart;

  var _stopped = false;
  var _nodeLimitReached = false;
  var _nodes = 0;

  final _solutions = <MappingSolution>[];

  /// The grid that contains each entry, used for the cheap compatibility check
  /// while mapping. Populated lazily.
  final Map<String, Grid?> _gridByEntry = {};

  /// Sorted clue values and their mapped entry values, cached because the clue
  /// domains do not change during the mapping search.
  final Map<String, List<int>> _clueValues = {};
  final Map<String, List<int>> _mappedValues = {};

  /// Candidate entries for each clue, ignoring entries already used in the
  /// current branch.
  final Map<String, List<Entry>> _clueEntries = {};

  /// Candidate clues for each entry, ignoring clues already used in the
  /// current branch.
  final Map<String, List<Clue>> _entryClues = {};

  MappingSolver(
    this.problem, {
    this.strategy = MappingStrategy.entryPriority,
    this.stopAfterFirst = true,
    this.accept,
    this.maxNodes,
    this.notifyStart = true,
  });

  MappingOutcome solve() {
    final stopwatch = Stopwatch()..start();
    problem.statistics.mappingBacktrackingUsed = true;

    final consistent = notifyStart ? problem.notifyBacktrackingStart() : true;
    if (consistent) {
      final clues = problem.puzzle.clues.values.where((clue) => clue.entry == null).toList();
      final entries = problem.puzzle.entries.values.where((entry) => entry.clueId == null).toList();
      _prepareCaches(clues, entries);

      switch (strategy) {
        case MappingStrategy.entryPriority:
          _searchByEntry(_orderEntries(entries), 0, clues.toSet());
        case MappingStrategy.cluePriority:
          _searchByClue(clues, entries.toSet());
        case MappingStrategy.entryMrv:
          _searchByEntryMrv(entries, clues.toSet());
      }
    }

    stopwatch.stop();
    problem.statistics.mappingBacktrackingTime += stopwatch.elapsed;

    return MappingOutcome(
      solutions: _solutions,
      consistent: consistent,
      complete: consistent && !_stopped,
      nodeLimitReached: _nodeLimitReached,
    );
  }

  void _prepareCaches(List<Clue> clues, List<Entry> entries) {
    final mappingFunction = problem.puzzle.mappingFunction;
    for (final clue in clues) {
      final values = (clue.possibleValues ?? const <int>{}).toList()..sort();
      _clueValues[clue.id] = values;
      _mappedValues[clue.id] = mappingFunction == null ? values : values.map(mappingFunction).toList();
      _clueEntries[clue.id] = entries.where((entry) => _compatible(clue, entry)).toList();
    }
    for (final entry in entries) {
      _entryClues[entry.id] = clues.where((clue) => _compatible(clue, entry)).toList();
    }
  }

  /// Assigns entries one at a time in grid-intersection order. Entries with no
  /// candidate clues are simply left unclued, which supports puzzles with more
  /// clues than entries.
  void _searchByEntry(List<Entry> orderedEntries, int index, Set<Clue> availableClues) {
    if (_stopped) return;

    _countNode();
    if (_stopped) return;

    if (index == orderedEntries.length || availableClues.isEmpty) {
      _finishMapping();
      return;
    }

    final entry = orderedEntries[index];
    final candidates = _entryClues[entry.id]!.where(availableClues.contains).toList()
      ..sort((a, b) {
        final sizeA = _clueValues[a.id]!.length;
        final sizeB = _clueValues[b.id]!.length;
        if (sizeA != sizeB) return sizeA.compareTo(sizeB);
        return a.id.compareTo(b.id);
      });

    if (candidates.isEmpty) {
      _searchByEntry(orderedEntries, index + 1, availableClues);
      return;
    }

    for (final clue in candidates) {
      if (_stopped) break;

      final previousClueEntry = clue.entry;
      final previousEntryClueId = entry.clueId;
      clue.entry = entry;
      entry.clueId = clue.id;

      try {
        _tryClueValues(clue, entry, () {
          _searchByEntry(
            orderedEntries,
            index + 1,
            availableClues.where((candidate) => candidate != clue).toSet(),
          );
        });
      } finally {
        clue.entry = previousClueEntry;
        entry.clueId = previousEntryClueId;
      }
    }
  }

  /// Picks the unmapped entry with the fewest compatible clue values.
  ///
  /// The count uses the current grid digit domains, so placements that cannot
  /// agree with an intersecting entry's remaining digits are rejected before
  /// the expensive full propagation.
  void _searchByEntryMrv(List<Entry> entries, Set<Clue> availableClues) {
    if (_stopped) return;

    _countNode();
    if (_stopped) return;

    final unmapped = entries.where((entry) => entry.clueId == null).toList();
    if (unmapped.isEmpty || availableClues.isEmpty) {
      _finishMapping();
      return;
    }

    Entry? chosenEntry;
    List<Clue>? chosenCandidates;
    var chosenOptions = 0;
    var chosenDegree = 0;

    for (final entry in unmapped) {
      final candidates = <Clue>[];
      var options = 0;
      for (final clue in _entryClues[entry.id]!) {
        if (!availableClues.contains(clue)) continue;
        if (_clueValues[clue.id]!.length > _structuralThreshold) {
          // Huge domains are mapped structurally and deferred to the value
          // search. Count them as many options so small clues are tried first.
          candidates.add(clue);
          options += 1 << 20;
          continue;
        }
        final values = _compatibleClueValues(clue, entry);
        if (values.isEmpty) continue;
        candidates.add(clue);
        options += values.length;
      }
      if (candidates.isEmpty) return;
      final degree = entries.where((other) => other != entry && entry.intersects(other)).length;
      final better = chosenEntry == null ||
          options < chosenOptions ||
          (options == chosenOptions && degree > chosenDegree) ||
          (options == chosenOptions && degree == chosenDegree && entry.id.compareTo(chosenEntry.id) < 0);
      if (better) {
        chosenEntry = entry;
        chosenCandidates = candidates;
        chosenOptions = options;
        chosenDegree = degree;
      }
    }

    final entry = chosenEntry!;
    for (final clue in chosenCandidates!) {
      if (_stopped) break;

      final previousClueEntry = clue.entry;
      final previousEntryClueId = entry.clueId;
      clue.entry = entry;
      entry.clueId = clue.id;

      try {
        void recurse() {
          _searchByEntryMrv(entries, availableClues.where((candidate) => candidate != clue).toSet());
        }

        if (_clueValues[clue.id]!.length > _structuralThreshold) {
          _tryStructuralValues(clue, entry, recurse);
        } else {
          _tryClueValues(clue, entry, recurse);
        }
      } finally {
        clue.entry = previousClueEntry;
        entry.clueId = previousEntryClueId;
      }
    }
  }

  /// The clue values that fit [entry]'s current domain and shared digits.
  List<int> _compatibleClueValues(Clue clue, Entry entry) {
    final values = _clueValues[clue.id]!;
    final mapped = _mappedValues[clue.id]!;
    final domain = entry.possibleValues;
    final result = <int>[];
    for (var index = 0; index < values.length; index++) {
      final entryValue = mapped[index];
      if (entryValue.toString().length != entry.length) continue;
      if (domain != null && !domain.contains(entryValue)) continue;
      if (!_isValueCompatible(entry, entryValue)) continue;
      result.add(values[index]);
    }
    return result;
  }

  /// Assigns clues one at a time. Every clue must be mapped.
  void _searchByClue(List<Clue> remainingClues, Set<Entry> availableEntries) {
    if (_stopped) return;

    _countNode();
    if (_stopped) return;

    if (remainingClues.isEmpty) {
      _finishMapping();
      return;
    }

    // Branch on the clue with the smallest value domain, then on the fewest
    // available candidate entries and finally on id. This mirrors the legacy
    // clue-priority order and keeps the large-domain clues until the end.
    Clue? chosenClue;
    List<Entry>? chosenCandidates;

    for (final clue in remainingClues) {
      final values = _clueValues[clue.id];
      if (values == null || values.isEmpty) return;

      final candidates = _clueEntries[clue.id]!.where(availableEntries.contains).toList();
      if (candidates.isEmpty) return;

      final bestSize = chosenClue == null ? 0 : _clueValues[chosenClue.id]!.length;
      final bestCandidates = chosenCandidates?.length ?? 0;
      final better = chosenClue == null ||
          values.length < bestSize ||
          (values.length == bestSize && candidates.length < bestCandidates) ||
          (values.length == bestSize && candidates.length == bestCandidates && clue.id.compareTo(chosenClue.id) < 0);
      if (better) {
        chosenClue = clue;
        chosenCandidates = candidates;
      }
    }

    final clue = chosenClue!;
    for (final entry in chosenCandidates!) {
      if (_stopped) break;

      final previousClueEntry = clue.entry;
      final previousEntryClueId = entry.clueId;
      clue.entry = entry;
      entry.clueId = clue.id;

      try {
        _tryClueValues(clue, entry, () {
          _searchByClue(
            remainingClues.where((candidate) => candidate != clue).toList(),
            availableEntries.where((candidate) => candidate != entry).toSet(),
          );
        });
      } finally {
        clue.entry = previousClueEntry;
        entry.clueId = previousEntryClueId;
      }
    }
  }

  /// Tries every value of [clue] under the current clue-to-entry link and calls
  /// [recurse] for each value that is compatible with the branch.
  void _tryClueValues(Clue clue, Entry entry, void Function() recurse) {
    final values = _clueValues[clue.id]!;
    if (values.length > _structuralThreshold) {
      _tryStructuralValues(clue, entry, recurse);
      return;
    }

    final mappedValues = _mappedValues[clue.id]!;
    final entryValues = entry.possibleValues;

    for (var index = 0; index < values.length; index++) {
      if (_stopped) break;

      final entryValue = mappedValues[index];
      if (entryValue.toString().length != entry.length) continue;
      if (entryValues != null && !entryValues.contains(entryValue)) continue;

      // Cheap compatibility check against entries that are already assigned in
      // this branch. This mirrors the legacy mapping search and avoids a full
      // propagation for every candidate value.
      if (!_isValueCompatible(entry, entryValue)) continue;

      final mark = problem.domains.trail.mark;
      final clueChanged = problem.domains.set(clue, {values[index]});
      final entryChanged = problem.domains.set(entry, {entryValue});

      if (!clueChanged && !entryChanged) {
        // The branch is already implied by the current domains; propagating
        // again would only repeat work.
        problem.domains.undoTo(mark);
        recurse();
        continue;
      }

      if (problem.propagate()) {
        recurse();
      }

      problem.domains.undoTo(mark);
    }
  }

  /// Domains above this size are narrowed structurally rather than by trying
  /// every value. The remaining values are decided by the inner value search.
  static const _structuralThreshold = 64;

  void _tryStructuralValues(Clue clue, Entry entry, void Function() recurse) {
    final values = _clueValues[clue.id]!;
    final mappedValues = _mappedValues[clue.id]!;
    final entryValues = entry.possibleValues;

    final clueAllowed = <int>{};
    final entryAllowed = <int>{};
    for (var index = 0; index < values.length; index++) {
      final entryValue = mappedValues[index];
      if (entryValue.toString().length != entry.length) continue;
      if (entryValues != null && !entryValues.contains(entryValue)) continue;
      clueAllowed.add(values[index]);
      entryAllowed.add(entryValue);
    }
    if (clueAllowed.isEmpty) return;

    final mark = problem.domains.trail.mark;
    final clueChanged = problem.domains.set(clue, clueAllowed);
    final entryChanged = problem.domains.set(entry, entryAllowed);

    if (!clueChanged && !entryChanged) {
      problem.domains.undoTo(mark);
      recurse();
      return;
    }

    if (problem.propagate()) {
      recurse();
    }

    problem.domains.undoTo(mark);
  }

  /// Counts one mapping node and stops the search when [maxNodes] is reached.
  void _countNode() {
    _nodes++;
    problem.statistics.mappingBacktrackingNodes++;
    final limit = maxNodes;
    if (limit != null && _nodes >= limit) {
      _nodeLimitReached = true;
      _stopped = true;
    }
  }

  /// Propagates once for the complete mapping and then runs the value search
  /// for anything that is still undecided.
  void _finishMapping() {
    final mark = problem.domains.trail.mark;
    if (problem.propagate()) {
      _solveValues();
    }
    problem.domains.undoTo(mark);
  }

  void _solveValues() {
    problem.search(
      stopAfterFirst: false,
      accept: () {
        final solution = MappingSolution(
          values: _singletonValues(),
          clueEntries: _currentMapping(),
        );
        _solutions.add(solution);
        problem.statistics.mappingSolutionsFound++;
        _stopped = stopAfterFirst || (accept != null && !accept!(solution));
        return !_stopped;
      },
    );
  }

  Map<String, int> _singletonValues() {
    final values = <String, int>{};
    for (final expressable in problem.domains.expressables) {
      final possibleValues = expressable.possibleValues;
      if (possibleValues != null && possibleValues.length == 1) {
        values[expressable.id] = possibleValues.single;
      }
    }
    return values;
  }

  Map<String, String> _currentMapping() {
    return {
      for (final clue in problem.puzzle.clues.values)
        if (clue.entry != null) clue.id: clue.entry!.id,
    };
  }

  bool _compatible(Clue clue, Entry entry) {
    final hasHint = PuzzleDefinition.clueHasOrientationHint(clue.id);
    final matchAcross = hasHint && (clue.id.startsWith('A') || clue.id.endsWith('A'));
    final matchDown = hasHint && (clue.id.startsWith('D') || clue.id.endsWith('D'));
    final allowAcross = matchAcross || (!matchAcross && !matchDown);
    final allowDown = matchDown || (!matchAcross && !matchDown);

    if (!(allowAcross && entry.orientation == EntryOrientation.across ||
        allowDown && entry.orientation == EntryOrientation.down)) {
      return false;
    }
    if (clue.length != null && clue.length != entry.length) return false;

    final mappedValues = _mappedValues[clue.id] ?? const <int>[];
    final entryValues = entry.possibleValues;
    if (entryValues != null) {
      return mappedValues.any(entryValues.contains);
    }
    return mappedValues.any((value) => value.toString().length == entry.length);
  }

  /// True when [value] is compatible with every intersecting entry's domain.
  ///
  /// This is a cheap digit-level forward check: it uses the possible digits at
  /// each cell, not just solved entries.
  bool _isValueCompatible(Entry entry, int value) {
    final grid = _gridByEntry.putIfAbsent(entry.id, () => _findGrid(entry));
    if (grid == null) return true;
    final text = value.toString();
    for (var index = 0; index < entry.length && index < text.length; index++) {
      final digit = text.codeUnitAt(index) - 48;
      final (row, col) = _cellOf(entry, index);
      if (row < 0 || row >= grid.rows || col < 0 || col >= grid.cols) continue;
      final cell = grid.cells[row][col];
      final Entry? other;
      final int otherIndex;
      switch (entry.orientation) {
        case EntryOrientation.across:
          other = cell.downEntry ?? cell.upEntry;
          otherIndex = cell.downEntry != null ? cell.downIndex : cell.upIndex;
        case EntryOrientation.down:
        case EntryOrientation.up:
          other = cell.acrossEntry;
          otherIndex = cell.acrossIndex;
      }
      if (other == null || other.id == entry.id) continue;
      final otherValues = other.possibleValues;
      if (otherValues == null || otherValues.isEmpty) continue;
      if (otherValues.length == 1) {
        if (_digitAt(otherValues.single, otherIndex) != digit) return false;
        continue;
      }
      final digits = _possibleDigits(other);
      if (digits == null || otherIndex < 0 || otherIndex >= digits.length) continue;
      if (!digits[otherIndex].contains(digit)) return false;
    }
    return true;
  }

  static (int, int) _cellOf(Entry entry, int index) {
    return switch (entry.orientation) {
      EntryOrientation.across => (entry.row, entry.col + index),
      EntryOrientation.down => (entry.row + index, entry.col),
      EntryOrientation.up => (entry.row - index, entry.col),
    };
  }

  static int _digitAt(int value, int index) {
    final text = value.toString();
    return index >= 0 && index < text.length ? text.codeUnitAt(index) - 48 : -1;
  }

  /// Possible digits per position for an entry, cached by domain identity.
  final Map<Set<int>, List<Set<int>>> _digitCache = {};

  List<Set<int>>? _possibleDigits(Entry entry) {
    final values = entry.possibleValues;
    if (values == null || values.isEmpty) return null;
    final cached = _digitCache[values];
    if (cached != null) return cached;
    final digits = List.generate(entry.length, (_) => <int>{});
    for (final value in values) {
      final text = value.toString();
      for (var index = 0; index < entry.length && index < text.length; index++) {
        digits[index].add(text.codeUnitAt(index) - 48);
      }
    }
    if (_digitCache.length > 5000) _digitCache.clear();
    _digitCache[values] = digits;
    return digits;
  }

  Grid? _findGrid(Entry entry) {
    for (final grid in problem.puzzle.grids.values) {
      if (entry.row < 0 || entry.row >= grid.rows) continue;
      if (entry.col < 0 || entry.col >= grid.cols) continue;
      final cell = grid.cells[entry.row][entry.col];
      final resident = switch (entry.orientation) {
        EntryOrientation.across => cell.acrossEntry,
        EntryOrientation.down => cell.downEntry,
        EntryOrientation.up => cell.upEntry,
      };
      if (resident?.id == entry.id) return grid;
    }
    return null;
  }

  /// Orders entries so that intersecting entries are processed together. This
  /// is the grouping the legacy entry-priority search uses.
  List<Entry> _orderEntries(List<Entry> entries) {
    final byGrid = <Grid?, List<Entry>>{};
    for (final entry in entries) {
      final grid = _gridByEntry.putIfAbsent(entry.id, () => _findGrid(entry));
      byGrid.putIfAbsent(grid, () => []).add(entry);
    }

    final groups = <List<Entry>>[];
    for (final group in byGrid.values) {
      final adjacency = <Entry, Set<Entry>>{
        for (final entry in group) entry: <Entry>{},
      };
      for (var i = 0; i < group.length; i++) {
        for (var j = i + 1; j < group.length; j++) {
          if (group[i].intersects(group[j])) {
            adjacency[group[i]]!.add(group[j]);
            adjacency[group[j]]!.add(group[i]);
          }
        }
      }

      final visited = <Entry>{};
      for (final entry in group) {
        if (visited.contains(entry)) continue;
        final component = <Entry>[];
        final pending = <Entry>[entry];
        while (pending.isNotEmpty) {
          final next = pending.removeLast();
          if (!visited.add(next)) continue;
          component.add(next);
          pending.addAll(adjacency[next]!);
        }
        groups.add(component);
      }
    }

    groups.sort((a, b) => b.length.compareTo(a.length));
    return [for (final group in groups) ...group];
  }
}
