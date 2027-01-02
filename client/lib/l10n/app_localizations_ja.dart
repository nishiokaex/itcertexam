// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'itcertexam';

  @override
  String get languageLabel => '言語';

  @override
  String get languageJa => '日本語';

  @override
  String get languageEn => 'English';

  @override
  String get languageSystem => '端末設定';

  @override
  String get navHome => 'ホーム';

  @override
  String get navReview => '復習';

  @override
  String get navProfile => 'プロフィール';

  @override
  String daysToExam(int days) {
    return '試験まで$days日';
  }

  @override
  String get continueLabel => '続きから';

  @override
  String continueReview(int count) {
    return '＋復習$count問';
  }

  @override
  String get legendMastery => '習熟度';

  @override
  String get legendReview => '復習時期';

  @override
  String get legendLocked => '未解放';

  @override
  String chapterTitle(int number, String title) {
    return '$number. $title';
  }

  @override
  String progressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get notStarted => '未開始';

  @override
  String sectionsToBadge(int count) {
    return 'バッジまであと$count節';
  }

  @override
  String get recommended => 'おすすめ';

  @override
  String masteryLevel(int level, int max) {
    return '習熟度 $level/$max';
  }

  @override
  String get loadError => '読み込めませんでした';

  @override
  String get retry => '再試行';

  @override
  String get practiceClose => '閉じる';

  @override
  String practiceProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get practiceNoQuestions => 'この節の問題は準備中です';

  @override
  String get practiceCorrect => '正解';

  @override
  String get practiceIncorrect => '不正解';

  @override
  String get practiceExplanation => '解説';

  @override
  String get practiceChoiceExplanations => '各選択肢の解説';

  @override
  String get practiceNext => '次へ';

  @override
  String get practiceSeeResults => '結果を見る';

  @override
  String get practiceAccuracy => '正答率';

  @override
  String practiceScore(int correct, int total) {
    return '$total問中$correct問正解';
  }

  @override
  String get practiceReview => '見直し';

  @override
  String practiceQuestionNumber(int number) {
    return '問$number';
  }

  @override
  String get practiceYourAnswer => 'あなたの答え';

  @override
  String get practiceCorrectAnswer => '正解';

  @override
  String get practiceRetry => 'もう一度';

  @override
  String get practiceBackHome => 'ホームへ戻る';

  @override
  String get practiceBackReview => '復習へ戻る';

  @override
  String get bookmarkAdd => 'ブックマークする';

  @override
  String get bookmarkRemove => 'ブックマークを外す';

  @override
  String get reviewTitle => '復習';

  @override
  String reviewTotal(int count) {
    return '復習する問題 $count問';
  }

  @override
  String get reviewWrongTitle => '間違えた問題';

  @override
  String get reviewWrongHint => '連続2回正解するまで残ります';

  @override
  String get reviewDueTitle => '復習時期の節';

  @override
  String get reviewDueHint => '節ごとに、基準を満たすと解消します';

  @override
  String get reviewNoQuestions => '復習する問題はありません';

  @override
  String reviewCount(int count) {
    return '$count問';
  }

  @override
  String get reviewNone => 'なし';

  @override
  String get reviewSolve => '解く';

  @override
  String bookmarkHeading(int count) {
    return 'ブックマーク（$count）';
  }

  @override
  String get bookmarkSolveAll => 'まとめて解く';

  @override
  String get bookmarkEmpty => '問題画面の旗で、あとで解きたい問題を保存できます';

  @override
  String get examSelectTitle => '学習する試験';

  @override
  String examSwitcherLabel(String exam) {
    return '学習する試験、$exam';
  }

  @override
  String get examToday => '試験は今日';

  @override
  String get profileExamDate => '試験日';

  @override
  String get examDateNotSet => '未設定';

  @override
  String get examDateSet => '設定する';

  @override
  String get examDateChange => '変更';

  @override
  String get examDateClear => '試験日を消す';

  @override
  String get examDatePassed => '試験日を過ぎました';

  @override
  String get examDatePickerHelp => '試験日を選ぶ';

  @override
  String examDateValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get profileBadges => '章バッジ';

  @override
  String get badgeEarned => '獲得済み';

  @override
  String get badgeNotEarned => '未獲得';

  @override
  String get profileSettings => '設定';

  @override
  String get historyDelete => '学習履歴の削除';

  @override
  String get historyDeleteHint => '学習中の試験の習熟度、バッジなどを消します';

  @override
  String get historyDeleteTitle => '学習履歴を削除しますか？';

  @override
  String historyDeleteBody(String exam) {
    return '「$exam」の習熟度、章バッジ、間違えた問題、解答の記録、ブックマークがすべて初期状態に戻ります。ストリークと、試験日・言語の設定は残ります。この操作は元に戻せません。';
  }

  @override
  String get historyDeleteCancel => 'キャンセル';

  @override
  String get historyDeleteConfirm => '削除する';

  @override
  String get historyDeleted => '学習履歴を削除しました';

  @override
  String languageSwitchTo(String language) {
    return '表示言語を$languageに切り替える';
  }

  @override
  String streakDays(int count) {
    return '連続$count日';
  }

  @override
  String get chapterBadgeEarned => 'バッジ獲得済み';

  @override
  String practiceProgressLabel(int current, int total) {
    return '$total問中$current問目';
  }

  @override
  String reviewSolveGroup(String title) {
    return '$titleを解く';
  }
}
