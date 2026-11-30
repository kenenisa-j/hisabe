import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/ethiopian_calendar.dart';
import '../providers/regional_provider.dart';

class RegionalSettingsScreen extends ConsumerWidget {
  const RegionalSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(regionalSettingsProvider);
    final notifier = ref.read(regionalSettingsProvider.notifier);
    final s = AppStrings.of(settings.language);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;
    final titleColor = isDark ? const Color(0xFFF8FAFC) : AppColors.textPrimary;
    final subColor = isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          s.regionalAndLanguage,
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
            // 1. Language & Bilingual Branding Section
            Text(
              s.languageSection,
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
                children: AppLanguage.values.map((lang) {
                  return Column(
                    children: [
                      RadioListTile<AppLanguage>(
                        title: Text(
                          lang.label,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: titleColor,
                          ),
                        ),
                        activeColor: AppColors.primary,
                        value: lang,
                        groupValue: settings.language,
                        onChanged: (val) {
                          if (val != null) notifier.setLanguage(val);
                        },
                      ),
                      if (lang != AppLanguage.values.last)
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: borderColor,
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // 2. Base Currency Section
            Text(
              s.baseCurrency,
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
                children: AppCurrency.values.map((curr) {
                  return Column(
                    children: [
                      RadioListTile<AppCurrency>(
                        title: Text(
                          curr.label,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: titleColor,
                          ),
                        ),
                        subtitle: curr == AppCurrency.etb
                            ? const Text(
                                'Default Ethiopian Birr setting',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                ),
                              )
                            : null,
                        activeColor: AppColors.primary,
                        value: curr,
                        groupValue: settings.currency,
                        onChanged: (val) {
                          if (val != null) notifier.setCurrency(val);
                        },
                      ),
                      if (curr != AppCurrency.values.last)
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: borderColor,
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // 3. Calendar System (Gregorian vs Ethiopian Calendar)
            Text(
              s.calendarSystem,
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
                children: AppCalendar.values.map((cal) {
                  final preview = formatAppDate(
                    now,
                    settings.copyWith(calendar: cal),
                  );
                  return Column(
                    children: [
                      RadioListTile<AppCalendar>(
                        title: Text(
                          cal.label,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: titleColor,
                          ),
                        ),
                        subtitle: Text(
                          'Today: $preview',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                          ),
                        ),
                        activeColor: AppColors.primary,
                        value: cal,
                        groupValue: settings.calendar,
                        onChanged: (val) {
                          if (val != null) notifier.setCalendar(val);
                        },
                      ),
                      if (cal != AppCalendar.values.last)
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: borderColor,
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // 4. Date Format Section
            Text(
              s.dateFormat,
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
                children: ['MMM d, yyyy', 'dd/MM/yyyy', 'yyyy-MM-dd'].map((
                  format,
                ) {
                  final preview = formatAppDate(
                    now,
                    settings.copyWith(dateFormat: format),
                  );
                  return Column(
                    children: [
                      RadioListTile<String>(
                        title: Text(
                          format,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: titleColor,
                          ),
                        ),
                        subtitle: Text(
                          preview,
                          style: TextStyle(fontSize: 12, color: subColor),
                        ),
                        activeColor: AppColors.primary,
                        value: format,
                        groupValue: settings.dateFormat,
                        onChanged: (val) {
                          if (val != null) notifier.setDateFormat(val);
                        },
                      ),
                      if (format != 'yyyy-MM-dd')
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: borderColor,
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
