import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/budget_intelligence.dart';

class BudgetIntelligenceMetricsCard extends StatelessWidget {
  final BudgetMetrics metrics;

  const BudgetIntelligenceMetricsCard({super.key, required this.metrics});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      symbol: '${metrics.currency} ',
      decimalDigits: 2,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.speed_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Budget Pace & Allowance',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111827),
                    ),
                  ),
                ],
              ),
              if (metrics.isExceeded)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Exceeded',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.expense,
                    ),
                  ),
                )
              else if (metrics.isNearLimit)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Near Limit',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Daily Allowance Hero Row
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: metrics.isExceeded
                  ? const Color(0xFFFEF2F2)
                  : const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: metrics.isExceeded
                    ? const Color(0xFFFECACA)
                    : const Color(0xFFDCFCE7),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  metrics.isExceeded
                      ? Icons.error_outline_rounded
                      : Icons.today_rounded,
                  size: 28,
                  color: metrics.isExceeded
                      ? AppColors.expense
                      : AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        metrics.isExceeded
                            ? 'Over Budget by'
                            : 'Daily Spending Allowance',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: metrics.isExceeded
                              ? AppColors.expense
                              : const Color(0xFF166534),
                        ),
                      ),
                      Text(
                        metrics.isExceeded
                            ? currencyFormat.format(metrics.exceeded)
                            : '${currencyFormat.format(metrics.dailyAllowance)} / day',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: metrics.isExceeded
                              ? AppColors.expense
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${metrics.daysLeftInPeriod}d left',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Threshold Badges Row
          const Text(
            'Alert Milestones',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ThresholdPill(
                label: '50%',
                reached: metrics.percentage >= 0.5,
                color: AppColors.primaryLight,
              ),
              _ThresholdPill(
                label: '80%',
                reached: metrics.percentage >= 0.8,
                color: const Color(0xFFF59E0B),
              ),
              _ThresholdPill(
                label: '90%',
                reached: metrics.percentage >= 0.9,
                color: const Color(0xFFEA580C),
              ),
              _ThresholdPill(
                label: '100%',
                reached: metrics.percentage >= 1.0,
                color: AppColors.expense,
              ),
              _ThresholdPill(
                label: 'Exceeded',
                reached: metrics.isExceeded,
                color: const Color(0xFFB91C1C),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThresholdPill extends StatelessWidget {
  final String label;
  final bool reached;
  final Color color;

  const _ThresholdPill({
    required this.label,
    required this.reached,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: reached ? color.withValues(alpha: 0.12) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: reached ? color.withValues(alpha: 0.3) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            reached ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 12,
            color: reached ? color : const Color(0xFF94A3B8),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: reached ? FontWeight.w700 : FontWeight.w500,
              color: reached ? color : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}
