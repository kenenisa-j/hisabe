import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/budget.dart';

class BudgetExceededBanner extends StatelessWidget {
  final List<Budget> budgets;
  final Function(Budget) onBudgetTap;

  const BudgetExceededBanner({
    super.key,
    required this.budgets,
    required this.onBudgetTap,
  });

  @override
  Widget build(BuildContext context) {
    // Filter budgets that have exceeded their limit
    final exceededBudgets = budgets.where((b) => b.isExceeded).toList();

    if (exceededBudgets.isEmpty) return const SizedBox.shrink();

    final currencyFormatter = NumberFormat.currency(
      symbol: 'ETB ',
      decimalDigits: 2,
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.expense.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.expense.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_rounded,
                color: AppColors.expense,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'Budget Limit Exceeded (${exceededBudgets.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.expense,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'You have exceeded your spending limits in the following categories:',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          ...exceededBudgets.map((budget) {
            final overAmount = budget.spent - budget.limit;
            return InkWell(
              onTap: () => onBudgetTap(budget),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.fiber_manual_record,
                          color: AppColors.expense,
                          size: 10,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          budget.category,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Exceeded by ${currencyFormatter.format(overAmount)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.expense,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
