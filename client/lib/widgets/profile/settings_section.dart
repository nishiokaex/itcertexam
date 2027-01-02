import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/exam.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/content_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/settings_provider.dart';
import '../../settings/app_settings.dart';
import '../../theme/app_colors.dart';
import '../option_row.dart';
import 'section_heading.dart';

/// 言語と学習履歴の削除。テーマは持たない（ダークテーマは初版に入れない）。
class SettingsSection extends ConsumerWidget {
  const SettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selected =
        ref.watch(settingsProvider).value?.language ?? AppLanguage.system;
    final exam = ref.watch(examContentProvider).value?.exam;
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
          OptionRow(
            label: labels[language]!,
            selected: language == selected,
            onTap: () =>
                ref.read(settingsProvider.notifier).setLanguage(language),
          ),
        const Divider(),
        _DeleteHistoryRow(
          // 試験を読めていない間は、消す対象が決まらない。
          onTap: exam == null ? null : () => _confirmDelete(context, ref, exam),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Exam exam,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _DeleteHistoryDialog(
        examTitle: exam.title.resolve(lang, exam.languages),
      ),
    );
    if (confirmed != true) return;
    await ref.read(progressProvider(exam.id).notifier).clear();
    messenger.showSnackBar(SnackBar(content: Text(l10n.historyDeleted)));
  }
}

class _DeleteHistoryRow extends StatelessWidget {
  const _DeleteHistoryRow({required this.onTap});

  final VoidCallback? onTap;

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
  const _DeleteHistoryDialog({required this.examTitle});

  final String examTitle;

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
      content: Text(l10n.historyDeleteBody(examTitle)),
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
