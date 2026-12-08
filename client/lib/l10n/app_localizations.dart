import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
  ];

  /// アプリ名
  ///
  /// In ja, this message translates to:
  /// **'itcertexam'**
  String get appTitle;

  /// No description provided for @languageLabel.
  ///
  /// In ja, this message translates to:
  /// **'言語'**
  String get languageLabel;

  /// No description provided for @languageJa.
  ///
  /// In ja, this message translates to:
  /// **'日本語'**
  String get languageJa;

  /// No description provided for @languageEn.
  ///
  /// In ja, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @navHome.
  ///
  /// In ja, this message translates to:
  /// **'ホーム'**
  String get navHome;

  /// No description provided for @navReview.
  ///
  /// In ja, this message translates to:
  /// **'復習'**
  String get navReview;

  /// No description provided for @navProfile.
  ///
  /// In ja, this message translates to:
  /// **'プロフィール'**
  String get navProfile;

  /// No description provided for @comingSoon.
  ///
  /// In ja, this message translates to:
  /// **'準備中'**
  String get comingSoon;

  /// No description provided for @daysToExam.
  ///
  /// In ja, this message translates to:
  /// **'試験まで{days}日'**
  String daysToExam(int days);

  /// No description provided for @continueLabel.
  ///
  /// In ja, this message translates to:
  /// **'続きから'**
  String get continueLabel;

  /// No description provided for @continueReview.
  ///
  /// In ja, this message translates to:
  /// **'＋復習{count}問'**
  String continueReview(int count);

  /// No description provided for @legendMastery.
  ///
  /// In ja, this message translates to:
  /// **'習熟度'**
  String get legendMastery;

  /// No description provided for @legendReview.
  ///
  /// In ja, this message translates to:
  /// **'復習時期'**
  String get legendReview;

  /// No description provided for @legendLocked.
  ///
  /// In ja, this message translates to:
  /// **'未解放'**
  String get legendLocked;

  /// No description provided for @chapterTitle.
  ///
  /// In ja, this message translates to:
  /// **'{number}. {title}'**
  String chapterTitle(int number, String title);

  /// No description provided for @progressPercent.
  ///
  /// In ja, this message translates to:
  /// **'{percent}%'**
  String progressPercent(int percent);

  /// No description provided for @notStarted.
  ///
  /// In ja, this message translates to:
  /// **'未開始'**
  String get notStarted;

  /// No description provided for @sectionsToBadge.
  ///
  /// In ja, this message translates to:
  /// **'バッジまであと{count}節'**
  String sectionsToBadge(int count);

  /// No description provided for @recommended.
  ///
  /// In ja, this message translates to:
  /// **'おすすめ'**
  String get recommended;

  /// No description provided for @masteryLevel.
  ///
  /// In ja, this message translates to:
  /// **'習熟度 {level}/{max}'**
  String masteryLevel(int level, int max);

  /// No description provided for @loadError.
  ///
  /// In ja, this message translates to:
  /// **'読み込めませんでした'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In ja, this message translates to:
  /// **'再試行'**
  String get retry;

  /// No description provided for @practiceClose.
  ///
  /// In ja, this message translates to:
  /// **'閉じる'**
  String get practiceClose;

  /// No description provided for @practiceProgress.
  ///
  /// In ja, this message translates to:
  /// **'{current} / {total}'**
  String practiceProgress(int current, int total);

  /// No description provided for @practiceNoQuestions.
  ///
  /// In ja, this message translates to:
  /// **'この節の問題は準備中です'**
  String get practiceNoQuestions;

  /// No description provided for @practiceCorrect.
  ///
  /// In ja, this message translates to:
  /// **'正解'**
  String get practiceCorrect;

  /// No description provided for @practiceIncorrect.
  ///
  /// In ja, this message translates to:
  /// **'不正解'**
  String get practiceIncorrect;

  /// No description provided for @practiceExplanation.
  ///
  /// In ja, this message translates to:
  /// **'解説'**
  String get practiceExplanation;

  /// No description provided for @practiceChoiceExplanations.
  ///
  /// In ja, this message translates to:
  /// **'各選択肢の解説'**
  String get practiceChoiceExplanations;

  /// No description provided for @practiceNext.
  ///
  /// In ja, this message translates to:
  /// **'次へ'**
  String get practiceNext;

  /// No description provided for @practiceSeeResults.
  ///
  /// In ja, this message translates to:
  /// **'結果を見る'**
  String get practiceSeeResults;

  /// No description provided for @practiceAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'正答率'**
  String get practiceAccuracy;

  /// No description provided for @practiceScore.
  ///
  /// In ja, this message translates to:
  /// **'{total}問中{correct}問正解'**
  String practiceScore(int correct, int total);

  /// No description provided for @practiceReview.
  ///
  /// In ja, this message translates to:
  /// **'見直し'**
  String get practiceReview;

  /// No description provided for @practiceQuestionNumber.
  ///
  /// In ja, this message translates to:
  /// **'問{number}'**
  String practiceQuestionNumber(int number);

  /// No description provided for @practiceYourAnswer.
  ///
  /// In ja, this message translates to:
  /// **'あなたの答え'**
  String get practiceYourAnswer;

  /// No description provided for @practiceCorrectAnswer.
  ///
  /// In ja, this message translates to:
  /// **'正解'**
  String get practiceCorrectAnswer;

  /// No description provided for @practiceRetry.
  ///
  /// In ja, this message translates to:
  /// **'もう一度'**
  String get practiceRetry;

  /// No description provided for @practiceBackHome.
  ///
  /// In ja, this message translates to:
  /// **'ホームへ戻る'**
  String get practiceBackHome;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
