import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/transaction_filter.dart';
import '../providers/transaction_provider.dart';

class TransactionFilterBar extends ConsumerWidget {
  const TransactionFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentFilter = ref.watch(transactionFilterProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          // All Filter Chip
          _FilterChipItem(
            label: 'All',
            isSelected:
                currentFilter.type == null && !currentFilter.hasActiveFilters,
            onTap: () => ref.read(transactionFilterProvider.notifier).state =
                const TransactionFilter(),
          ),
          const SizedBox(width: 8),

          // Income Filter Chip
          _FilterChipItem(
            label: 'Income',
            isSelected: currentFilter.type == 'income',
            onTap: () => ref.read(transactionFilterProvider.notifier).state =
                currentFilter.copyWith(type: 'income'),
          ),
          const SizedBox(width: 8),

          // Expense Filter Chip
          _FilterChipItem(
            label: 'Expenses',
            isSelected: currentFilter.type == 'expense',
            onTap: () => ref.read(transactionFilterProvider.notifier).state =
                currentFilter.copyWith(type: 'expense'),
          ),
          const SizedBox(width: 8),

          // Transfer Filter Chip
          _FilterChipItem(
            label: 'Transfers',
            isSelected: currentFilter.type == 'transfer',
            onTap: () => ref.read(transactionFilterProvider.notifier).state =
                currentFilter.copyWith(type: 'transfer'),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.white : AppColors.textPrimary,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.border,
        ),
      ),
      onSelected: (_) => onTap(),
    );
  }
}
