import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/localized_text.dart';

void main() {
  const text = LocalizedText({'ja': '試験', 'en': 'Exam'});

  test('指定した言語の本文を返す', () {
    expect(text.resolve('en', ['ja', 'en']), 'Exam');
    expect(text.resolve('ja', ['ja', 'en']), '試験');
  });

  test('指定した言語が無ければフォールバック言語の先頭で返す', () {
    expect(text.resolve('fr', ['ja', 'en']), '試験');
    expect(text.resolve('fr', ['en', 'ja']), 'Exam');
  });

  test('先頭のフォールバック言語も無ければ次の言語で返す', () {
    expect(
      const LocalizedText({'en': 'Exam'}).resolve('fr', ['ja', 'en']),
      'Exam',
    );
  });

  test('どの言語も無ければ StateError', () {
    expect(() => text.resolve('fr', ['de']), throwsStateError);
  });

  test('fromJson は文字列以外の値を FormatException にする', () {
    expect(
      () => LocalizedText.fromJson({
        'title': {'ja': 1},
      }, 'title'),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('title.ja'),
        ),
      ),
    );
  });
}
