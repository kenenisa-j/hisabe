import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';
import 'theme/app_theme.dart';
import '../features/bank_sms_sync/services/automatic_sms_listener_service.dart';
import '../features/settings/presentation/providers/appearance_provider.dart';
import '../features/settings/presentation/providers/regional_provider.dart';

class HISABEApp extends ConsumerWidget {
  const HISABEApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Automatically attach native SMS listener on Android when app is active
    ref.watch(automaticSmsListenerServiceProvider);

    final router = ref.watch(routerProvider);
    final appThemeMode = ref.watch(appearanceProvider);
    ref.watch(regionalSettingsProvider);

    final ThemeMode themeMode;
    switch (appThemeMode) {
      case AppThemeMode.light:
        themeMode = ThemeMode.light;
        break;
      case AppThemeMode.dark:
        themeMode = ThemeMode.dark;
        break;
      case AppThemeMode.system:
        themeMode = ThemeMode.system;
        break;
    }

    return MaterialApp.router(
      title: 'HISABE',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        final mediaQueryData = MediaQuery.of(context);
        // Clamps dynamic system font scaling to prevent UI breaking on high font-size settings
        final clampedTextScaler = mediaQueryData.textScaler.clamp(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.25,
        );

        return MediaQuery(
          data: mediaQueryData.copyWith(textScaler: clampedTextScaler),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
