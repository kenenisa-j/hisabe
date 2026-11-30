import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

class BudgetProgressBar extends StatelessWidget {
  final String categoryName;
  final double spent;
  final double total;
  final IconData icon;
  final Color categoryBg;
  final Color categoryIconColor;

  const BudgetProgressBar({
    super.key,
    required this.categoryName,
    required this.spent,
    required this.total,
    required this.icon,
    required this.categoryBg,
    required this.categoryIconColor,
  });

  @override
  Widget build(BuildContext context) {
    final double percentage = (spent / total).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: categoryBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: categoryIconColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      categoryName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'ETB ${spent.toStringAsFixed(0)} / ${total.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${(percentage * 100).toInt()}%',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: percentage,
            backgroundColor: AppColors.border,
            color: percentage > 0.9
                ? AppColors.expense
                : AppColors.primaryLight,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}
