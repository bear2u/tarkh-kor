/// Lets a model that only reads English answer Korean prompts by translating
/// around it on the device.
library;

bool containsHangul(String text) => text.runes.any(_isHangul);

// Hangul Jamo, Hangul Compatibility Jamo and Hangul Syllables.
bool _isHangul(int rune) =>
    (rune >= 0x1100 && rune <= 0x11FF) ||
    (rune >= 0x3130 && rune <= 0x318F) ||
    (rune >= 0xAC00 && rune <= 0xD7A3);

typedef TranslateAll = Future<List<String>> Function(List<String> texts);

/// Translates the prose of a Markdown answer one line at a time, leaving
/// blank lines, fenced code blocks, line markers and inline code as they are.
Future<String> translateMarkdown(String text, TranslateAll translateAll) async {
  final lines = text.split('\n');
  final keep = _untranslatableLines(lines);
  final pieces = [
    for (var i = 0; i < lines.length; i++)
      keep[i] ? [_Piece(lines[i], translate: false)] : _splitLine(lines[i]),
  ];
  final prose = [
    for (final line in pieces)
      for (final piece in line)
        if (piece.translate) piece.text,
  ];
  final translated = prose.isEmpty ? const <String>[] : await translateAll(prose);
  var next = 0;
  return [
    for (final line in pieces)
      line.map((p) => p.translate ? translated[next++] : p.text).join(),
  ].join('\n');
}

class _Piece {
  const _Piece(this.text, {required this.translate});
  final String text;
  final bool translate;
}

final _prefix = RegExp(r'^\s*(?:(?:#{1,6}|[-*+]|\d+[.)]|>)\s+)*');
final _inlineCode = RegExp(r'`[^`]*`');

List<_Piece> _splitLine(String line) {
  final prefix = _prefix.matchAsPrefix(line)?.group(0) ?? '';
  final body = line.substring(prefix.length);
  final pieces = [_Piece(prefix, translate: false)];
  var at = 0;
  void prose(String text) =>
      pieces.add(_Piece(text, translate: text.trim().isNotEmpty));
  for (final code in _inlineCode.allMatches(body)) {
    prose(body.substring(at, code.start));
    pieces.add(_Piece(code.group(0)!, translate: false));
    at = code.end;
  }
  prose(body.substring(at));
  return pieces;
}

List<bool> _untranslatableLines(List<String> lines) {
  final keep = <bool>[];
  var inFence = false;
  for (final line in lines) {
    final isFence = line.trimLeft().startsWith('```');
    keep.add(isFence || inFence || line.trim().isEmpty);
    if (isFence) inFence = !inFence;
  }
  return keep;
}
