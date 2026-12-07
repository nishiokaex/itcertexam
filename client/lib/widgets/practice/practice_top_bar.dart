import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import 'language_switch.dart';

/// 演習の進み具合。[current] は表示中の問題（1始まり）、[answered] は解答済みの数。
typedef PracticeProgress = ({int current, int total, int answered});

/// 閉じる、進捗、言語切り替え。[progress] が null なら閉じるだけ置く。
class PracticeTopBar extends StatelessWidget {
  const PracticeTopBar({super.key, required this.onClose, this.progress});

  final VoidCallback onClose;
  final PracticeProgress? progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progress = this.progress;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            IconButton(
              onPressed: onClose,
              tooltip: l10n.practiceClose,
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: progress == null
                  ? const SizedBox.shrink()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.practiceProgress(
                            progress.current,
                            progress.total,
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: progress.answered / progress.total,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(3),
                          color: AppColors.done,
                          backgroundColor: AppColors.border,
                        ),
                      ],
                    ),
            ),
            const SizedBox(width: 8),
            if (progress != null) const LanguageSwitch(),
          ],
        ),
      ),
    );
  }
}
