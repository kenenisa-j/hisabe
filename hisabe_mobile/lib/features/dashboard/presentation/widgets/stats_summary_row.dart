import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/models/period_filter.dart';

/// The 4-cell summary row at the bottom: Income | Expenses | Savings | Budget
class StatsSummaryRow extends StatelessWidget {
  final FinancialSummary summary;
  final int? budgetPercentage;

  const StatsSummaryRow({
    super.key,
    required this.summary,
    this.budgetPercentage,
  });

  @override
  Widget build(BuildContext context) {
    final f = NumberFormat('#,##0', 'en_US');
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final incomeVal = summary.totalIncome;
    final expenseVal = summary.totalExpense;
    final savingsVal = summary.totalSavings;
    final budgetStr = budgetPercentage != null ? '$budgetPercentage%' : '--%';

    return Row(
      children: [
        _StatCell(
          icon: Icons.account_balance_wallet_rounded,
          label: 'Income',
          value: 'ETB ${f.format(incomeVal)}',
          iconColor: isDark ? const Color(0xFF34D399) : const Color(0xFF047857),
          bgColor: isDark ? const Color(0xFF0F261C) : const Color(0xFFE8F7F0),
          valueColor: isDark ? const Color(0xFF34D399) : const Color(0xFF047857),
        ),
        const SizedBox(width: 8),
        _StatCell(
          icon: Icons.arrow_upward_rounded,
          label: 'Expenses',
          value: 'ETB ${f.format(expenseVal)}',
          iconColor: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
          bgColor: isDark ? const Color(0xFF281418) : const Color(0xFFFEE2E2),
          valueColor: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
        ),
        const SizedBox(width: 8),
        _StatCell(
          icon: Icons.track_changes_rounded,
          label: 'Savings',
          value: 'ETB ${f.format(savingsVal)}',
          iconColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
          bgColor: isDark ? const Color(0xFF0C2436) : const Color(0xFFE0F2FE),
          valueColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
        ),
        const SizedBox(width: 8),
        _StatCell(
          icon: Icons.bar_chart_rounded,
          label: 'Budget',
          value: budgetStr,
          iconColor: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
          bgColor: isDark ? const Color(0xFF261D0C) : const Color(0xFFFEF9C3),
          valueColor: isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
        ),
      ],
    );
  }
}

class _StatCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;
  final Color bgColor;
  final Color valueColor;

  const _StatCell({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
    required this.bgColor,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: isDark
              ? Border.all(color: iconColor.withValues(alpha: 0.2), width: 1)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isDark ? iconColor.withValues(alpha: 0.15) : Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isDark ? const Color(0xFF94A89E) : const Color(0xFF4B5563),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
