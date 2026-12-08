import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'providers/locale_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/main_shell.dart';
import 'theme/app_colors.dart';

final _theme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    surface: AppColors.background,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    outlineVariant: AppColors.border,
  ),
  scaffoldBackgroundColor: AppColors.background,
  // 補足は12。Material の既定の11を使わない。
  textTheme: const TextTheme(labelSmall: TextStyle(fontSize: 12)),
  dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: AppColors.background,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    indicatorColor: AppColors.primaryTint,
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        color: states.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.textSecondary,
      ),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => TextStyle(
        fontSize: 12,
        color: states.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.textSecondary,
      ),
    ),
  ),
);

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 設定を読み終えるまでは何も描かず、別の言語を一瞬出さない。
    final settings = ref.watch(settingsProvider);
    if (settings.isLoading && !settings.hasValue) {
      return const ColoredBox(color: AppColors.background);
    }
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: _theme,
      locale: ref.watch(localeProvider),
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const MainShell(),
    );
  }
}
