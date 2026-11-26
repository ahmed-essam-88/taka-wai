import 'package:flutter_test/flutter_test.dart';
import 'package:taka_wai/core/l10n/strings.dart';
import 'package:taka_wai/features/academy/domain/academy_content.dart';
import 'package:flutter/material.dart';

void main() {
  test('Arabic and English have the same keys', () {
    expect(arStrings.keys.toSet(), enStrings.keys.toSet());
  });
  test('no empty strings', () {
    for (final e in [...arStrings.entries, ...enStrings.entries]) {
      expect(e.value.trim().isNotEmpty, isTrue, reason: e.key);
    }
  });
  test('digits follow language', () {
    expect(L(const Locale('ar')).n(12.5), '١٢٫٥');
    expect(L(const Locale('en')).n(12.5), '12.5');
    expect(L(const Locale('en')).n(3.0), '3');
  });
  test('missing key falls back to key name, args are replaced', () {
    expect(L(const Locale('en')).t('nope'), 'nope');
    expect(L(const Locale('en')).f('dash_target_left', {'v': '5'}), '5 kWh left');
  });
  test('quiz content is consistent', () {
    expect(lessons.length, greaterThanOrEqualTo(5));
    for (final ls in lessons) {
      expect(ls.quiz.length, 3);
      for (final q in ls.quiz) {
        expect(q.correct, inInclusiveRange(0, q.options.length - 1), reason: ls.id);
        expect(q.question.ar.isNotEmpty && q.question.en.isNotEmpty, isTrue);
      }
    }
  });
}
