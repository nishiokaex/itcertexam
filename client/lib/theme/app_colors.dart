import 'package:flutter/widgets.dart';

/// ui.md 2章と機能設計 #3、#4 の色。青は操作、緑は正解・完了、黄は復習、
/// 赤は不正解だけに使う。
abstract final class AppColors {
  static const primary = Color(0xFF2563EB);
  static const primaryTint = Color(0xFFDBEAFE);
  static const done = Color(0xFF16A34A);
  static const doneTint = Color(0xFFDCFCE7);
  static const incorrect = Color(0xFFDC2626);
  static const incorrectTint = Color(0xFFFEE2E2);
  static const review = Color(0xFFCA8A04);
  static const reviewTint = Color(0xFFFEF9C3);
  static const flame = Color(0xFFEA580C);

  static const background = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF111827);
  static const textSecondary = Color(0xFF4B5563);
  static const border = Color(0xFFE5E7EB);
  static const lockedFill = Color(0xFFE5E7EB);
  static const lockedIcon = Color(0xFF6B7280);
  static const emptyDot = Color(0xFFD1D5DB);

  /// 押せる選択肢の行の枠。区切り線の [border] より濃くする。
  static const choiceBorder = Color(0xFFD1D5DB);
}
