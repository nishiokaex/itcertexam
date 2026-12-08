import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/locale_provider.dart';
import 'package:itcertexam/providers/settings_provider.dart';
import 'package:itcertexam/settings/app_settings.dart';
import 'package:itcertexam/settings/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../home/fixtures.dart';
import '../preferences.dart';

/// アプリを起動し直すたびに、新しい ProviderContainer で同じ保存先を開く。
ProviderContainer _launch({String examId = 'test'}) {
  final container = ProviderContainer(
    overrides: [
      examContentProvider.overrideWith(
        (ref) async => ExamContent(
          exam: examWith([1], id: examId),
          questions: const [],
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// [failing] の間、保存だけ失敗する保存先。
base class _FailingSave extends InMemorySharedPreferencesAsync {
  _FailingSave() : super.empty();

  bool failing = true;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) {
    if (failing) throw Exception('disk full');
    return super.setString(key, value, options);
  }
}

void main() {
  setUp(useInMemoryPreferences);

  test('保存が無ければ端末の言語に従い、試験日は無い', () async {
    final container = _launch();
    final settings = await container.read(settingsProvider.future);
    expect(settings.language, AppLanguage.system);
    expect(container.read(localeProvider), isNull);
    expect(await container.read(examDateProvider.future), isNull);
  });

  test('言語を選ぶと表示言語になり、再起動後も残る', () async {
    final first = _launch();
    await first.read(settingsProvider.future);
    await first.read(settingsProvider.notifier).setLanguage(AppLanguage.en);
    expect(first.read(localeProvider)!.languageCode, 'en');

    final restarted = _launch();
    await restarted.read(settingsProvider.future);
    expect(restarted.read(localeProvider)!.languageCode, 'en');

    await restarted
        .read(settingsProvider.notifier)
        .setLanguage(AppLanguage.system);
    final again = _launch();
    await again.read(settingsProvider.future);
    expect(again.read(localeProvider), isNull);
  });

  test('試験日を設定すると再起動後も残り、消すと無くなる', () async {
    final first = _launch();
    first.listen(examDateProvider, (_, _) {});
    await first
        .read(settingsProvider.notifier)
        .setExamDate('test', const Day(2027, 1, 31));
    expect(await first.read(examDateProvider.future), const Day(2027, 1, 31));

    final restarted = _launch();
    expect(
      await restarted.read(examDateProvider.future),
      const Day(2027, 1, 31),
    );

    await restarted.read(settingsProvider.notifier).setExamDate('test', null);
    expect(await _launch().read(examDateProvider.future), isNull);
  });

  test('試験日は試験IDごとに分かれ、言語を変えても残る', () async {
    final first = _launch();
    final notifier = first.read(settingsProvider.notifier);
    await notifier.setExamDate('test', const Day(2027, 1, 31));
    await notifier.setExamDate('other', const Day(2027, 3, 1));
    await notifier.setLanguage(AppLanguage.ja);

    expect(
      await _launch().read(examDateProvider.future),
      const Day(2027, 1, 31),
    );
    expect(
      await _launch(examId: 'other').read(examDateProvider.future),
      const Day(2027, 3, 1),
    );
    expect(await _launch(examId: 'new').read(examDateProvider.future), isNull);
  });

  test('設定は1つのキーに保存する', () async {
    final container = _launch();
    await container.read(settingsProvider.notifier).setLanguage(AppLanguage.ja);
    final raw = await SharedPreferencesAsync().getString(SettingsStore.key);
    expect(SettingsStore.key, 'itcertexam.settings');
    expect(raw, contains('"language":"ja"'));
  });

  test('壊れた保存データは既定値で始まり、次の保存で直る', () async {
    useInMemoryPreferences(settings: '{"version": 1, broken');
    final container = _launch();
    expect(
      (await container.read(settingsProvider.future)).language,
      AppLanguage.system,
    );
    expect(container.read(localeProvider), isNull);

    await container.read(settingsProvider.notifier).setLanguage(AppLanguage.en);
    final restarted = _launch();
    await restarted.read(settingsProvider.future);
    expect(restarted.read(localeProvider)!.languageCode, 'en');
  });

  test('保存に失敗しても画面の状態は進み、次の保存で書き直される', () async {
    final disk = _FailingSave();
    SharedPreferencesAsyncPlatform.instance = disk;
    final container = _launch();
    final notifier = container.read(settingsProvider.notifier);
    await notifier.setLanguage(AppLanguage.en);
    expect(container.read(localeProvider)!.languageCode, 'en');

    disk.failing = false;
    await notifier.setExamDate('test', const Day(2027, 1, 31));
    final restarted = _launch();
    await restarted.read(settingsProvider.future);
    expect(restarted.read(localeProvider)!.languageCode, 'en');
    expect(
      await restarted.read(examDateProvider.future),
      const Day(2027, 1, 31),
    );
  });

  test('同じ瞬間に続けて設定しても、どれも失われず保存される', () async {
    final first = _launch();
    final n = first.read(settingsProvider.notifier);
    await Future.wait([
      n.setLanguage(AppLanguage.en),
      n.setExamDate('x', const Day(2027, 1, 1)),
      n.setExamDate('y', const Day(2027, 2, 2)),
    ]);
    final restarted = _launch();
    final s = await restarted.read(settingsProvider.future);
    expect(s.language, AppLanguage.en);
    expect(s.examDates, {
      'x': const Day(2027, 1, 1),
      'y': const Day(2027, 2, 2),
    });
  });
}
