import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/localized_text.dart';
import '../l10n/app_localizations.dart';
import '../practice/practice_session.dart';
import '../providers/content_provider.dart';
import '../providers/practice_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/practice/explanation_view.dart';
import '../widgets/practice/practice_top_bar.dart';
import '../widgets/practice/question_view.dart';
import '../widgets/practice/result_view.dart';

/// 演習（節、間違えた問題、復習時期の節、ブックマーク）。出題・解説・結果を状態に応じて切り替える。
class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key, required this.target});

  final PracticeTarget target;

  static Route<void> route(PracticeTarget target) =>
      MaterialPageRoute(builder: (_) => PracticeScreen(target: target));

  static Future<void> open(BuildContext context, PracticeTarget target) =>
      Navigator.of(context).push(route(target));

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  // Web でも扱える範囲の種。
  static const _maxSeed = 0x7fffffff;

  late final PracticeRequest _request = (
    target: widget.target,
    seed: ref.read(practiceSeedProvider).nextInt(_maxSeed),
  );

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: ref
            .watch(practiceProvider(_request))
            .when(
              data: (state) => state == null
                  ? _Message(
                      onClose: _close,
                      text: _request.target is SectionTarget
                          ? l10n.practiceNoQuestions
                          : l10n.reviewNoQuestions,
                    )
                  : _Session(state: state, request: _request, onClose: _close),
              loading: () => Column(
                children: [
                  PracticeTopBar(onClose: _close),
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              ),
              error: (_, _) => _Message(
                onClose: _close,
                text: l10n.loadError,
                action: FilledButton(
                  onPressed: () => ref.invalidate(examContentProvider),
                  child: Text(l10n.retry),
                ),
              ),
            ),
      ),
    );
  }
}

class _Session extends ConsumerWidget {
  const _Session({
    required this.state,
    required this.request,
    required this.onClose,
  });

  final PracticeState state;
  final PracticeRequest request;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(practiceProvider(request).notifier);
    // 演習が始まっていれば試験は読み込み済み。本文は表示言語で描画時に解決する。
    final languages = ref
        .watch(examContentProvider)
        .requireValue
        .exam
        .languages;
    final lang = Localizations.localeOf(context).languageCode;
    String resolve(LocalizedText text) => text.resolve(lang, languages);

    final (
      Object page,
      PracticeProgress progress,
      String? bookmarkId,
      Widget body,
      Widget bottom,
    ) = switch (state) {
      Asking(:final items, :final done, :final current) => (
        done.length,
        (current: done.length + 1, total: items.length, answered: done.length),
        current.question.id,
        QuestionView(
          item: current,
          resolve: resolve,
          onSelect: notifier.select,
        ),
        // 解説の「次へ」と同じ位置に無効のボタンを置く。下の領域の高さが変わると、
        // 「次へ」の連打が次の問題の選択肢に当たって、読む前に解答してしまう。
        // 読み上げには出さない（まだ押せない）。
        ExcludeSemantics(
          child: FilledButton(
            onPressed: null,
            style: _wideButton,
            child: Text(l10n.practiceNext),
          ),
        ),
      ),
      Explaining(:final items, :final done, :final current) && final s => (
        done.length,
        (
          current: done.length + 1,
          total: items.length,
          answered: done.length + 1,
        ),
        current.item.question.id,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QuestionView(item: current.item, answer: current, resolve: resolve),
            const SizedBox(height: 24),
            ExplanationView(answer: current, resolve: resolve),
          ],
        ),
        FilledButton(
          onPressed: notifier.next,
          style: _wideButton,
          child: Text(s.isLast ? l10n.practiceSeeResults : l10n.practiceNext),
        ),
      ),
      Finished(:final answers) && final s => (
        'finished',
        (
          current: answers.length,
          total: answers.length,
          answered: answers.length,
        ),
        null,
        ResultView(result: s, resolve: resolve),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onClose,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(
                  request.target is SectionTarget
                      ? l10n.practiceBackHome
                      : l10n.practiceBackReview,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () =>
                    Navigator.of(context)
                        .pushReplacement(PracticeScreen.route(request.target)),
                style: _wideButton,
                child: Text(l10n.practiceRetry),
              ),
            ),
          ],
        ),
      ),
    };

    return Column(
      children: [
        PracticeTopBar(
          onClose: onClose,
          progress: progress,
          bookmarkQuestionId: bookmarkId,
        ),
        Expanded(
          child: SingleChildScrollView(
            // 次の問題と結果は先頭から見せる。
            key: ValueKey(page),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: body,
          ),
        ),
        DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: bottom,
          ),
        ),
      ],
    );
  }
}

final _wideButton = FilledButton.styleFrom(
  minimumSize: const Size.fromHeight(48),
);

/// 準備中と読み込み失敗。
class _Message extends StatelessWidget {
  const _Message({required this.onClose, required this.text, this.action});

  final VoidCallback onClose;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PracticeTopBar(onClose: onClose),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (action case final action?) ...[
                    const SizedBox(height: 12),
                    action,
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
