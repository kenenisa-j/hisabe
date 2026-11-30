import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../app/theme/app_colors.dart';
import '../../../budgets/presentation/providers/budget_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../../transactions/domain/models/transaction.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';

class SpendingAnalysisScreen extends ConsumerStatefulWidget {
  const SpendingAnalysisScreen({super.key});

  @override
  ConsumerState<SpendingAnalysisScreen> createState() => _SpendingAnalysisScreenState();
}

class _SpendingAnalysisScreenState extends ConsumerState<SpendingAnalysisScreen> {
  int _selectedPeriod = 0; // 0=This Month, 1=Last Month, 2=Last 3 Months, 3=This Year

  static const _periods = ['This Month', 'Last Month', 'Last 3 Months', 'This Year'];

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(filteredTransactionsProvider);
    final notifications = ref.watch(notificationsProvider).valueOrNull ?? [];
    final unreadCount = notifications.where((n) => !n.isRead).length;

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F7),
      body: Column(
        children: [
          _buildHeader(context, unreadCount),
          Expanded(
            child: transactionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
              error: (_, __) => _buildScrollContent(context, [], 0, 0),
              data: (txns) {
                final expenses = txns.where((t) => t.type == TransactionType.expense).toList();
                final totalSpent = expenses.fold(0.0, (s, t) => s + t.amount);
                // Compute previous period expenses for the subtitle % change
                final now = DateTime.now();
                final thisMonthStart = DateTime(now.year, now.month, 1);
                final prevMonthStart = DateTime(now.year, now.month - 1, 1);
                final thisMonthExpenses = txns
                    .where((t) =>
                        t.type == TransactionType.expense &&
                        !t.date.isBefore(thisMonthStart))
                    .fold(0.0, (s, t) => s + t.amount);
                final prevMonthExpenses = txns
                    .where((t) =>
                        t.type == TransactionType.expense &&
                        !t.date.isBefore(prevMonthStart) &&
                        t.date.isBefore(thisMonthStart))
                    .fold(0.0, (s, t) => s + t.amount);
                String spentSubtitle;
                if (prevMonthExpenses > 0) {
                  final pctChange = ((thisMonthExpenses - prevMonthExpenses) / prevMonthExpenses * 100).round();
                  spentSubtitle = pctChange >= 0 ? '+$pctChange% vs last month' : '$pctChange% vs last month';
                } else {
                  spentSubtitle = thisMonthExpenses > 0 ? 'No prior month data' : 'No expenses yet';
                }
                // Get total budget from real budget data
                final budgetsAsync = ref.watch(budgetsProvider);
                final totalBudget = budgetsAsync.valueOrNull?.fold(0.0, (s, b) => s + b.limit) ?? 0.0;
                return _buildScrollContent(context, expenses, totalSpent, totalBudget, spentSubtitle: spentSubtitle);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int unreadCount) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F5A37), Color(0xFF137547)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.eco_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('HISABE',
                          style: TextStyle(
                              color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                      Text('Manage Money Easily',
                          style: TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => context.push('/notifications'),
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
                          child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 20),
                        ),
                        if (unreadCount > 0)
                          Positioned(
                            top: -2,
                            right: -2,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                              child: Center(
                                child: Text(
                                  unreadCount > 9 ? '9+' : '$unreadCount',
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => context.push('/settings/profile'),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person_outline_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => context.pop(),
                child: const Row(
                  children: [
                    Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Spending Analysis',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    SizedBox(width: 26),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScrollContent(BuildContext context, List<TransactionModel> expenses, double totalSpent, double totalBudget, {String? spentSubtitle}) {
    final fmt = NumberFormat('#,##0');
    final pct = totalBudget > 0 ? (totalSpent / totalBudget * 100).clamp(0, 100).round() : 0;

    // Category breakdown (mock/computed)
    final categoryData = _computeCategories(expenses);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
      children: [
        // Period tabs
        _PeriodTabBar(
          periods: _periods,
          selectedIndex: _selectedPeriod,
          onTap: (i) => setState(() => _selectedPeriod = i),
        ),
        const SizedBox(height: 16),

        // Top 3 summary cards
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                label: 'Total Spent',
                value: 'ETB ${fmt.format(totalSpent)}',
                subtitle: spentSubtitle,
                subtitleColor: spentSubtitle != null && spentSubtitle.startsWith('+')
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF16A34A),
                icon: Icons.account_balance_wallet_rounded,
                iconBg: const Color(0xFF1565C0),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryCard(
                label: 'Total Budget',
                value: 'ETB ${fmt.format(totalBudget)}',
                icon: Icons.account_balance_wallet_rounded,
                iconBg: const Color(0xFF1565C0),
              ),
            ),
            const SizedBox(width: 10),
            // Circular gauge
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                            value: pct / 100,
                            strokeWidth: 7,
                            backgroundColor: const Color(0xFFE2E8F0),
                            valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                            strokeCap: StrokeCap.round,
                          ),
                          Center(
                            child: Text(
                              '$pct%',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F3E28),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text('Budget Used',
                        style: TextStyle(fontSize: 11, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Spending Trend chart card
        _ChartCard(
          title: 'Spending Trend',
          period: _periods[_selectedPeriod],
          onPeriodTap: () {},
          child: _SpendingTrendChart(
            expenses: expenses,
            budgetLimit: totalBudget,
          ),
        ),
        const SizedBox(height: 20),

        // Spending by Category
        _SpendingByCategoryCard(
          categories: categoryData,
          totalSpent: totalSpent,
        ),
        const SizedBox(height: 20),

        // Bottom 2-column row
        Builder(builder: (context) {
          final topDay = _computeTopSpendingDay(expenses);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEBF7F0),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.emoji_events_rounded,
                                color: AppColors.primary, size: 18),
                          ),
                          const SizedBox(width: 8),
                          const Text('Top Spending Day',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEBF7F0),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: const Icon(Icons.calendar_today_rounded,
                                color: AppColors.primary, size: 15),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  topDay.$1,
                                  style: const TextStyle(
                                      fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F3E28)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'ETB ${fmt.format(topDay.$2)}',
                                  style: const TextStyle(
                                      fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF107C41)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        expenses.isNotEmpty ? 'Highest spending recorded' : 'No expenses recorded',
                        style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEBF7F0),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.lightbulb_outline_rounded,
                                color: AppColors.primary, size: 18),
                          ),
                          const SizedBox(width: 8),
                          const Text('Key Insights',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (totalBudget > 0 && pct <= 100)
                        _insightRow("You're on track with your budget ($pct% used).")
                      else if (totalBudget > 0 && pct > 100)
                        _insightRow("You've exceeded your budget limit.")
                      else
                        _insightRow("Set up a budget to track spending limits."),
                      const SizedBox(height: 6),
                      if (categoryData.isNotEmpty)
                        _insightRow("${categoryData.first.name} takes ${(categoryData.first.pct * 100).round()}% of spending.")
                      else
                        _insightRow("Record expenses to see category breakdown."),
                      const SizedBox(height: 6),
                      _insightRow("Review your daily expenses regularly."),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
        const SizedBox(height: 20),

        // Tip card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF8EE),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFB6E8C8)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tip',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                    const SizedBox(height: 2),
                    Text(
                      totalBudget > 0
                          ? "You've spent $pct% of your budget. Keep it up and avoid overspending!"
                          : "Track your expenses and set a budget to stay in control of your money.",
                      style: const TextStyle(fontSize: 12, color: Color(0xFF5B7E6D)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _insightRow(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 14),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D)))),
      ],
    );
  }

  (String, double) _computeTopSpendingDay(List<TransactionModel> expenses) {
    if (expenses.isEmpty) return ('No spending yet', 0.0);
    final Map<String, double> byDay = {};
    final fmt = DateFormat('MMM d, yyyy');
    for (final t in expenses) {
      final k = fmt.format(t.date);
      byDay[k] = (byDay[k] ?? 0.0) + t.amount;
    }
    final top = byDay.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return (top.key, top.value);
  }

  List<_CategoryData> _computeCategories(List<TransactionModel> expenses) {
    if (expenses.isEmpty) {
      return [];
    }
    final Map<String, double> cats = {};
    for (final t in expenses) {
      cats[t.category] = (cats[t.category] ?? 0) + t.amount;
    }
    final total = cats.values.fold(0.0, (s, v) => s + v);
    final colors = [
      const Color(0xFF107C41),
      const Color(0xFF2563EB),
      const Color(0xFFF59E0B),
      const Color(0xFF8B5CF6)
    ];
    int i = 0;
    final sorted = cats.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(4).map((e) {
      final color = colors[i % colors.length];
      i++;
      return _CategoryData(e.key, e.value, total > 0 ? e.value / total : 0.0, color, Icons.category_rounded);
    }).toList();
  }
}

