import 'dart:math';

import 'clue.dart';
import 'entry.dart';
import 'expressable.dart';

/// The value range an expression should use when evaluating [expressable].
///
/// Entries longer than five digits have no materialised `possibleValues` set,
/// so [Expressable.min] and [Expressable.max] are null. Falling back to a
/// fixed 1..99999 range silently excludes valid six- and seven-digit results.
/// Use the declared length in that case.
({int min, int max}) expressionRange(Expressable expressable) {
  final length = expressable.useLengthRange
      ? expressable is Entry
          ? expressable.length
          : expressable is Clue
              ? expressable.length
              : null
      : null;

  if (length != null) {
    return (
      min: expressable.min ?? pow(10, length - 1).toInt(),
      max: expressable.max ?? pow(10, length).toInt() - 1,
    );
  }

  return (
    min: expressable.min ?? 1,
    max: expressable.max ?? 99999,
  );
}
