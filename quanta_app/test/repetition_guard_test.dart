import 'package:flutter_test/flutter_test.dart';
import 'package:quanta_app/domain/repetition_guard.dart';

void main() {
  const phrase = 'and it was the first conflict in which the allies fought, ';

  group('endsInRepetitionLoop', () {
    test('should flag text whose tail repeats the same phrase three times', () {
      expect(endsInRepetitionLoop('The Korean War began in 1950, ${phrase * 3}'), isTrue);
    });

    test('should not flag normal prose, short repeats or a phrase said twice', () {
      expect(endsInRepetitionLoop('The Korean War lasted from 1950 to 1953 and ended in an armistice.'), isFalse);
      expect(endsInRepetitionLoop('| a | b |\n|---|---|---|---|---|---|---|---|---|'), isFalse);
      expect(endsInRepetitionLoop('Intro. ${phrase * 2}'), isFalse);
    });

    test('should not flag a wide table separator built from a short unit', () {
      expect(endsInRepetitionLoop('| h |\n|${'---|' * 15}'), isFalse);
    });
  });

  group('trimRepetitionLoop', () {
    test('should keep one copy of the repeated phrase', () {
      expect(trimRepetitionLoop('Intro. ${phrase * 4}'), 'Intro. ${phrase.trimRight()}');
    });
  });
}
