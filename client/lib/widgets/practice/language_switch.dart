import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/settings_provider.dart';
import '../../settings/app_settings.dart';
import '../../theme/app_colors.dart';
import '../../theme/large_text.dart';

/// もう一方の言語の名前を出し、タップでアプリの表示言語をその言語に変える。
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final (target, label) = Localizations.localeOf(context).languageCode == 'ja'
        ? (AppLanguage.en, l10n.languageEn)
        : (AppLanguage.ja, l10n.languageJa);
    final switchLanguage = l10n.languageSwitchTo(label);
    void onPressed() => ref.read(settingsProvider.notifier).setLanguage(target);
    // 文字が大きいと言語名が収まらないので、アイコンだけにする（読み上げは同じ）。
    if (isLargeText(context)) {
      return IconButton(
        onPressed: onPressed,
        tooltip: switchLanguage,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        icon: const Icon(Icons.translate, color: AppColors.primary),
      );
    }
    return Semantics(
      button: true,
      label: switchLanguage,
      onTap: onPressed,
      excludeSemantics: true,
      child: TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: AppColors.primary,
        ),
        icon: const Icon(Icons.translate, size: 20),
        label: Text(label, style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}
