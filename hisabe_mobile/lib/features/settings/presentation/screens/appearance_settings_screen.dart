import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../providers/appearance_provider.dart';
import '../providers/regional_provider.dart';

class AppearanceSettingsScreen extends ConsumerWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentThemeMode = ref.watch(appearanceProvider);
    final lang = ref.watch(regionalSettingsProvider).language;
    final s = AppStrings.of(lang);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF13261E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF1F382D) : AppColors.border;
    final titleColor = isDark ? const Color(0xFFF1F5F3) : AppColors.textPrimary;
    final subColor = isDark ? const Color(0xFF94A89E) : AppColors.textSecondary;

    // Order: System Default first, then Light, then Dark
    const orderedModes = [AppThemeMode.system, AppThemeMode.light, AppThemeMode.dark];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          s.appearancePrefs,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: cardColor,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20.0),
          children: [
            Text(
              'Theme & Display',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: subColor,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < orderedModes.length; i++) ...[
                    RadioListTile<AppThemeMode>(
                      title: Text(
                        orderedModes[i].label,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: titleColor,
                        ),
                      ),
                      subtitle: Text(
                        _getSubtitleForMode(orderedModes[i]),
                        style: TextStyle(
                          fontSize: 12,
                          color: subColor,
                        ),
                      ),
                      activeColor: AppColors.primary,
                      value: orderedModes[i],
                      groupValue: currentThemeMode,
                      onChanged: (val) {
                        if (val != null) {
                          ref.read(appearanceProvider.notifier).setThemeMode(val);
                        }
                      },
                    ),
                    if (i < orderedModes.length - 1)
                      Divider(height: 1, indent: 16, endIndent: 16, color: borderColor),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Design System Preservation Notice
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'HISABE maintains its signature forest green (#0D5C3A), emerald income, and red expense branding across all appearance modes.',
                      style: TextStyle(fontSize: 12, color: titleColor, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getSubtitleForMode(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.system:
        return 'Automatically match your device system settings.';
      case AppThemeMode.light:
        return 'Always use HISABE light theme with bright backgrounds.';
      case AppThemeMode.dark:
        return 'Always use HISABE dark theme.';
    }
  }
}
