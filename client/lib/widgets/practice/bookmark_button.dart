import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/content_provider.dart';
import '../../providers/progress_provider.dart';
import '../../theme/app_colors.dart';

/// 問題のブックマークの旗。付いているときは青（黄は復習の意味に使う）。タップで付け外しする。
class BookmarkButton extends ConsumerWidget {
  const BookmarkButton({super.key, required this.questionId});

  final String questionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // 問題が出ていれば試験は読み込み済み。
    final examId = ref.watch(
      examContentProvider.select((c) => c.requireValue.exam.id),
    );
    final marked = ref.watch(
      progressProvider(examId).select(
        (p) => p.value?.bookmarkedQuestionIds.contains(questionId) ?? false,
      ),
    );
    return IconButton(
      onPressed: () => ref
          .read(progressProvider(examId).notifier)
          .toggleBookmark(questionId),
      tooltip: marked ? l10n.bookmarkRemove : l10n.bookmarkAdd,
      isSelected: marked,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      icon: const Icon(Icons.flag_outlined, color: AppColors.textSecondary),
      selectedIcon: const Icon(Icons.flag, color: AppColors.primary),
    );
  }
}
