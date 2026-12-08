import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/large_text.dart';

/// 復習の区分1つ。黄の淡色の丸にアイコン、タイトル、件数、「解く」。0問なら押せない。
class ReviewGroupRow extends StatelessWidget {
  const ReviewGroupRow({
    super.key,
    required this.icon,
    required this.title,
    required this.hint,
    required this.count,
    required this.onSolve,
  });

  final IconData icon;
  final String title;
  final String hint;
  final int count;
  final VoidCallback onSolve;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onPressed = count == 0 ? null : onSolve;
    // 2つの区分に同じ「解く」が並ぶので、どの区分かを読み上げる。
    final solve = Semantics(
      button: true,
      enabled: onPressed != null,
      label: l10n.reviewSolveGroup(title),
      onTap: onPressed,
      excludeSemantics: true,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
        child: Text(l10n.reviewSolve),
      ),
    );
    final info = Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.reviewTint,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 24, color: AppColors.review),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                count == 0 ? l10n.reviewNone : l10n.reviewCount(count),
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                hint,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: isLargeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [info, const SizedBox(height: 8), solve],
            )
          : Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 12),
                solve,
              ],
            ),
    );
  }
}
