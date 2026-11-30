import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../settings/presentation/providers/regional_provider.dart';
import '../providers/dashboard_provider.dart';

class DailyActivityCard extends ConsumerWidget {
  const DailyActivityCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dailyAsync = ref.watch(dailyFinancialSummaryProvider);
    final currencyFormatter = NumberFormat('#,##0.00');
    final s = AppStrings.of(ref.watch(regionalSettingsProvider).language);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              s.todaysOverview,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? const Color(0xFFF8FAFC) : AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            GestureDetector(
              onTap: () => context.go('/transactions-tab'),
              child: Row(
                children: [
                  Text(
                    s.viewAll,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // 3 Cards Row: Money In, Money Out, Balance Left
        dailyAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
              ),
            ),
          ),
          error: (_, _) => const SizedBox.shrink(),
          data: (daily) {
            final balanceLeft = daily.totalIncome - daily.totalExpense;

            return Row(
              children: [
                // 1. Money In (Money Received)
                _buildStatPill(
                  context,
                  label: s.moneyIn,
                  amount: 'ETB ${currencyFormatter.format(daily.totalIncome)}',
                  icon: Icons.arrow_downward_rounded,
                  iconColor: isDark ? const Color(0xFF34D399) : AppColors.income,
                  backgroundColor: isDark ? const Color(0xFF0F261C) : AppColors.incomeBg,
                  borderColor: isDark ? const Color(0xFF1D5A40) : null,
                ),
                const SizedBox(width: 10),

                // 2. Money Out (Money Spent)
                _buildStatPill(
                  context,
                  label: s.moneyOut,
                  amount: 'ETB ${currencyFormatter.format(daily.totalExpense)}',
                  icon: Icons.arrow_upward_rounded,
                  iconColor: isDark ? const Color(0xFFF87171) : AppColors.expense,
                  backgroundColor: isDark ? const Color(0xFF281418) : AppColors.expenseBg,
                  borderColor: isDark ? const Color(0xFF522129) : null,
                ),
                const SizedBox(width: 10),

                // 3. Balance Left
                _buildStatPill(
                  context,
                  label: s.balanceLeft,
                  amount: 'ETB ${currencyFormatter.format(balanceLeft)}',
                  icon: Icons.scale_rounded,
                  iconColor: isDark ? const Color(0xFF2DD4BF) : AppColors.balance,
                  backgroundColor: isDark ? const Color(0xFF0F2428) : AppColors.balanceBg,
                  borderColor: isDark ? const Color(0xFF16474E) : null,
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatPill(
    BuildContext context, {
    required String label,
    required String amount,
    required IconData icon,
    required Color iconColor,
    required Color backgroundColor,
    Color? borderColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor ?? iconColor.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: iconColor),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFF94A89E) : AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              amount,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: iconColor,
                letterSpacing: -0.2,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
