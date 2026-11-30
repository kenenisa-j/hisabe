import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class MyFinancialToolsCard extends StatelessWidget {
  const MyFinancialToolsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'My Financial Tools',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isDark ? const Color(0xFFF1F5F3) : AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // 1. Debts & Loans
            _buildToolItem(
              context,
              icon: Icons.handshake_rounded,
              label: 'Debts &\nLoans',
              iconColor: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488),
              backgroundColor: isDark ? const Color(0xFF0E2824) : const Color(0xFFCCFBF1),
              borderColor: isDark ? const Color(0xFF194C43) : null,
              onTap: () => context.push('/debts'),
            ),
            const SizedBox(width: 10),

            // 2. Savings Goals
            _buildToolItem(
              context,
              icon: Icons.track_changes_rounded,
              label: 'Savings\nGoals',
              iconColor: isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48),
              backgroundColor: isDark ? const Color(0xFF28131B) : const Color(0xFFFFE4E6),
              borderColor: isDark ? const Color(0xFF541F30) : null,
              onTap: () => context.push('/savings'),
            ),
            const SizedBox(width: 10),

            // 3. Reminders
            _buildToolItem(
              context,
              icon: Icons.notifications_active_rounded,
              label: 'Reminders\n',
              iconColor: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
              backgroundColor: isDark ? const Color(0xFF132035) : const Color(0xFFDBEAFE),
              borderColor: isDark ? const Color(0xFF1E3A60) : null,
              onTap: () => context.push('/reminders'),
            ),
            const SizedBox(width: 10),

            // 4. Budgets (Replaced Reports)
            _buildToolItem(
              context,
              icon: Icons.pie_chart_rounded,
              label: 'Budgets\n',
              iconColor: isDark ? const Color(0xFF34D399) : const Color(0xFF107C41),
              backgroundColor: isDark ? const Color(0xFF0E281C) : const Color(0xFFD8F3DC),
              borderColor: isDark ? const Color(0xFF184C34) : null,
              onTap: () => context.push('/budgets'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildToolItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color iconColor,
    required Color backgroundColor,
    Color? borderColor,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(16),
            border: borderColor != null
                ? Border.all(color: borderColor, width: 1)
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: iconColor, size: 26),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFFF1F5F3) : AppColors.textPrimary,
                  height: 1.2,
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
