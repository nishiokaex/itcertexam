import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../practice/practice_session.dart';
import '../../providers/progress_provider.dart';
import '../../providers/review_provider.dart';
import '../../screens/practice_screen.dart';
import '../../theme/app_colors.dart';

/// 「ブックマーク（n）」の見出しと一覧。行のタップでその1問、「まとめて解く」で全部を解く。
class BookmarkList extends ConsumerWidget {
  const BookmarkList({super.key, required this.bookmarks});

  final List<BookmarkEntry> bookmarks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.bookmarkHeading(bookmarks.length),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (bookmarks.isNotEmpty)
              TextButton(
                onPressed: () =>
                    PracticeScreen.open(context, const BookmarkTarget()),
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: AppColors.primary,
                ),
                child: Text(
                  l10n.bookmarkSolveAll,
                  style: const TextStyle(fontSize: 14),
                ),
              )
            else
              const SizedBox(height: 44),
          ],
        ),
        if (bookmarks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              l10n.bookmarkEmpty,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        for (final entry in bookmarks) ...[
          const Divider(),
          InkWell(
            onTap: () =>
                PracticeScreen.open(context, BookmarkTarget(entry.questionId)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            entry.sectionTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => ref
                        .read(progressProvider.notifier)
                        .toggleBookmark(entry.questionId),
                    tooltip: l10n.bookmarkRemove,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    icon: const Icon(Icons.flag, color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
