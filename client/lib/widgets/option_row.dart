import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// 1つだけ選ぶ一覧の行。選択中は太字と青のチェック。
class OptionRow extends StatelessWidget {
  const OptionRow({
    super.key,
    required this.label,
    this.detail,
    required this.selected,
    required this.onTap,
  });

  final String label;

  /// 名前の下に小さく出す補足。
  final String? detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    final name = Text(
      label,
      style: TextStyle(
        fontSize: 16,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
        color: AppColors.textPrimary,
      ),
    );
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: detail == null ? 48 : 56),
          child: Row(
            children: [
              Expanded(
                child: detail == null
                    ? name
                    : Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            name,
                            Text(
                              detail,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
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
}
