import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/transaction.dart';

class TransactionCardTile extends StatelessWidget {
  final TransactionModel transaction;
  final VoidCallback? onTap;

  const TransactionCardTile({super.key, required this.transaction, this.onTap});

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
      symbol: '${transaction.currency} ',
      decimalDigits: 2,
    );
    final dateFormatter = DateFormat('MMM d, yyyy • h:mm a');

    Color accentColor;
    IconData iconData;
    String signPrefix;

    switch (transaction.type) {
      case TransactionType.income:
        accentColor = AppColors.income;
        iconData = Icons.arrow_downward_rounded;
        signPrefix = '+';
        break;
      case TransactionType.expense:
        accentColor = AppColors.expense;
        iconData = Icons.arrow_upward_rounded;
        signPrefix = '-';
        break;
      case TransactionType.transfer:
        accentColor = AppColors.primary;
        iconData = Icons.swap_horiz_rounded;
        signPrefix = '';
        break;
    }

    final subtitleText = transaction.type == TransactionType.transfer
        ? 'Transfer: ${transaction.accountName ?? 'Account'} → ${transaction.destinationAccountName ?? 'Account'}'
        : '${transaction.category} • ${transaction.accountName ?? dateFormatter.format(transaction.date)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              // Type Icon Badge
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(iconData, color: accentColor, size: 20),
              ),
              const SizedBox(width: 12),

              // Title, Note & Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.displayPartyName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitleText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Amount Display
              Text(
                '$signPrefix${currencyFormatter.format(transaction.amount)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: transaction.type == TransactionType.income
                      ? AppColors.income
                      : transaction.type == TransactionType.expense
                      ? AppColors.textPrimary
                      : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
