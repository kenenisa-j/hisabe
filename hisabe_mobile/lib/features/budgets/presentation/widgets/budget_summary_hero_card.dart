import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/budget.dart';

class BudgetSummaryHeroCard extends StatelessWidget {
  final List<Budget> budgets;

  const BudgetSummaryHeroCard({super.key, required this.budgets});

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
      symbol: 'ETB ',
      decimalDigits: 2,
    );

    // Aggregate totals
    double totalLimit = 0;
    double totalSpent = 0;
    for (var b in budgets) {
      totalLimit += b.limit;
      totalSpent += b.spent;
    }
    final totalRemaining = (totalLimit - totalSpent).clamp(
      0.0,
      double.infinity,
    );
    final overallPercentage = totalLimit > 0
        ? (totalSpent / totalLimit).clamp(0.0, 1.5)
        : 0.0;
    final isOverBudget = totalSpent > totalLimit;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Monthly Budget',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${(overallPercentage * 100).toStringAsFixed(0)}% Spent',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Total Spent Display
          Text(
            currencyFormatter.format(totalSpent),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'of ${currencyFormatter.format(totalLimit)} limit',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 16),

          // Overall Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: overallPercentage > 1.0 ? 1.0 : overallPercentage,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(
                isOverBudget ? AppColors.expense : AppColors.income,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Footer: Remaining Amount
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Remaining Budget',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                currencyFormatter.format(totalRemaining),
                style: TextStyle(
                  color: isOverBudget ? AppColors.expense : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
