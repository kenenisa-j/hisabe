import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_user_avatar.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../domain/models/financial_report.dart';
import '../providers/reports_provider.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateTimeRange _selectedRange = DateTimeRange(
    start: DateTime(DateTime.now().year, DateTime.now().month, 1),
    end: DateTime(DateTime.now().year, DateTime.now().month + 1, 0),
  );

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _selectedRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: Color(0xFF111827),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedRange = picked);
      ref.read(reportFilterProvider.notifier).state = ReportFilterState(
        preset: ReportPeriodPreset.custom,
        customRange: picked,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportAsync = ref.watch(financialReportProvider);
    final filterState = ref.watch(reportFilterProvider);
    final notifications = ref.watch(notificationsProvider).valueOrNull ?? [];
    final unreadCount = notifications.where((n) => !n.isRead).length;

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
          // ── Curved Top Header (Photo 5) ───────────────────────────────────
          _TopHeader(
            unreadCount: unreadCount,
            onBellTap: () => context.push('/notifications'),
          ),

          // ── Subheader: Financial Insights ─────────────────────────────────
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.bar_chart_rounded,
                      color: AppColors.primary,
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Financial Insights',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'Understand your money, make better choices',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Period Filter Chips (Photo 5) ─────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _PeriodChip(
                    label: 'This Month',
                    icon: Icons.calendar_today_rounded,
                    isSelected:
                        filterState.preset == ReportPeriodPreset.thisMonth,
                    onTap: () {
                      ref
                          .read(reportFilterProvider.notifier)
                          .state = const ReportFilterState(
                        preset: ReportPeriodPreset.thisMonth,
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _PeriodChip(
                    label: 'Last Month',
                    isSelected:
                        filterState.preset == ReportPeriodPreset.lastMonth,
                    onTap: () {
                      ref
                          .read(reportFilterProvider.notifier)
                          .state = const ReportFilterState(
                        preset: ReportPeriodPreset.lastMonth,
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _PeriodChip(
                    label: 'This Year',
                    isSelected:
                        filterState.preset == ReportPeriodPreset.thisYear,
                    onTap: () {
                      ref
                          .read(reportFilterProvider.notifier)
                          .state = const ReportFilterState(
                        preset: ReportPeriodPreset.thisYear,
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _PeriodChip(
                    label: 'Custom',
                    icon: Icons.keyboard_arrow_down_rounded,
                    isSelected: filterState.preset == ReportPeriodPreset.custom,
                    onTap: _pickDateRange,
                  ),
                ],
              ),
            ),
          ),

          // ── Scrollable Insights Body ──────────────────────────────────────
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => ref.invalidate(financialReportProvider),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  Builder(
                    builder: (context) {
                      final report =
                          reportAsync.valueOrNull ??
                          const FinancialReport(
                            totalIncome: 0.0,
                            totalExpense: 0.0,
                            netSavings: 0.0,
                            categoryBreakdown: [],
                          );

                      final currency = report.currency;
                      final totalIncome = report.totalIncome;
                      final totalExpense = report.totalExpense;
                      final netBalance = totalIncome - totalExpense;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── 3 Summary Cards Side-by-Side (Photo 5) ────────
                          _SummaryCardsRow(
                            totalIncome: totalIncome,
                            totalExpense: totalExpense,
                            netBalance: netBalance,
                            currency: currency,
                          ),
                          const SizedBox(height: 18),

                          // ── Spending Overview (Donut Chart + Legend) ───────
                          _SpendingOverviewCard(
                            currency: currency,
                            totalIncome: totalIncome,
                            totalExpense: totalExpense,
                            categories: report.categoryBreakdown,
                          ),
                          const SizedBox(height: 18),

                          // ── Money Trend (Line / Area Chart) ───────────────
                          _MoneyTrendCard(
                            currency: currency,
                            trends: report.trends,
                            netBalance: netBalance,
                          ),
                          const SizedBox(height: 18),

                          // ── Helpful Insights (Photo 5) ────────────────────
                          _HelpfulInsightsSection(
                            totalIncome: totalIncome,
                            totalExpense: totalExpense,
                            categories: report.categoryBreakdown,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top Header with Curved Brand Background ──────────────────────────────────

class _TopHeader extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onBellTap;

  const _TopHeader({required this.unreadCount, required this.onBellTap});

  @override
  Widget build(BuildContext context) {
    return Container(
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
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Center(
                  child: Icon(Icons.eco_rounded, color: Colors.white, size: 20),
                ),
              ),
              const SizedBox(width: 10),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'HISABE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    'Manage Money Easily',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              const Spacer(),

              // Bell icon
              GestureDetector(
                onTap: onBellTap,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            unreadCount > 9 ? '9+' : '$unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Avatar
              const AppUserAvatar(size: 38),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Period Chip Button ────────────────────────────────────────────────────────

class _PeriodChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _PeriodChip({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : const Color(0xFFE2E8F0),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 3 Summary Cards Row (Photo 5) ─────────────────────────────────────────────

class _SummaryCardsRow extends StatelessWidget {
  final double totalIncome;
  final double totalExpense;
  final double netBalance;
  final String currency;

  const _SummaryCardsRow({
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');
    final savingsRate = totalIncome > 0
        ? (((totalIncome - totalExpense) / totalIncome) * 100).round()
        : 0;
    final expenseRate = totalIncome > 0
        ? ((totalExpense / totalIncome) * 100).round()
        : 0;

    return Row(
      children: [
        // Money Received
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFC8E6C9)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2E7D32),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.attach_money_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Money Received',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2E7D32),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '$currency ${fmt.format(totalIncome)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1B5E20),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    totalIncome > 0 ? 'Income Active' : 'No Income',
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Money Spent
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFCDD2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD32F2F),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Money Spent',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFC62828),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '$currency ${fmt.format(totalExpense)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFB71C1C),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    totalIncome > 0
                        ? '$expenseRate% of income'
                        : (totalExpense > 0 ? '100% of spend' : '0%'),
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFC62828),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Net Balance
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2F1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFB2DFDB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFF00796B),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.balance_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Net Balance',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF00695C),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '$currency ${fmt.format(netBalance)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: netBalance >= 0
                        ? const Color(0xFF004D40)
                        : const Color(0xFFB71C1C),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    netBalance >= 0
                        ? 'Safe (${savingsRate}% saved)'
                        : 'Deficit',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: netBalance >= 0
                          ? const Color(0xFF00796B)
                          : const Color(0xFFC62828),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Spending Overview (Donut Chart + Category Breakdown) (Photo 5) ─────────────

class _SpendingOverviewCard extends StatelessWidget {
  final String currency;
  final double totalIncome;
  final double totalExpense;
  final List<CategorySpending> categories;

  const _SpendingOverviewCard({
    required this.currency,
    required this.totalIncome,
    required this.totalExpense,
    required this.categories,
  });

  static const List<Color> _palette = [
    Color(0xFFF59E0B), // Food & Drinks - Amber
    Color(0xFF3B82F6), // Bills & Utilities - Blue
    Color(0xFF8B5CF6), // Transport - Purple
    Color(0xFF10B981), // Other - Emerald
    Color(0xFFEC4899), // Pink
  ];

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');
    final effectiveTotal = totalExpense > 0
        ? totalExpense
        : categories.fold<double>(0.0, (s, c) => s + c.amount);

    final percentSpent = totalIncome > 0
        ? ((totalExpense / totalIncome) * 100).clamp(0, 100).round()
        : (effectiveTotal > 0 ? 100 : 0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.pie_chart_rounded,
                size: 20,
                color: AppColors.textPrimary,
              ),
              SizedBox(width: 8),
              Text(
                'Spending Overview',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              // Donut Chart on Left
              SizedBox(
                width: 110,
                height: 110,
                child: CustomPaint(
                  painter: _DonutChartPainter(
                    categories: categories,
                    total: effectiveTotal,
                    palette: _palette,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$percentSpent%',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Text(
                          'Spent',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),

              // Categories Legend on Right
              Expanded(
                child: Column(
                  children: categories.isEmpty
                      ? [
                          const Text(
                            'No spending recorded for this period.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ]
                      : categories.take(4).map((c) {
                          final idx = categories.indexOf(c);
                          final color = _palette[idx % _palette.length];
                          final pct = effectiveTotal > 0
                              ? ((c.amount / effectiveTotal) * 100).round()
                              : 0;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    c.category,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '$currency ${fmt.format(c.amount)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$pct%',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<CategorySpending> categories;
  final double total;
  final List<Color> palette;

  _DonutChartPainter({
    required this.categories,
    required this.total,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 14.0;

    final paintBg = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius - strokeWidth / 2, paintBg);

    if (total <= 0 || categories.isEmpty) return;

    double startAngle = -math.pi / 2;
    for (int i = 0; i < categories.length; i++) {
      final sweepAngle = (categories[i].amount / total) * 2 * math.pi;
      final paint = Paint()
        ..color = palette[i % palette.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
        startAngle,
        sweepAngle - 0.05,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) => true;
}

// ── Money Trend Card (Photo 5) ────────────────────────────────────────────────

class _MoneyTrendCard extends StatelessWidget {
  final String currency;
  final List<CashFlowTrend> trends;
  final double netBalance;

  const _MoneyTrendCard({
    required this.currency,
    required this.trends,
    required this.netBalance,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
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
                    Icons.trending_up_rounded,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Money Trend',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D5C3A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$currency ${fmt.format(netBalance)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Custom Line Chart
          SizedBox(
            height: 120,
            width: double.infinity,
            child: CustomPaint(
              painter: _LineTrendPainter(
                trends: trends,
                netBalance: netBalance,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // X-Axis labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'Week 1',
                style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
              ),
              Text(
                'Week 2',
                style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
              ),
              Text(
                'Week 3',
                style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
              ),
              Text(
                'Week 4',
                style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LineTrendPainter extends CustomPainter {
  final List<CashFlowTrend> trends;
  final double netBalance;

  _LineTrendPainter({required this.trends, required this.netBalance});

  @override
  void paint(Canvas canvas, Size size) {
    List<double> values;
    if (trends.isNotEmpty) {
      values = trends.map((t) => t.net).toList();
    } else {
      // Calculate 4 progressive weekly points based on net balance
      values = [
        netBalance * 0.25,
        netBalance * 0.55,
        netBalance * 0.70,
        netBalance,
      ];
    }

    final minVal = values.reduce((a, b) => a < b ? a : b);
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final range = (maxVal - minVal).abs() > 0 ? (maxVal - minVal).abs() : 1.0;

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x =
          (size.width / (values.length - 1 > 0 ? values.length - 1 : 1)) * i;
      final normalized = (values[i] - minVal) / range;
      final y = size.height * 0.85 - (normalized * size.height * 0.7);
      points.add(Offset(x, y.clamp(size.height * 0.1, size.height * 0.9)));
    }

    if (points.isEmpty) return;

    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x3310B981), Color(0x0010B981)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = const Color(0xFF10B981)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = const Color(0xFF10B981);
    final dotInner = Paint()..color = Colors.white;

    for (final p in points) {
      canvas.drawCircle(p, 5, dotPaint);
      canvas.drawCircle(p, 2.5, dotInner);
    }
  }

  @override
  bool shouldRepaint(covariant _LineTrendPainter oldDelegate) => true;
}

// ── Helpful Insights Section (Photo 5) ────────────────────────────────────────

class _HelpfulInsightsSection extends StatelessWidget {
  final double totalIncome;
  final double totalExpense;
  final List<CategorySpending> categories;

  const _HelpfulInsightsSection({
    required this.totalIncome,
    required this.totalExpense,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    final topCat = categories.isNotEmpty
        ? categories.first.category
        : 'General Expenses';
    final topCatAmount = categories.isNotEmpty ? categories.first.amount : 0.0;
    final topCatPercent = (totalExpense > 0 && categories.isNotEmpty)
        ? ((topCatAmount / totalExpense) * 100).round()
        : 0;

    final netSavings = totalIncome - totalExpense;
    final savingsRate = totalIncome > 0
        ? ((netSavings / totalIncome) * 100).round()
        : 0;

    final String firstInsightTitle;
    final String firstInsightSub;
    final Color firstInsightBg;
    final Color firstInsightColor;
    final IconData firstInsightIcon;

    if (totalExpense > 0 && totalIncome > 0) {
      if (netSavings >= 0) {
        firstInsightTitle =
            'You saved $savingsRate% of your income this period.';
        firstInsightSub =
            'Great job staying within your means and building reserves.';
        firstInsightBg = const Color(0xFFDCFCE7);
        firstInsightColor = const Color(0xFF16A34A);
        firstInsightIcon = Icons.savings_rounded;
      } else {
        firstInsightTitle =
            'Expenses exceed income by ${NumberFormat("#,##0.00").format(netSavings.abs())} ETB.';
        firstInsightSub =
            'Review discretionary spending to return to a positive balance.';
        firstInsightBg = const Color(0xFFFEE2E2);
        firstInsightColor = const Color(0xFFDC2626);
        firstInsightIcon = Icons.warning_amber_rounded;
      }
    } else if (totalIncome > 0) {
      firstInsightTitle = '100% of your earnings are currently preserved.';
      firstInsightSub = 'No outgoing expenses recorded in this period yet.';
      firstInsightBg = const Color(0xFFDCFCE7);
      firstInsightColor = const Color(0xFF16A34A);
      firstInsightIcon = Icons.account_balance_wallet_rounded;
    } else {
      firstInsightTitle =
          'Add transactions to see personalized savings trends.';
      firstInsightSub =
          'Track income and expenses to unlock smart AI budgeting tips.';
      firstInsightBg = const Color(0xFFEFF6FF);
      firstInsightColor = const Color(0xFF2563EB);
      firstInsightIcon = Icons.insights_rounded;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.lightbulb_rounded,
                  size: 20,
                  color: Color(0xFF0D5C3A),
                ),
                SizedBox(width: 8),
                Text(
                  'Helpful Insights',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () => context.push('/reports/overview'),
              child: const Row(
                children: [
                  Text(
                    'See All',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        _InsightCard(
          icon: firstInsightIcon,
          iconBg: firstInsightBg,
          iconColor: firstInsightColor,
          title: firstInsightTitle,
          subtitle: firstInsightSub,
        ),
        const SizedBox(height: 10),

        if (categories.isNotEmpty)
          _InsightCard(
            icon: Icons.pie_chart_outline_rounded,
            iconBg: const Color(0xFFD1FAE5),
            iconColor: const Color(0xFF0D5C3A),
            title: '$topCat takes $topCatPercent% of your total expenses.',
            subtitle:
                'You spent ETB ${NumberFormat("#,##0.00").format(topCatAmount)} on $topCat.',
          )
        else
          _InsightCard(
            icon: Icons.category_rounded,
            iconBg: const Color(0xFFF1F5F9),
            iconColor: const Color(0xFF475569),
            title: 'No category expenses recorded yet.',
            subtitle: 'Log expenses to view category-specific distributions.',
          ),
        const SizedBox(height: 10),

        _InsightCard(
          icon: Icons.track_changes_rounded,
          iconBg: const Color(0xFFFFE4E6),
          iconColor: const Color(0xFFE11D48),
          title: netSavings >= 0
              ? 'Cash flow is positive and healthy.'
              : 'Deficit alert for this active period.',
          subtitle: netSavings >= 0
              ? 'Net balance: +ETB ${NumberFormat("#,##0.00").format(netSavings)}.'
              : 'Deficit balance: -ETB ${NumberFormat("#,##0.00").format(netSavings.abs())}.',
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _InsightCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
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
    );
  }
}
