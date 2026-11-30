import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/debt.dart';
import 'debt_type_badge.dart';

class DebtDetailHeroCard extends StatelessWidget {
  final Debt debt;

  const DebtDetailHeroCard({super.key, required this.debt});

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
      symbol: '${debt.currency} ',
      decimalDigits: 2,
    );
    final dateFormatter = DateFormat('EEEE, MMMM d, yyyy');

    final isIOwe = debt.type == DebtType.iOwe;
    final accentColor = isIOwe ? AppColors.expense : AppColors.income;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Type Badge & Status Indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              DebtTypeBadge(type: debt.type),
              if (debt.isSettled)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.income.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'FULLY SETTLED',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.income,
                    ),
                  ),
                )
              else if (debt.isOverdue)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.expense.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'OVERDUE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.expense,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Counterparty Name Header
          Text(
            debt.personName,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),

          // Primary Metric: Outstanding Balance
          const Text(
            'Outstanding Balance',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            currencyFormatter.format(debt.remainingAmount),
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: debt.isSettled ? AppColors.income : accentColor,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),

          // Repayment Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: debt.percentage,
              minHeight: 8,
              backgroundColor: AppColors.border.withValues(alpha: 0.5),
              valueColor: AlwaysStoppedAnimation<Color>(
                debt.isSettled ? AppColors.income : accentColor,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Detailed Breakdown Metrics
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MetricColumn(
                label: 'Original Amount',
                value: currencyFormatter.format(debt.amount),
              ),
              _MetricColumn(
                label: 'Paid Amount',
                value: currencyFormatter.format(debt.paidAmount),
                valueColor: AppColors.income,
              ),
            ],
          ),
          const Divider(height: 24, color: AppColors.border),

          // Due Date & Warning Callout
          Row(
            children: [
              Icon(
                Icons.event_outlined,
                size: 18,
                color: debt.isOverdue
                    ? AppColors.expense
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                debt.dueDate != null
                    ? 'Due: ${dateFormatter.format(debt.dueDate!)}'
                    : 'No specific due date set',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: debt.isOverdue
                      ? FontWeight.bold
                      : FontWeight.normal,
                  color: debt.isOverdue
                      ? AppColors.expense
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MetricColumn({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
