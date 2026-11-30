import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../settings/presentation/providers/regional_provider.dart';

class QuickActionsBar extends ConsumerWidget {
  const QuickActionsBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(ref.watch(regionalSettingsProvider).language);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // 1. Add Account
        _QuickActionCard(
          icon: Icons.add_rounded,
          iconColor: Colors.white,
          iconBg: AppColors.primary,
          label: s.addAccount,
          onTap: () => context.push('/accounts/add'),
        ),
        const SizedBox(width: 10),

        // 2. New Transaction
        _QuickActionCard(
          icon: Icons.add_circle_outline_rounded,
          iconColor: Colors.white,
          iconBg: AppColors.primary,
          label: s.newTransaction,
          onTap: () => context.push('/transactions/add'),
        ),
        const SizedBox(width: 10),

        // 3. Bank SMS
        _QuickActionCard(
          icon: Icons.chat_bubble_outline_rounded,
          iconColor: Colors.white,
          iconBg: AppColors.primary,
          label: s.bankSms,
          onTap: () => context.go('/bank-sms-tab'),
        ),
        const SizedBox(width: 10),

        // 4. More
        _QuickActionCard(
          icon: Icons.grid_view_rounded,
          iconColor: Colors.white,
          iconBg: AppColors.primary,
          label: s.more,
          onTap: () => context.go('/more-tab'),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF13261E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF1F382D) : AppColors.borderLight;
    final textColor = isDark ? const Color(0xFFF1F5F3) : AppColors.textPrimary;

    return Expanded(
      child: Material(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
