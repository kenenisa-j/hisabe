import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/debt.dart';

class DebtTypeBadge extends StatelessWidget {
  final DebtType type;

  const DebtTypeBadge({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final isIOwe = type == DebtType.iOwe;
    final badgeColor = isIOwe ? AppColors.expense : AppColors.income;
    final icon = isIOwe
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;
    final label = isIOwe ? 'LIABILITY (YOU OWE)' : 'RECEIVABLE (OWED TO YOU)';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: badgeColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: badgeColor,
            ),
          ),
        ],
      ),
    );
  }
}
