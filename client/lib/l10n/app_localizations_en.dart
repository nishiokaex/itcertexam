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
  String get navHome => 'Home';

  @override
  String get navReview => 'Review';

  @override
  String get navProfile => 'Profile';

  @override
  String get comingSoon => 'Coming soon';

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
}
