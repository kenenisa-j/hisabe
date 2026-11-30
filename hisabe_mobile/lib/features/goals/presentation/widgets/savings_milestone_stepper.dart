import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/savings_milestone.dart';

class SavingsMilestoneStepper extends StatelessWidget {
  final List<SavingsMilestoneStatus> milestones;

  const SavingsMilestoneStepper({super.key, required this.milestones});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flag_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Milestones',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '25% · 50% · 75% · 100%',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: milestones.map((m) {
              final isReached = m.isReached;
              final dateStr = m.reachedAt != null ? DateFormat('MM/dd').format(m.reachedAt!) : null;

              return Expanded(
                child: Column(
                  children: [
                    // Milestone Circle Indicator
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isReached ? const Color(0xFF10B981) : Colors.grey.shade100,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isReached ? const Color(0xFF059669) : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: isReached
                          ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                          : Text(
                              '${m.percentage}%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade600,
                              ),
                            ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${m.percentage}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isReached ? FontWeight.bold : FontWeight.w500,
                        color: isReached ? AppColors.textPrimary : Colors.grey.shade500,
                      ),
                    ),
                    Text(
                      isReached ? (dateStr != null ? 'Reached $dateStr' : 'Reached') : 'Upcoming',
                      style: TextStyle(
                        fontSize: 10,
                        color: isReached ? const Color(0xFF059669) : Colors.grey.shade400,
                        fontWeight: isReached ? FontWeight.w600 : FontWeight.normal,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
