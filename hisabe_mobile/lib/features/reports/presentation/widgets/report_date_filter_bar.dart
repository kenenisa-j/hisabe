import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../providers/reports_provider.dart';

class ReportDateFilterBar extends ConsumerWidget {
  const ReportDateFilterBar({super.key});

  Future<void> _selectCustomDateRange(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final currentFilter = ref.read(reportFilterProvider);

    final initialRange =
        currentFilter.customRange ??
        DateTimeRange(
          start: DateTime.now().subtract(const Duration(days: 30)),
          end: DateTime.now(),
        );

    final pickedRange = await showDateRangePicker(
      context: context,
      initialDateRange: initialRange,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedRange != null) {
      ref.read(reportFilterProvider.notifier).state = ReportFilterState(
        preset: ReportPeriodPreset.custom,
        customRange: pickedRange,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(reportFilterProvider);
    final dateFormatter = DateFormat('MMM d, yyyy');

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Chips Horizontal Scroll View
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                ...ReportPeriodPreset.values
                    .where((p) => p != ReportPeriodPreset.custom)
                    .map((preset) {
                      final isSelected = filter.preset == preset;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(
                            preset.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              ref.read(reportFilterProvider.notifier).state =
                                  ReportFilterState(preset: preset);
                            }
                          },
                        ),
                      );
                    }),

                // Custom Date Range Chip Trigger
                ChoiceChip(
                  avatar: Icon(
                    Icons.date_range_rounded,
                    size: 16,
                    color: filter.preset == ReportPeriodPreset.custom
                        ? Colors.white
                        : AppColors.primary,
                  ),
                  label: const Text(
                    'Custom Range',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  selected: filter.preset == ReportPeriodPreset.custom,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: filter.preset == ReportPeriodPreset.custom
                        ? Colors.white
                        : AppColors.primary,
                  ),
                  onSelected: (_) => _selectCustomDateRange(context, ref),
                ),
              ],
            ),
          ),

          // Custom Date Range Indicator Banner
          if (filter.preset == ReportPeriodPreset.custom &&
              filter.customRange != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, top: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Range: ${dateFormatter.format(filter.customRange!.start)} – ${dateFormatter.format(filter.customRange!.end)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    InkWell(
                      onTap: () => _selectCustomDateRange(context, ref),
                      child: const Text(
                        'Edit',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
