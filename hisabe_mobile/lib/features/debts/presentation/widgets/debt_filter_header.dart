import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/debt.dart';

class DebtFilterHeader extends StatelessWidget {
  final DebtType activeType;
  final List<Debt> debts;

  const DebtFilterHeader({
    super.key,
    required this.activeType,
    required this.debts,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
      symbol: 'ETB ',
      decimalDigits: 2,
    );
    final isIOwe = activeType == DebtType.iOwe;

    final filteredDebts = debts
        .where((d) => d.type == activeType && !d.isSettled)
        .toList();
    final totalAmount = filteredDebts.fold<double>(
      0.0,
      (sum, debt) => sum + debt.remainingAmount,
    );

    final accentColor = isIOwe ? AppColors.expense : AppColors.income;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isIOwe ? 'Total Payable Liabilities' : 'Total Receivable Funds',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                currencyFormatter.format(totalAmount),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isIOwe ? Icons.call_made_rounded : Icons.call_received_rounded,
              color: accentColor,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}
