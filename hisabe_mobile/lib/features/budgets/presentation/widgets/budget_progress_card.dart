import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/budget.dart';

class BudgetProgressCard extends StatelessWidget {
  final Budget budget;
  final VoidCallback? onTap;

  const BudgetProgressCard({super.key, required this.budget, this.onTap});

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
      symbol: '${budget.currency} ',
      decimalDigits: 2,
    );

    // Dynamic color coding based on spending percentage
    Color progressColor;
    if (budget.isExceeded) {
      progressColor = AppColors.expense;
    } else if (budget.percentage > 0.8) {
      progressColor = AppColors.accentYellow;
    } else {
      progressColor = AppColors.primary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Category Name & Spent vs Limit
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    budget.category,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${currencyFormatter.format(budget.spent)} / ${currencyFormatter.format(budget.limit)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: budget.isExceeded
                          ? AppColors.expense
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: budget.percentage > 1.0 ? 1.0 : budget.percentage,
                  minHeight: 10,
                  backgroundColor: AppColors.border.withValues(alpha: 0.5),
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
              const SizedBox(height: 10),

              // Footer Status: Remaining or Exceeded Warning
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    budget.isExceeded
                        ? 'Exceeded by ${currencyFormatter.format(budget.spent - budget.limit)}'
                        : '${currencyFormatter.format(budget.remaining)} remaining',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: budget.isExceeded
                          ? AppColors.expense
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${(budget.percentage * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: progressColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
