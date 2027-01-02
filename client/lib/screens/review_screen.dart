import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../practice/practice_session.dart';
import '../providers/content_provider.dart';
import '../providers/review_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/review/bookmark_list.dart';
import '../widgets/review/review_group_row.dart';
import 'practice_screen.dart';

/// 復習タブ。間違えた問題、復習時期の節、ブックマークから演習を始める。
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    return SafeArea(
      child: ref
          .watch(reviewModelProvider(lang))
          .when(
            data: (model) => _ReviewContent(model: model),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppLocalizations.of(context).loadError,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => reloadExams(ref),
                    child: Text(AppLocalizations.of(context).retry),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}

class _ReviewContent extends StatelessWidget {
  const _ReviewContent({required this.model});

  final ReviewModel model;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.reviewTitle,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            l10n.reviewTotal(model.totalCount),
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const Divider(),
          ReviewGroupRow(
            icon: Icons.replay,
            title: l10n.reviewWrongTitle,
            hint: l10n.reviewWrongHint,
            count: model.wrongCount,
            onSolve: () => PracticeScreen.open(context, const WrongTarget()),
          ),
          const Divider(),
          ReviewGroupRow(
            icon: Icons.schedule,
            title: l10n.reviewDueTitle,
            hint: l10n.reviewDueHint,
            count: model.dueCount,
            onSolve: () => PracticeScreen.open(context, const DueTarget()),
          ),
          const Divider(),
          BookmarkList(examId: model.examId, bookmarks: model.bookmarks),
        ],
      ),
    );
  }
}
