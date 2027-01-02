import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../home/home_model.dart';
import '../home/node_state.dart';
import '../l10n/app_localizations.dart';
import '../providers/content_provider.dart';
import '../providers/home_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/home/chapter_tile.dart';
import '../widgets/home/continue_card.dart';
import '../widgets/home/exam_switcher.dart';
import '../widgets/home/home_header.dart';
import '../widgets/home/legend.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    return SafeArea(
      child: ref
          .watch(homeModelProvider(lang))
          .when(
            // 試験ごとに作り直し、章の開閉とスクロール位置を別の試験に引き継がない。
            data: (model) =>
                _HomeContent(key: ValueKey(model.examId), model: model),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => const _LoadError(),
          ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({super.key, required this.model});

  final HomeModel model;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeHeader(model: model),
          const SizedBox(height: 16),
          if (model.continueEntry case final entry?) ...[
            ContinueCard(entry: entry),
            const SizedBox(height: 12),
          ],
          const Legend(),
          const SizedBox(height: 8),
          const Divider(),
          for (final chapter in model.chapters)
            ChapterTile(
              key: ValueKey(chapter.number),
              chapter: chapter,
              initiallyExpanded: chapter.sections.any(
                (s) => s.state is Recommended,
              ),
            ),
        ],
      ),
    );
  }
}

/// 試験データを読めないとき。試験の一覧を読めていれば、別の試験に切り替えられる。
class _LoadError extends ConsumerWidget {
  const _LoadError();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final examId = ref.watch(selectedExamIdProvider).value;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.loadError,
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => reloadExams(ref),
            child: Text(l10n.retry),
          ),
          if (examId != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ExamSwitcher(examId: examId),
            ),
          ],
        ],
      ),
    );
  }
}
