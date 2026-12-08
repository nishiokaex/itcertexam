import 'package:material_ui/material_ui.dart';

import '../widgets/profile/badge_section.dart';
import '../widgets/profile/exam_date_section.dart';
import '../widgets/profile/settings_section.dart';

/// プロフィール。上から 試験日 / 章バッジ / 設定（言語、学習履歴の削除）。
/// ユーザー登録、課金、ジェムの入口は持たない。
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => const SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [ExamDateSection(), BadgeSection(), SettingsSection()],
      ),
    ),
  );
}
