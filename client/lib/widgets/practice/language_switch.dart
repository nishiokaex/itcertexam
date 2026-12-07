import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/locale_provider.dart';
import '../../theme/app_colors.dart';

/// もう一方の言語の名前を出し、タップでアプリの表示言語をその言語に変える。
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final (target, label) = Localizations.localeOf(context).languageCode == 'ja'
        ? ('en', l10n.languageEn)
        : ('ja', l10n.languageJa);
    return TextButton.icon(
      onPressed: () => ref.read(localeProvider.notifier).set(Locale(target)),
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: AppColors.primary,
      ),
      icon: const Icon(Icons.translate, size: 20),
      label: Text(label, style: const TextStyle(fontSize: 14)),
    );
  }
}
