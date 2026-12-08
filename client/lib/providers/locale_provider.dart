import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'settings_provider.dart';

/// アプリの表示言語。null は端末の言語に従う。設定から導く。
final localeProvider = Provider<Locale?>(
  (ref) => ref.watch(settingsProvider).value?.language.locale,
);
