import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/progress_provider.dart';
import '../../providers/settings_provider.dart';
import '../../settings/app_settings.dart';
import '../../theme/app_colors.dart';
import 'section_heading.dart';

/// 言語と学習履歴の削除。テーマは持たない（ダークテーマは初版に入れない）。
class SettingsSection extends ConsumerWidget {
  const SettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selected =
        ref.watch(settingsProvider).value?.language ?? AppLanguage.system;
    final labels = {
      AppLanguage.system: l10n.languageSystem,
      AppLanguage.ja: l10n.languageJa,
      AppLanguage.en: l10n.languageEn,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.profileSettings),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            l10n.languageLabel,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        for (final language in AppLanguage.values)
          _LanguageOption(
            label: labels[language]!,
            selected: language == selected,
            onTap: () =>
                ref.read(settingsProvider.notifier).setLanguage(language),
          ),
        const Divider(),
        _DeleteHistoryRow(onTap: () => _confirmDelete(context, ref)),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const _DeleteHistoryDialog(),
    );
    if (confirmed != true) return;
    await ref.read(progressProvider.notifier).clear();
    messenger.showSnackBar(SnackBar(content: Text(l10n.historyDeleted)));
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    inMutuallyExclusiveGroup: true,
    checked: selected,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.check, size: 24, color: AppColors.primary),
          ],
        ),
      ),
    ),
  );
}

class _DeleteHistoryRow extends StatelessWidget {
  const _DeleteHistoryRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.historyDelete,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      l10n.historyDeleteHint,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.delete_outline,
                size: 24,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 削除の確認。赤は不正解だけに使うので、削除のボタンも青。
class _DeleteHistoryDialog extends StatelessWidget {
  const _DeleteHistoryDialog();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final buttonStyle = TextButton.styleFrom(
      minimumSize: const Size(44, 44),
      foregroundColor: AppColors.primary,
      textStyle: textTheme.labelLarge!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
    return AlertDialog(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      title: Text(l10n.historyDeleteTitle),
      // 既定の書体を残して、大きさと色だけ決める。
      titleTextStyle: textTheme.titleMedium!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
      content: Text(l10n.historyDeleteBody),
      contentTextStyle: textTheme.bodyMedium!.copyWith(
        fontSize: 14,
        color: AppColors.textPrimary,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: buttonStyle,
          child: Text(l10n.historyDeleteCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: buttonStyle,
          child: Text(l10n.historyDeleteConfirm),
        ),
      ],
    );
  }
}
