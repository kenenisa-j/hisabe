import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/savings_repository.dart';
import '../../domain/models/savings_goal.dart';

class SavingsGoalsScreen extends ConsumerWidget {
  const SavingsGoalsScreen({super.key});

  IconData _getCategoryIcon(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('laptop') || lower.contains('phone') || lower.contains('tech') || lower.contains('mac')) {
      return Icons.laptop_mac_rounded;
    }
    if (lower.contains('travel') || lower.contains('flight') || lower.contains('trip') || lower.contains('vacation') || lower.contains('dubai')) {
      return Icons.flight_takeoff_rounded;
    }
    if (lower.contains('car') || lower.contains('vehicle') || lower.contains('motor')) {
      return Icons.directions_car_rounded;
    }
    if (lower.contains('house') || lower.contains('rent') || lower.contains('home')) {
      return Icons.home_rounded;
    }
    if (lower.contains('school') || lower.contains('college') || lower.contains('education')) {
      return Icons.school_rounded;
    }
    return Icons.savings_rounded;
  }

  Color _getCategoryColor(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('laptop') || lower.contains('tech')) return const Color(0xFF0284C7);
    if (lower.contains('travel') || lower.contains('dubai')) return const Color(0xFF10B981);
    if (lower.contains('car')) return const Color(0xFFF59E0B);
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(savingsGoalsProvider);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ── Curved Top Header (Photo 2) ───────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              color: AppColors.deepGreen,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Savings Goals',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/savings/alerts'),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_active_outlined,
                          color: Colors.white,
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => context.push('/savings/history'),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.history_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Scrollable Body ───────────────────────────────────────────────
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => ref.invalidate(savingsGoalsProvider),
              child: goalsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (err, _) => const Center(
                  child: Text('Failed to load savings goals.'),
                ),
                data: (goals) {
                  final fmt = NumberFormat('#,##0.00');
                  final totalSaved = goals.fold<double>(0.0, (sum, g) => sum + g.currentAmount);
                  final totalGoals = goals.fold<double>(0.0, (sum, g) => sum + g.targetAmount);
                  final overallProgress = totalGoals > 0 ? ((totalSaved / totalGoals) * 100).round() : 0;
                  final currency = goals.isNotEmpty ? goals.first.currency : 'ETB';

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
                    children: [
                      // ── Hero Banner (Photo 2) ─────────────────────────────
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFC8E6C9)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.savings_rounded,
                                  color: Color(0xFF0D5C3A),
                                  size: 28,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Save for Your Goals',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'Set a goal, save regularly, and reach your dreams.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // ── My Goals Section Header (Photo 2) ─────────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.track_changes_rounded, size: 20, color: Color(0xFF16A34A)),
                              SizedBox(width: 6),
                              Text(
                                'My Goals',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () => context.push('/savings/history'),
                            child: const Row(
                              children: [
                                Text(
                                  'See All',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (goals.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Center(
                            child: Text(
                              'No savings goals created yet. Tap below to start saving!',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        Column(
                          children: goals.map((goal) {
                            final icon = _getCategoryIcon(goal.title);
                            final color = _getCategoryColor(goal.title);
                            final percent = (goal.percentage * 100).round();
                            final dueStr = DateFormat('MMM d, yyyy').format(goal.targetDate);

                            return GestureDetector(
                              onTap: () => context.push('/savings/${goal.id}', extra: goal),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.02),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: color.withValues(alpha: 0.12),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(icon, color: color, size: 22),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                goal.title,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.textPrimary,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${goal.currency} ${fmt.format(goal.targetAmount)} • $percent% complete',
                                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '${goal.currency} ${fmt.format(goal.remainingAmount)}',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF0D5C3A),
                                              ),
                                            ),
                                            const Text(
                                              'Remaining',
                                              style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),

                                    // Progress Bar
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(6),
                                            child: LinearProgressIndicator(
                                              value: goal.percentage,
                                              minHeight: 8,
                                              backgroundColor: const Color(0xFFF1F5F9),
                                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCFCE7),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.calendar_today_rounded, size: 10, color: Color(0xFF166534)),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Due: $dueStr',
                                                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF166534)),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 16),

                      // ── Create New Goal Button (Photo 2) ──────────────────
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () => context.push('/savings/add'),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_rounded, color: Colors.white, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Create New Goal',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Tips Card (Photo 2) ───────────────────────────────
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFDCFCE7)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Row(
                              children: [
                                Icon(Icons.lightbulb_rounded, size: 18, color: AppColors.primary),
                                SizedBox(width: 8),
                                Text(
                                  'Tips',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 8),
                            Padding(
                              padding: EdgeInsets.only(bottom: 4, left: 6),
                              child: Text('• Set a realistic goal amount and deadline.', style: TextStyle(fontSize: 11, color: Color(0xFF166534))),
                            ),
                            Padding(
                              padding: EdgeInsets.only(bottom: 4, left: 6),
                              child: Text('• Save regularly, even small amounts.', style: TextStyle(fontSize: 11, color: Color(0xFF166534))),
                            ),
                            Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Text('• Track your progress to stay motivated.', style: TextStyle(fontSize: 11, color: Color(0xFF166534))),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Savings Summary (3 Cards Side-by-Side) (Photo 2) ───
                      const Row(
                        children: [
                          Icon(Icons.bar_chart_rounded, size: 20, color: Color(0xFF0D5C3A)),
                          SizedBox(width: 6),
                          Text(
                            'Savings Summary',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          // Total Saved
                          Expanded(
                            child: _SummaryMetricCard(
                              icon: Icons.account_balance_wallet_rounded,
                              iconColor: const Color(0xFF10B981),
                              title: '$currency ${fmt.format(totalSaved)}',
                              subtitle: 'Total Saved',
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Total Goals
                          Expanded(
                            child: _SummaryMetricCard(
                              icon: Icons.track_changes_rounded,
                              iconColor: const Color(0xFF0284C7),
                              title: '$currency ${fmt.format(totalGoals)}',
                              subtitle: 'Total Goals',
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Overall Progress
                          Expanded(
                            child: _SummaryMetricCard(
                              icon: Icons.emoji_events_rounded,
                              iconColor: const Color(0xFFF59E0B),
                              title: '$overallProgress%',
                              subtitle: 'Overall Progress',
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _SummaryMetricCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
