import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../progress/day.dart';
import '../../providers/content_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/settings_provider.dart';
import '../../theme/app_colors.dart';
import 'section_heading.dart';

/// 試験日の表示と設定。日付は日付選択で決め、消すこともできる。
class ExamDateSection extends ConsumerWidget {
  const ExamDateSection({super.key});

  /// 日付選択で選べる最後の年までの余裕。
  static const _selectableYears = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final examId = ref.watch(examContentProvider).value?.exam.id;
    final date = ref.watch(examDateProvider).value;
    // 日数の判定はホームと同じ入力に任せる。未設定でないのに日数が無ければ過ぎている。
    final snapshot = ref.watch(progressSnapshotProvider).value;
    final passed =
        date != null && snapshot != null && snapshot.daysToExam == null;
    final canEdit = examId != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.profileExamDate),
        InkWell(
          onTap: canEdit ? () => _pick(context, ref, examId, date) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    date == null
                        ? l10n.examDateNotSet
                        : l10n.examDateValue(date.toDateTime()),
                    style: TextStyle(
                      fontSize: 16,
                      color: date == null
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  date == null ? l10n.examDateSet : l10n.examDateChange,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (passed)
          Text(
            l10n.examDatePassed,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        if (date != null && canEdit)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () =>
                  ref.read(settingsProvider.notifier).setExamDate(examId, null),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
                foregroundColor: AppColors.primary,
              ),
              child: Text(
                l10n.examDateClear,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        const SizedBox(height: 8),
        const Divider(),
      ],
    );
  }

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    String examId,
    Day? current,
  ) async {
    final today = Day.fromDateTime(ref.read(clockProvider)()).toDateTime();
    final last = DateTime(today.year + _selectableYears, 12, 31);
    final initial = current?.toDateTime() ?? today;
    final picked = await showDatePicker(
      context: context,
      // 過ぎた試験日は選べる範囲の外なので、今日から選び直す。
      initialDate: initial.isBefore(today)
          ? today
          : (initial.isAfter(last) ? last : initial),
      firstDate: today,
      lastDate: last,
      currentDate: today,
      helpText: AppLocalizations.of(context).examDatePickerHelp,
    );
    if (picked == null) return;
    await ref
        .read(settingsProvider.notifier)
        .setExamDate(examId, Day.fromDateTime(picked));
  }
}
