import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/savings_calculation.dart';
import '../../domain/models/savings_goal.dart';

class SavingsGoalHeroCard extends StatelessWidget {
  final SavingsGoal goal;

  const SavingsGoalHeroCard({super.key, required this.goal});

  Color _getStatusColor(SavingsPaceStatus status) {
    switch (status) {
      case SavingsPaceStatus.completed:
        return const Color(0xFF10B981);
      case SavingsPaceStatus.aheadOfSchedule:
        return const Color(0xFF06B6D4);
      case SavingsPaceStatus.onTrack:
        return const Color(0xFF10B981);
      case SavingsPaceStatus.atRisk:
        return const Color(0xFFF59E0B);
      case SavingsPaceStatus.behindSchedule:
        return const Color(0xFFEF4444);
    }
  }

  @override
  Widget build(BuildContext context) {
    final calc = goal.calculation;
    final currencyFormatter = NumberFormat.currency(
      symbol: '${goal.currency} ',
      decimalDigits: 2,
    );
    final dateFormatter = DateFormat('MMMM d, yyyy');
    final percentageInt = (calc.percentage * 100).toStringAsFixed(0);
    final statusColor = _getStatusColor(calc.status);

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
          // Header Row: Goal Name & Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  goal.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withValues(alpha: 0.6), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      calc.status.label,
                      style: TextStyle(
                        color: statusColor == const Color(0xFF10B981) ? const Color(0xFF6EE7B7) : statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Primary Metric: Saved vs Target Amount
          const Text(
            'Saved Amount',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            currencyFormatter.format(goal.currentAmount),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Target: ${currencyFormatter.format(goal.targetAmount)}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              Text(
                '$percentageInt%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: calc.percentage,
              minHeight: 10,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(
                calc.status == SavingsPaceStatus.completed ? const Color(0xFF10B981) : Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Footer Row: Remaining Amount & Target Date
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                calc.status == SavingsPaceStatus.completed
                    ? '🎉 Target Achieved!'
                    : 'Remaining: ${currencyFormatter.format(calc.remainingAmount)}',
                style: TextStyle(
                  color: calc.status == SavingsPaceStatus.completed ? const Color(0xFF6EE7B7) : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              Text(
                'By ${dateFormatter.format(goal.targetDate)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
