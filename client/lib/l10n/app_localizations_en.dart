// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'itcertexam';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageJa => '日本語';

  @override
  String get languageEn => 'English';

  @override
  String get languageSystem => 'Device language';

  @override
  String get navHome => 'Home';

  @override
  String get navReview => 'Review';

  @override
  String get navProfile => 'Profile';

  @override
  String daysToExam(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days to exam',
      one: '1 day to exam',
    );
    return '$_temp0';
  }

  @override
  String get continueLabel => 'Continue';

  @override
  String continueReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count review questions',
      one: '+1 review question',
    );
    return '$_temp0';
  }

  @override
  String get legendMastery => 'Mastery';

  @override
  String get legendReview => 'Review due';

  @override
  String get legendLocked => 'Locked';

  @override
  String chapterTitle(int number, String title) {
    return '$number. $title';
  }

  @override
  String progressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get notStarted => 'Not started';

  @override
  String sectionsToBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sections to badge',
      one: '1 section to badge',
    );
    return '$_temp0';
  }

  @override
  String get recommended => 'Recommended';

  @override
  String masteryLevel(int level, int max) {
    return 'Mastery $level/$max';
  }

  @override
  String get loadError => 'Couldn\'t load the content';

  @override
  String get retry => 'Retry';

  @override
  String get practiceClose => 'Close';

  @override
  String practiceProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get practiceNoQuestions =>
      'Questions for this section are coming soon';

  @override
  String get practiceCorrect => 'Correct';

  @override
  String get practiceIncorrect => 'Incorrect';

  @override
  String get practiceExplanation => 'Explanation';

  @override
  String get practiceChoiceExplanations => 'About each choice';

  @override
  String get practiceNext => 'Next';

  @override
  String get practiceSeeResults => 'See results';

  @override
  String get practiceAccuracy => 'Accuracy';

  @override
  String practiceScore(int correct, int total) {
    return '$correct of $total correct';
  }

  @override
  String get practiceReview => 'Review answers';

  @override
  String practiceQuestionNumber(int number) {
    return 'Q$number';
  }

  @override
  String get practiceYourAnswer => 'Your answer';

  @override
  String get practiceCorrectAnswer => 'Correct answer';

  @override
  String get practiceRetry => 'Try again';

  @override
  String get practiceBackHome => 'Back to home';

  @override
  String get practiceBackReview => 'Back to review';

  @override
  String get bookmarkAdd => 'Add bookmark';

  @override
  String get bookmarkRemove => 'Remove bookmark';

  @override
  String get reviewTitle => 'Review';

  @override
  String reviewTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions to review',
      one: '1 question to review',
    );
    return '$_temp0';
  }

  @override
  String get reviewWrongTitle => 'Missed questions';

  @override
  String get reviewWrongHint =>
      'Stay until you answer correctly twice in a row';

  @override
  String get reviewDueTitle => 'Sections due for review';

  @override
  String get reviewDueHint =>
      'Each section clears when you reach the pass mark';

  @override
  String get reviewNoQuestions => 'Nothing to review';

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
    );
    return '$_temp0';
  }

  @override
  String get reviewNone => 'None';

  @override
  String get reviewSolve => 'Practice';

  @override
  String bookmarkHeading(int count) {
    return 'Bookmarks ($count)';
  }

  @override
  String get bookmarkSolveAll => 'Practice all';

  @override
  String get bookmarkEmpty => 'Tap the flag on a question to save it for later';

  @override
  String get examSelectTitle => 'Exam to study';

  @override
  String examSwitcherLabel(String exam) {
    return 'Exam to study, $exam';
  }

  @override
  String get examToday => 'Exam today';

  @override
  String get profileExamDate => 'Exam date';

  @override
  String get examDateNotSet => 'Not set';

  @override
  String get examDateSet => 'Set';

  @override
  String get examDateChange => 'Change';

  @override
  String get examDateClear => 'Clear exam date';

  @override
  String get examDatePassed => 'Exam date has passed';

  @override
  String get examDatePickerHelp => 'Select exam date';

  @override
  String examDateValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get profileBadges => 'Chapter badges';

  @override
  String get badgeEarned => 'Earned';

  @override
  String get badgeNotEarned => 'Not earned';

  @override
  String get profileSettings => 'Settings';

  @override
  String get historyDelete => 'Delete study history';

  @override
  String get historyDeleteHint =>
      'Clears mastery, badges and more for the current exam';

  @override
  String get historyDeleteTitle => 'Delete study history?';

  @override
  String historyDeleteBody(String exam) {
    return 'Mastery, chapter badges, missed questions, answer history and bookmarks for \"$exam\" will all go back to their initial state. Your streak, exam date and language settings stay. This can\'t be undone.';
  }

  @override
  String get historyDeleteCancel => 'Cancel';

  @override
  String get historyDeleteConfirm => 'Delete';

  @override
  String get historyDeleted => 'Study history deleted';

  @override
  String languageSwitchTo(String language) {
    return 'Switch language to $language';
  }

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-day streak',
      one: '1-day streak',
    );
    return '$_temp0';
  }

  @override
  String get chapterBadgeEarned => 'Badge earned';

  @override
  String practiceProgressLabel(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String reviewSolveGroup(String title) {
    return 'Solve $title';
  }
}
