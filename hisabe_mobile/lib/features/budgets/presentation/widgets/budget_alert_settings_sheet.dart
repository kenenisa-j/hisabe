import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../providers/budget_intelligence_provider.dart';

class BudgetAlertSettingsSheet extends ConsumerWidget {
  const BudgetAlertSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const BudgetAlertSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(budgetAlertSettingsProvider);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Budget Alert Settings',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                splashRadius: 20,
              ),
            ],
          ),
          const Text(
            'Configure automatic notifications as you spend towards your category limits. Each threshold alerts once per month.',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),

          // Master Global Toggle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: settings.globalEnabled
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: settings.globalEnabled
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.notifications_active_rounded,
                      size: 22,
                      color: settings.globalEnabled
                          ? AppColors.primary
                          : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Enable Budget Alerts',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          settings.globalEnabled ? 'Active' : 'Muted',
                          style: TextStyle(
                            fontSize: 12,
                            color: settings.globalEnabled
                                ? const Color(0xFF166534)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Switch(
                  value: settings.globalEnabled,
                  activeColor: AppColors.primary,
                  onChanged: (val) {
                    ref.read(budgetAlertSettingsProvider.notifier).state =
                        settings.copyWith(globalEnabled: val);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Individual Threshold Toggles
          Opacity(
            opacity: settings.globalEnabled ? 1.0 : 0.4,
            child: IgnorePointer(
              ignoring: !settings.globalEnabled,
              child: Column(
                children: [
                  _ThresholdSwitch(
                    title: '50% Milestone',
                    subtitle: 'Notifies halfway through your budget',
                    value: settings.threshold50,
                    onChanged: (v) {
                      ref.read(budgetAlertSettingsProvider.notifier).state =
                          settings.copyWith(threshold50: v);
                    },
                  ),
                  _ThresholdSwitch(
                    title: '80% Warning',
                    subtitle: 'Warning when budget is running low',
                    value: settings.threshold80,
                    onChanged: (v) {
                      ref.read(budgetAlertSettingsProvider.notifier).state =
                          settings.copyWith(threshold80: v);
                    },
                  ),
                  _ThresholdSwitch(
                    title: '90% Critical Alert',
                    subtitle: 'Urgent alert with remaining daily allowance',
                    value: settings.threshold90,
                    onChanged: (v) {
                      ref.read(budgetAlertSettingsProvider.notifier).state =
                          settings.copyWith(threshold90: v);
                    },
                  ),
                  _ThresholdSwitch(
                    title: '100% Limit Reached',
                    subtitle: 'Alert when category limit is fully reached',
                    value: settings.threshold100,
                    onChanged: (v) {
                      ref.read(budgetAlertSettingsProvider.notifier).state =
                          settings.copyWith(threshold100: v);
                    },
                  ),
                  _ThresholdSwitch(
                    title: 'Budget Exceeded',
                    subtitle: 'Alert immediately if spending goes over limit',
                    value: settings.thresholdExceeded,
                    onChanged: (v) {
                      ref.read(budgetAlertSettingsProvider.notifier).state =
                          settings.copyWith(thresholdExceeded: v);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThresholdSwitch extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ThresholdSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: AppColors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
