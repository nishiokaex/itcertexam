import 'package:flutter/widgets.dart';

import '../progress/day.dart';

/// 表示言語の選択。[system] は端末の言語に従う。
enum AppLanguage {
  system(null),
  ja(Locale('ja')),
  en(Locale('en'));

  const AppLanguage(this.locale);

  /// null なら端末の言語。
  final Locale? locale;
}

/// アプリ全体の設定。学習データとは別に保存するので、履歴を消しても残る。
/// 不変で、更新は新しい値を返す。
class AppSettings {
  const AppSettings({
    this.language = AppLanguage.system,
    this.examDates = const {},
  });

  static const defaults = AppSettings();

  final AppLanguage language;

  /// 試験IDごとの試験日。無ければ未設定。
  final Map<String, Day> examDates;

  AppSettings withLanguage(AppLanguage language) =>
      AppSettings(language: language, examDates: examDates);

  /// [day] が null なら試験日を消す。
  AppSettings withExamDate(String examId, Day? day) => AppSettings(
    language: language,
    examDates: {
      for (final MapEntry(:key, :value) in examDates.entries)
        if (key != examId) key: value,
      examId: ?day,
    },
  );
}
