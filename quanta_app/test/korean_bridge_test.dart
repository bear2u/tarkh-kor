import 'package:flutter_test/flutter_test.dart';
import 'package:quanta_app/domain/korean_bridge.dart';

void main() {
  group('containsHangul', () {
    test('should detect Korean syllables in a prompt', () {
      expect(containsHangul('해시맵 설명해 줘'), isTrue);
    });

    test('should ignore prompts without Korean', () {
      expect(containsHangul('Explain a hash map. 漢字 かな'), isFalse);
    });
  });

  group('translateMarkdown', () {
    Future<List<String>> upper(List<String> parts) async =>
        [for (final p in parts) p.toUpperCase()];
    Future<List<String>> bracket(List<String> parts) async =>
        [for (final p in parts) '[$p]'];

    test('should translate each prose line and keep blank lines', () async {
      final out = await translateMarkdown('first line\n\nsecond line', upper);
      expect(out, 'FIRST LINE\n\nSECOND LINE');
    });

    test('should keep fenced code blocks untouched', () async {
      const md = 'use this:\n```python\nprint("hi")\n```\ndone';
      final out = await translateMarkdown(md, upper);
      expect(out, 'USE THIS:\n```python\nprint("hi")\n```\nDONE');
    });

    test('should keep heading, list and quote markers out of translation', () async {
      const md = '## Title\n- item\n  * nested\n1. step\n> quote';
      final out = await translateMarkdown(md, bracket);
      expect(out, '## [Title]\n- [item]\n  * [nested]\n1. [step]\n> [quote]');
    });

    test('should keep inline code spans untouched', () async {
      const md = '- Call `map.get(k)` to read, then `put`';
      final out = await translateMarkdown(md, bracket);
      expect(out, '- [Call ]`map.get(k)`[ to read, then ]`put`');
    });
  });
}
