import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/features/classes/domain/services/class_code.dart';

void main() {
  test('finds the code in what was typed, scanned or opened', () {
    for (final text in [
      'K7PM4QX',
      ' k7pm 4qx ',
      'k7p-m4qx',
      'codingo://join/K7PM4QX',
      'https://codingo.example/join/k7pm4qx',
      'https://codingo.example/join/K7PM4QX/?from=qr',
    ]) {
      expect(classCodeIn(text), 'K7PM4QX', reason: text);
    }
  });

  test('refuses anything else', () {
    for (final text in [
      '',
      'abc',
      'https://codingo.example/',
      'https://codingo.example/join/',
      'https://example.com/K7PM4QX',
      'WIFI:S:home;P:secret/1;;',
      'hello world!',
    ]) {
      expect(classCodeIn(text), isNull, reason: text);
    }
  });
}