// ── Shared Widgets ────────────────────────────────────────────────────────────

class _PeriodTabBar extends StatelessWidget {
  final List<String> periods;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _PeriodTabBar({
    required this.periods,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: List.generate(periods.length, (i) {
          final selected = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onTap(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (i == 0 && selected)
                      const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 13),
                    if (i != 0)
                      Icon(Icons.calendar_today_rounded,
                          color: selected ? Colors.white : const Color(0xFF5B7E6D), size: 11),
                    const SizedBox(width: 3),
                    Text(
                      periods[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? Colors.white : const Color(0xFF5B7E6D),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final Color? subtitleColor;
  final IconData icon;
  final Color iconBg;

  const _SummaryCard({
    required this.label,
    required this.value,
    this.subtitle,
    this.subtitleColor,
    required this.icon,
    required this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 8),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!,
                style: TextStyle(fontSize: 10, color: subtitleColor ?? const Color(0xFF5B7E6D), fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String period;
  final VoidCallback onPeriodTap;
  final Widget child;

  const _ChartCard({
    required this.title,
    required this.period,
    required this.onPeriodTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.pie_chart_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
              const Spacer(),
              GestureDetector(
                onTap: onPeriodTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEBF7F0),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFB6E8C8)),
                  ),
                  child: Row(
                    children: [
                      Text(period,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SpendingTrendChart extends StatelessWidget {
  final List<TransactionModel> expenses;
  final double budgetLimit;

  const _SpendingTrendChart({
    this.expenses = const [],
    this.budgetLimit = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    const weeks = ['Week 1', 'Week 2', 'Week 3', 'Week 4'];
    final weekly = [0.0, 0.0, 0.0, 0.0];
    for (final t in expenses) {
      final day = t.date.day;
      if (day <= 7) {
        weekly[0] += t.amount;
      } else if (day <= 14) {
        weekly[1] += t.amount;
      } else if (day <= 21) {
        weekly[2] += t.amount;
      } else {
        weekly[3] += t.amount;
      }
    }
    final values = [
      weekly[0],
      weekly[0] + weekly[1],
      weekly[0] + weekly[1] + weekly[2],
      weekly[0] + weekly[1] + weekly[2] + weekly[3],
    ];
    final totalSpent = values.last;
    final maxY = [budgetLimit, totalSpent, 1000.0].reduce((a, b) => a > b ? a : b) * 1.2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Legend
        Row(
          children: [
            _legendDot('Your Spending', AppColors.primary),
            const SizedBox(width: 16),
            _legendDash('Budget Limit', const Color(0xFF2563EB)),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 140,
          child: CustomPaint(
            painter: _LineChartPainter(
              values: values,
              maxY: maxY,
              budgetLimit: budgetLimit,
              lineColor: AppColors.primary,
              budgetColor: const Color(0xFF2563EB),
            ),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: weeks
              .map((w) => Text(w, style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D))))
              .toList(),
        ),
      ],
    );
  }

  Widget _legendDot(String label, Color color) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D))),
      ],
    );
  }

  Widget _legendDash(String label, Color color) {
    return Row(
      children: [
        Container(width: 14, height: 2, color: color),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D))),
      ],
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> values;
  final double maxY;
  final double budgetLimit;
  final Color lineColor;
  final Color budgetColor;

  _LineChartPainter({
    required this.values,
    required this.maxY,
    required this.budgetLimit,
    required this.lineColor,
    required this.budgetColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Y-axis labels
    final textStyle = const TextStyle(fontSize: 9, color: Color(0xFF5B7E6D));
    final yLabels = ['50k', '40k', '30k', '20k', '10k', '0'];
    for (int i = 0; i < yLabels.length; i++) {
      final tp = TextPainter(
        text: TextSpan(text: yLabels[i], style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, i * h / 5 - 5));
    }

    final chartLeft = 28.0;
    final chartWidth = w - chartLeft;

    // Grid lines
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 0.8;
    for (int i = 0; i <= 5; i++) {
      final y = i * h / 5;
      canvas.drawLine(Offset(chartLeft, y), Offset(w, y), gridPaint);
    }

    // Budget limit line (dashed)
    final budgetY = h - (budgetLimit / maxY) * h;
    final dashPaint = Paint()
      ..color = budgetColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    double x = chartLeft;
    while (x < w) {
      canvas.drawLine(Offset(x, budgetY), Offset(x + 6, budgetY), dashPaint);
      x += 10;
    }

    // Filled area
    final n = values.length;
    final points = List.generate(n, (i) {
      final px = chartLeft + (i / (n - 1)) * chartWidth;
      final py = h - (values[i] / maxY) * h;
      return Offset(px, py);
    });

    final fillPath = Path();
    fillPath.moveTo(points.first.dx, h);
    for (final p in points) {
      fillPath.lineTo(p.dx, p.dy);
    }
    fillPath.lineTo(points.last.dx, h);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [lineColor.withValues(alpha: 0.3), lineColor.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(chartLeft, 0, chartWidth, h));
    canvas.drawPath(fillPath, fillPaint);

    // Line
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(linePath, linePaint);

    // Dots
    final dotPaint = Paint()..color = lineColor;
    for (final p in points) {
      canvas.drawCircle(p, 4, dotPaint);
      canvas.drawCircle(p, 2.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CategoryData {
  final String name;
  final double amount;
  final double pct;
  final Color color;
  final IconData icon;

  _CategoryData(this.name, this.amount, this.pct, this.color, this.icon);
}

class _SpendingByCategoryCard extends StatelessWidget {
  final List<_CategoryData> categories;
  final double totalSpent;

  const _SpendingByCategoryCard({required this.categories, required this.totalSpent});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0');

    if (categories.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.pie_chart_rounded, color: AppColors.primary, size: 20),
                SizedBox(width: 8),
                Text('Spending by Category',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long_outlined, size: 36, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    const Text(
                      'No spending recorded for this period',
                      style: TextStyle(fontSize: 13, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final cats = categories;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.pie_chart_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Text('Spending by Category',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              // Donut chart
              SizedBox(
                width: 90,
                height: 90,
                child: CustomPaint(
                  painter: _DonutChartPainter(
                    segments: cats.map((c) => _DonutSegment(c.pct, c.color)).toList(),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${fmt.format(totalSpent)}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
                        ),
                        const Text('ETB',
                            style: TextStyle(fontSize: 9, color: Color(0xFF5B7E6D))),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: cats.map((c) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(c.icon, color: c.color, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(c.name,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF0F3E28), fontWeight: FontWeight.w500)),
                          ),
                          Text('${fmt.format(c.amount)} ETB',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D))),
                          const SizedBox(width: 6),
                          Container(
                            width: 30,
                            height: 6,
                            decoration: BoxDecoration(
                              color: c.color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text('${(c.pct * 100).round()}%',
                              style: TextStyle(fontSize: 11, color: c.color, fontWeight: FontWeight.w700)),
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

class _DonutSegment {
  final double value;
  final Color color;
  _DonutSegment(this.value, this.color);
}

class _DonutChartPainter extends CustomPainter {
  final List<_DonutSegment> segments;
  _DonutChartPainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 14.0;
    final rect = Rect.fromCircle(center: center, radius: radius - strokeWidth / 2);

    double startAngle = -3.14159 / 2;
    for (final seg in segments) {
      final sweepAngle = seg.value * 2 * 3.14159;
      final paint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweepAngle - 0.05, false, paint);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
