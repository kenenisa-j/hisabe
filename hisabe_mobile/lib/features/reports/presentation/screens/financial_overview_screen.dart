import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../app/theme/app_colors.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../../transactions/domain/models/transaction.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';

class FinancialOverviewScreen extends ConsumerStatefulWidget {
  const FinancialOverviewScreen({super.key});

  @override
  ConsumerState<FinancialOverviewScreen> createState() => _FinancialOverviewScreenState();
}

class _FinancialOverviewScreenState extends ConsumerState<FinancialOverviewScreen> {
  int _selectedPeriod = 0;
  static const _periods = ['This Month', 'Last Month', 'Last 3 Months', 'This Year'];

  // Returns the start date for the currently selected period
  DateTime _getPeriodStart() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 0: return DateTime(now.year, now.month, 1);
      case 1: return DateTime(now.year, now.month - 1, 1);
      case 2: return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 90));
      case 3: return DateTime(now.year, 1, 1);
      default: return DateTime(now.year, now.month, 1);
    }
  }

  // Returns the end date for the currently selected period
  DateTime _getPeriodEnd() {
    final now = DateTime.now();
    if (_selectedPeriod == 1) {
      // Last month: last day of previous month
      return DateTime(now.year, now.month, 0, 23, 59, 59);
    }
    return now;
  }

  // Returns start of the previous period (for % comparisons)
  DateTime _getPrevPeriodStart() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 0: return DateTime(now.year, now.month - 1, 1);
      case 1: return DateTime(now.year, now.month - 2, 1);
      case 2: return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 180));
      case 3: return DateTime(now.year - 1, 1, 1);
      default: return DateTime(now.year, now.month - 1, 1);
    }
  }

  DateTime _getPrevPeriodEnd() {
    return _getPeriodStart().subtract(const Duration(seconds: 1));
  }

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
              error: (_, __) => _buildContent(context, const []),
              data: (allTxns) => _buildContent(context, allTxns),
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
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                      Text('Manage Money Easily', style: TextStyle(color: Colors.white70, fontSize: 11)),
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
                                child: Text('$unreadCount',
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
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
                        'Financial Overview',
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

  Widget _buildContent(BuildContext context, List<TransactionModel> allTxns) {
    final fmt = NumberFormat('#,##0');
    final periodStart = _getPeriodStart();
    final periodEnd = _getPeriodEnd();
    final prevStart = _getPrevPeriodStart();
    final prevEnd = _getPrevPeriodEnd();

    // Filter transactions to current period
    final txns = allTxns.where((t) =>
        !t.date.isBefore(periodStart) && !t.date.isAfter(periodEnd)).toList();

    // Filter transactions to previous period
    final prevTxns = allTxns.where((t) =>
        !t.date.isBefore(prevStart) && !t.date.isAfter(prevEnd)).toList();

    // Current period totals
    final totalIncome = txns
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final totalExpense = txns
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    final balance = totalIncome - totalExpense;
    final savings = balance > 0 ? balance : 0.0;
    final expPct = totalIncome > 0 ? ((totalExpense / totalIncome) * 100).round() : 0;
    final savingsPct = totalIncome > 0 ? ((savings / totalIncome) * 100).round() : 0;
    final healthScore = totalIncome > 0
        ? ((1.0 - (totalExpense / totalIncome).clamp(0.0, 1.0)) * 100).round()
        : 0;

    // Previous period totals
    final prevIncome = prevTxns
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final prevExpense = prevTxns
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    final prevBalance = prevIncome - prevExpense;

    // Calculate % changes vs previous period
    String _pctChange(double current, double previous) {
      if (previous == 0) {
        if (current == 0) return 'No data yet';
        return 'New this period';
      }
      final pct = ((current - previous) / previous * 100).round();
      return pct >= 0 ? '+$pct% vs last period' : '$pct% vs last period';
    }
    final balanceChangeTxt = _pctChange(balance, prevBalance);
    final incomeChangeTxt = _pctChange(totalIncome, prevIncome);

    // Health label derived from score
    String healthLabel;
    String healthMessage;
    if (totalIncome == 0) {
      healthLabel = 'No Data';
      healthMessage = 'Add income transactions to see your financial health.';
    } else if (healthScore >= 81) {
      healthLabel = 'Excellent';
      healthMessage = 'Great financial discipline! Keep it up.';
    } else if (healthScore >= 61) {
      healthLabel = 'Good';
      healthMessage = "You're on track to reach your financial goals.";
    } else if (healthScore >= 31) {
      healthLabel = 'Fair';
      healthMessage = "You're making progress. Try to reduce expenses.";
    } else {
      healthLabel = 'Poor';
      healthMessage = 'Review your spending habits to improve your finances.';
    }

    // Key Insights — derived from real data
    String insight1, insight2, insight3;
    if (totalIncome == 0 && totalExpense == 0) {
      insight1 = 'No transactions found for this period.';
      insight2 = 'Add income and expenses to see insights.';
      insight3 = 'Use Bank SMS scan to auto-import transactions.';
    } else {
      // Insight 1: spending change
      if (prevExpense == 0) {
        insight1 = totalExpense > 0
            ? 'ETB ${fmt.format(totalExpense)} spent this period.'
            : 'No expenses recorded this period.';
      } else {
        final spendDiff = ((totalExpense - prevExpense) / prevExpense * 100).round();
        insight1 = spendDiff < 0
            ? 'Your spending is ${spendDiff.abs()}% lower than last period.'
            : spendDiff > 0
                ? 'Your spending is $spendDiff% higher than last period.'
                : 'Your spending is the same as last period.';
      }
      // Insight 2: savings rate
      insight2 = totalIncome > 0
          ? 'You saved $savingsPct% of your income this period.'
          : 'No income recorded this period.';
      // Insight 3: balance change
      if (prevBalance == 0 && balance == 0) {
        insight3 = 'No balance activity yet.';
      } else if (prevBalance == 0) {
        insight3 = balance > 0
            ? 'Your balance is ETB ${fmt.format(balance)} this period.'
            : 'Your expenses exceed your income.';
      } else {
        final balDiff = ((balance - prevBalance) / prevBalance.abs() * 100).round();
        insight3 = balDiff >= 0
            ? 'Your balance increased by ${balDiff.abs()}% vs last period.'
            : 'Your balance decreased by ${balDiff.abs()}% vs last period.';
      }
    }

    // Dynamic tip
    String tipText;
    if (totalIncome == 0) {
      tipText = 'Start by adding your income to track your finances.';
    } else if (savingsPct >= 20) {
      tipText = "Great job! You're saving $savingsPct% of your income. Keep it up!";
    } else if (savingsPct > 0) {
      tipText = "You're saving $savingsPct% of your income. Try to reach 20% for a healthy budget.";
    } else if (totalExpense > totalIncome) {
      tipText = 'Your expenses exceed your income this period. Review your spending.';
    } else {
      tipText = 'Keep your expenses in check and save more for your goals!';
    }

    // Weekly calculations for dual line trend
    final weeklyIncome = [0.0, 0.0, 0.0, 0.0];
    final weeklyExpense = [0.0, 0.0, 0.0, 0.0];
    for (final t in txns) {
      final day = t.date.day;
      final bucket = day <= 7 ? 0 : day <= 14 ? 1 : day <= 21 ? 2 : 3;
      if (t.type == TransactionType.income) {
        weeklyIncome[bucket] += t.amount;
      } else if (t.type == TransactionType.expense) {
        weeklyExpense[bucket] += t.amount;
      }
    }
    final cumIncome = [
      weeklyIncome[0],
      weeklyIncome[0] + weeklyIncome[1],
      weeklyIncome[0] + weeklyIncome[1] + weeklyIncome[2],
      weeklyIncome[0] + weeklyIncome[1] + weeklyIncome[2] + weeklyIncome[3],
    ];
    final cumExpense = [
      weeklyExpense[0],
      weeklyExpense[0] + weeklyExpense[1],
      weeklyExpense[0] + weeklyExpense[1] + weeklyExpense[2],
      weeklyExpense[0] + weeklyExpense[1] + weeklyExpense[2] + weeklyExpense[3],
    ];
    final maxY = [cumIncome.last, cumExpense.last, 1000.0].reduce((a, b) => a > b ? a : b) * 1.25;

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

        // 3 Summary cards
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                label: 'Total Balance',
                value: 'ETB ${fmt.format(balance)}',
                subtitle: balanceChangeTxt,
                subtitleColor: balance >= prevBalance ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                icon: Icons.account_balance_wallet_rounded,
                iconBg: const Color(0xFF1565C0),
                borderColor: const Color(0xFFBFDBFE),
                bgColor: const Color(0xFFEFF6FF),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryCard(
                label: 'Total Expenses',
                value: 'ETB ${fmt.format(totalExpense)}',
                subtitle: '$expPct% of income',
                subtitleColor: const Color(0xFFDC2626),
                icon: Icons.arrow_downward_rounded,
                iconBg: const Color(0xFFDC2626),
                borderColor: const Color(0xFFFECACA),
                bgColor: const Color(0xFFFEF2F2),
                iconIsDown: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryCard(
                label: 'Total Income',
                value: 'ETB ${fmt.format(totalIncome)}',
                subtitle: incomeChangeTxt,
                subtitleColor: totalIncome >= prevIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                icon: Icons.arrow_upward_rounded,
                iconBg: const Color(0xFF16A34A),
                borderColor: const Color(0xFFBBF7D0),
                bgColor: const Color(0xFFF0FDF4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Financial Summary donut chart
        Container(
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
                  Icon(Icons.bar_chart_rounded, color: AppColors.primary, size: 20),
                  SizedBox(width: 8),
                  Text('Your Financial Summary',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  SizedBox(
                    width: 100,
                    height: 100,
                    child: CustomPaint(
                      painter: _DonutChartPainter(segments: [
                        _DonutSegment(
                          totalIncome > 0 ? (totalIncome / (totalIncome + totalExpense + 0.001)) : 0.5,
                          AppColors.primary,
                        ),
                        _DonutSegment(
                          totalExpense > 0 ? (totalExpense / (totalIncome + totalExpense + 0.001)) : 0.5,
                          const Color(0xFF2563EB),
                        ),
                      ]),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('ETB', style: const TextStyle(fontSize: 9, color: Color(0xFF5B7E6D))),
                            Text(
                              fmt.format(balance),
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
                            ),
                            const Text('Balance', style: TextStyle(fontSize: 9, color: Color(0xFF5B7E6D))),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      children: [
                        _summaryRow('Income', 'ETB ${fmt.format(totalIncome)}', '100%', AppColors.primary),
                        const SizedBox(height: 10),
                        _summaryRow('Expenses', 'ETB ${fmt.format(totalExpense)}', '$expPct%', const Color(0xFF2563EB)),
                        const SizedBox(height: 10),
                        _summaryRow('Savings', 'ETB ${fmt.format(savings.round())}', '$savingsPct%', const Color(0xFFF59E0B)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Spending vs Income Trend
        Container(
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
                  const Flexible(
                    child: Text('Spending vs Income Trend',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28)),
                        overflow: TextOverflow.ellipsis),
                  ),
                  const Spacer(),
                  _legendDot('Income', AppColors.primary),
                  const SizedBox(width: 10),
                  _legendDot('Expenses', const Color(0xFF2563EB)),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 120,
                child: CustomPaint(
                  painter: _DualLineChartPainter(
                    incomeValues: cumIncome,
                    expenseValues: cumExpense,
                    maxY: maxY,
                    incomeColor: AppColors.primary,
                    expenseColor: const Color(0xFF2563EB),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  SizedBox(width: 24),
                  Expanded(child: Text('Week 1', style: TextStyle(fontSize: 9, color: Color(0xFF5B7E6D)), textAlign: TextAlign.center)),
                  Expanded(child: Text('Week 2', style: TextStyle(fontSize: 9, color: Color(0xFF5B7E6D)), textAlign: TextAlign.center)),
                  Expanded(child: Text('Week 3', style: TextStyle(fontSize: 9, color: Color(0xFF5B7E6D)), textAlign: TextAlign.center)),
                  Expanded(child: Text('Week 4', style: TextStyle(fontSize: 9, color: Color(0xFF5B7E6D)), textAlign: TextAlign.center)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Financial Health + Key Insights
        Row(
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
                    const Row(
                      children: [
                        Icon(Icons.emoji_events_rounded, color: AppColors.primary, size: 20),
                        SizedBox(width: 6),
                        Text('Financial Health',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: SizedBox(
                        width: 70,
                        height: 70,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CircularProgressIndicator(
                              value: healthScore / 100,
                              strokeWidth: 8,
                              backgroundColor: const Color(0xFFE2E8F0),
                              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                              strokeCap: StrokeCap.round,
                            ),
                            Center(
                              child: Text(
                                '$healthScore%',
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(healthLabel,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ),
                    Center(
                      child: Text(healthMessage,
                          style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D)),
                          textAlign: TextAlign.center),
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
                    const Row(
                      children: [
                        Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 20),
                        SizedBox(width: 6),
                        Text('Key Insights',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _insightRow(insight1),
                    const SizedBox(height: 8),
                    _insightRow(insight2),
                    const SizedBox(height: 8),
                    _insightRow(insight3),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Quick Actions
        Container(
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
                  Icon(Icons.rocket_launch_rounded, color: AppColors.primary, size: 20),
                  SizedBox(width: 8),
                  Text('Quick Actions',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _QuickAction(label: 'Add Income', icon: Icons.add, iconBg: AppColors.primary,
                      onTap: () => context.push('/transactions/add?type=income'))),
                  const SizedBox(width: 10),
                  Expanded(child: _QuickAction(label: 'Add Expense', icon: Icons.remove, iconBg: const Color(0xFFDC2626),
                      onTap: () => context.push('/transactions/add?type=expense'))),
                  const SizedBox(width: 10),
                  Expanded(child: _QuickAction(label: 'Set a Goal', icon: Icons.track_changes_rounded, iconBg: const Color(0xFF7C3AED),
                      onTap: () => context.push('/savings/add'))),
                  const SizedBox(width: 10),
                  Expanded(child: _QuickAction(label: 'View Budgets', icon: Icons.access_time_rounded, iconBg: const Color(0xFFF59E0B),
                      onTap: () => context.push('/budgets'))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Tip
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
                    const Text('Tip:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                    const SizedBox(height: 2),
                    Text(tipText,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF5B7E6D))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String amount, String pct, Color color) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF0F3E28)))),
        Text(amount, style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D))),
        const SizedBox(width: 8),
        Text(pct, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w700)),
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

  static Widget _legendDot(String label, Color color) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D))),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconBg;
  final VoidCallback onTap;
  const _QuickAction({required this.label, required this.icon, required this.iconBg, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: iconBg.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(icon, color: iconBg, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF0F3E28)),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _PeriodTabBar extends StatelessWidget {
  final List<String> periods;
  final int selectedIndex;
  final ValueChanged<int> onTap;
  const _PeriodTabBar({required this.periods, required this.selectedIndex, required this.onTap});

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
                    Icon(Icons.calendar_today_rounded,
                        color: selected ? Colors.white : const Color(0xFF5B7E6D), size: 11),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(periods[i],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? Colors.white : const Color(0xFF5B7E6D),
                          ),
                          overflow: TextOverflow.ellipsis),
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
  final Color? borderColor;
  final Color? bgColor;
  final bool iconIsDown;
  const _SummaryCard({
    required this.label,
    required this.value,
    this.subtitle,
    this.subtitleColor,
    required this.icon,
    required this.iconBg,
    this.borderColor,
    this.bgColor,
    this.iconIsDown = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconBg, size: 22),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: iconBg),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!,
                style: TextStyle(fontSize: 10, color: subtitleColor ?? const Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
          ],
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
    // Background
    canvas.drawArc(
      rect, 0, 2 * 3.14159, false,
      Paint()..color = const Color(0xFFE2E8F0)..style = PaintingStyle.stroke..strokeWidth = strokeWidth,
    );
    double startAngle = -3.14159 / 2;
    for (final seg in segments) {
      final sweepAngle = seg.value * 2 * 3.14159;
      canvas.drawArc(rect, startAngle, sweepAngle - 0.05, false,
          Paint()..color = seg.color..style = PaintingStyle.stroke..strokeWidth = strokeWidth..strokeCap = StrokeCap.butt);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DualLineChartPainter extends CustomPainter {
  final List<double> incomeValues;
  final List<double> expenseValues;
  final double maxY;
  final Color incomeColor;
  final Color expenseColor;

  _DualLineChartPainter({
    required this.incomeValues,
    required this.expenseValues,
    required this.maxY,
    required this.incomeColor,
    required this.expenseColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const leftPad = 28.0;
    final chartW = w - leftPad;

    // Y labels
    final lblStyle = const TextStyle(fontSize: 9, color: Color(0xFF5B7E6D));
    final labels = ['80k', '60k', '40k', '20k', '0'];
    for (int i = 0; i < labels.length; i++) {
      final tp = TextPainter(text: TextSpan(text: labels[i], style: lblStyle), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(0, i * h / 4 - 5));
    }

    // Grid
    final gridPaint = Paint()..color = const Color(0xFFE2E8F0)..strokeWidth = 0.8;
    for (int i = 0; i <= 4; i++) {
      canvas.drawLine(Offset(leftPad, i * h / 4), Offset(w, i * h / 4), gridPaint);
    }

    void drawLine(List<double> vals, Color color) {
      final n = vals.length;
      final pts = List.generate(n, (i) => Offset(
        leftPad + (i / (n - 1)) * chartW,
        h - (vals[i] / maxY) * h,
      ));
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(path, Paint()..color = color..strokeWidth = 2.5..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
      for (final p in pts) {
        canvas.drawCircle(p, 4, Paint()..color = color);
        canvas.drawCircle(p, 2.5, Paint()..color = Colors.white);
      }
    }

    drawLine(expenseValues, expenseColor);
    drawLine(incomeValues, incomeColor);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
