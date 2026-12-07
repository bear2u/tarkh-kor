/// Spots a heavily quantized model stuck repeating the same phrase, which the
/// engine cannot prevent because it has no repetition penalty.
library;

const _minPeriod = 16;
const _maxPeriod = 400;
const _repeats = 3;

/// Whether [text] ends with one phrase of 16–400 characters repeated three times.
bool endsInRepetitionLoop(String text) => _loopPeriod(text) != null;

/// Drops the extra copies of a looping tail, keeping the phrase once.
String trimRepetitionLoop(String text) {
  final period = _loopPeriod(text);
  if (period == null) return text;
  var end = text.length;
  final unit = text.substring(end - period);
  while (end >= 2 * period &&
      text.substring(end - 2 * period, end - period) == unit) {
    end -= period;
  }
  return text.substring(0, end).trimRight();
}

int? _loopPeriod(String text) {
  final n = text.length;
  for (var p = _minPeriod; p <= _maxPeriod && p * _repeats <= n; p++) {
    if (_isPeriodicTail(text, p) && !_unitHasShortPeriod(text, p)) return p;
  }
  return null;
}

// Rows such as `|---|---|` repeat a unit shorter than a phrase; they are layout, not a loop.
bool _unitHasShortPeriod(String text, int period) {
  final start = text.length - period;
  for (var q = 1; q < _minPeriod; q++) {
    if (period % q != 0) continue;
    var periodic = true;
    for (var i = start + q; i < text.length && periodic; i++) {
      periodic = text.codeUnitAt(i) == text.codeUnitAt(i - q);
    }
    if (periodic) return true;
  }
  return false;
}

bool _isPeriodicTail(String text, int period) {
  final n = text.length;
  for (var i = n - period * (_repeats - 1); i < n; i++) {
    if (text.codeUnitAt(i) != text.codeUnitAt(i - period)) return false;
  }
  return true;
}
