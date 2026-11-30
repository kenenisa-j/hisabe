import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../../transactions/domain/models/transaction.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';

class IncomeAnalysisScreen extends ConsumerStatefulWidget {
  const IncomeAnalysisScreen({super.key});

  @override
  ConsumerState<IncomeAnalysisScreen> createState() => _IncomeAnalysisScreenState();
}

class _IncomeAnalysisScreenState extends ConsumerState<IncomeAnalysisScreen> {
  int _selectedPeriod = 0;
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
              error: (_, __) => _buildContent(context, [], 0),
              data: (txns) {
                final income = txns.where((t) => t.type == TransactionType.income).toList();
                final total = income.fold(0.0, (s, t) => s + t.amount);
                return _buildContent(context, income, total);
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
                                  '$unreadCount',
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
                        'Income Analysis',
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

  (String, double) _computeTopIncomeDay(List<TransactionModel> income) {
    if (income.isEmpty) return ('No income yet', 0.0);
    final Map<String, double> byDay = {};
    final fmt = DateFormat('MMM d, yyyy');
    for (final t in income) {
      final k = fmt.format(t.date);
      byDay[k] = (byDay[k] ?? 0.0) + t.amount;
    }
    final top = byDay.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return (top.key, top.value);
  }

  Widget _buildContent(BuildContext context, List<TransactionModel> income, double totalIncome) {
    final fmt = NumberFormat('#,##0');
    final displayTotal = totalIncome;
    final avgMonthly = income.isNotEmpty ? (totalIncome / 4).roundToDouble() : 0.0;
    final highestIncome = income.isNotEmpty
        ? income.map((t) => t.amount).reduce((a, b) => a > b ? a : b)
        : 0.0;
    final topIncomeDay = _computeTopIncomeDay(income);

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
                label: 'Total Income',
                value: 'ETB ${fmt.format(displayTotal)}',
                subtitle: income.isNotEmpty ? 'This Period' : 'No income yet',
                subtitleColor: const Color(0xFF16A34A),
                icon: Icons.account_balance_wallet_rounded,
                iconBg: const Color(0xFF1565C0),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryCard(
                label: 'Average Monthly',
                value: 'ETB ${fmt.format(avgMonthly)}',
                icon: Icons.stacked_bar_chart_rounded,
                iconBg: const Color(0xFF107C41),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryCard(
                label: 'Highest Income',
                value: 'ETB ${fmt.format(highestIncome)}',
                subtitle: income.isNotEmpty ? topIncomeDay.$1 : null,
                icon: Icons.trending_up_rounded,
                iconBg: const Color(0xFF107C41),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Income Overview bar chart
        _ChartCard(
          title: 'Income Overview',
          period: _periods[_selectedPeriod],
          onPeriodTap: () {},
          child: _IncomeBarChart(income: income),
        ),
        const SizedBox(height: 20),

        // Income Sources donut
        _IncomeSourcesCard(totalIncome: displayTotal, income: income),
        const SizedBox(height: 20),

        // Bottom 2-column row: Top Income Day + Key Insights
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
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEBF7F0),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.emoji_events_rounded, color: AppColors.primary, size: 18),
                        ),
                        const SizedBox(width: 8),
                        const Text('Top Income Day',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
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
                          child: const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 15),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(topIncomeDay.$1,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F3E28)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              Text('ETB ${fmt.format(topIncomeDay.$2)}',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF107C41))),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      income.isNotEmpty ? 'Highest income in this period' : 'No income recorded',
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
                          child: const Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 18),
                        ),
                        const SizedBox(width: 8),
                        const Text('Key Insights',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (income.isNotEmpty) ...[
                      _insightRow("Recorded ${income.length} income transactions."),
                      const SizedBox(height: 6),
                      _insightRow("Track regularly to meet savings goals."),
                      const SizedBox(height: 6),
                      _insightRow("Diversify your income streams."),
                    ] else ...[
                      _insightRow("No income records found for this period."),
                      const SizedBox(height: 6),
                      _insightRow("Tap + to add money received."),
                      const SizedBox(height: 6),
                      _insightRow("Include salary, business, and gifts."),
                    ],
                  ],
                ),
              ),
            ),
          ],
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
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tip',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                    SizedBox(height: 2),
                    Text(
                      'Keep track of all your income sources to plan better and achieve your financial goals.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF5B7E6D)),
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
}

class _IncomeBarChart extends StatelessWidget {
  final List<TransactionModel> income;

  const _IncomeBarChart({this.income = const []});

  @override
  Widget build(BuildContext context) {
    const weeks = ['Week 1', 'Week 2', 'Week 3', 'Week 4'];
    final values = [0.0, 0.0, 0.0, 0.0];
    for (final t in income) {
      final day = t.date.day;
      if (day <= 7) {
        values[0] += t.amount;
      } else if (day <= 14) {
        values[1] += t.amount;
      } else if (day <= 21) {
        values[2] += t.amount;
      } else {
        values[3] += t.amount;
      }
    }
    final highest = values.reduce((a, b) => a > b ? a : b);
    final maxY = [highest, 1000.0].reduce((a, b) => a > b ? a : b) * 1.25;

    return Column(
      children: [
        SizedBox(
          height: 130,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Y-axis labels
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(maxY >= 1000 ? '${(maxY / 1000).round()}k' : '${maxY.round()}',
                      style: const TextStyle(fontSize: 9, color: Color(0xFF5B7E6D))),
                  Text(maxY >= 1000 ? '${(maxY * 0.75 / 1000).round()}k' : '${(maxY * 0.75).round()}',
                      style: const TextStyle(fontSize: 9, color: Color(0xFF5B7E6D))),
                  Text(maxY >= 1000 ? '${(maxY * 0.5 / 1000).round()}k' : '${(maxY * 0.5).round()}',
                      style: const TextStyle(fontSize: 9, color: Color(0xFF5B7E6D))),
                  Text(maxY >= 1000 ? '${(maxY * 0.25 / 1000).round()}k' : '${(maxY * 0.25).round()}',
                      style: const TextStyle(fontSize: 9, color: Color(0xFF5B7E6D))),
                  const Text('0', style: TextStyle(fontSize: 9, color: Color(0xFF5B7E6D))),
                ],
              ),
              const SizedBox(width: 6),
              ...List.generate(values.length, (i) {
                final barH = maxY > 0 ? (values[i] / maxY) * 110 : 0.0;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          values[i] >= 1000 ? '${(values[i] / 1000).round()},000' : '${values[i].round()}',
                          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: Color(0xFF0F3E28)),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          height: barH > 0 ? barH : 4,
                          decoration: BoxDecoration(
                            color: values[i] > 0 ? AppColors.primary : const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const SizedBox(width: 28),
            ...weeks.map((w) => Expanded(
              child: Text(w,
                  style: const TextStyle(fontSize: 9, color: Color(0xFF5B7E6D)),
                  textAlign: TextAlign.center),
            )),
          ],
        ),
      ],
    );
  }
}

class _IncomeSourcesCard extends StatelessWidget {
  final double totalIncome;
  final List<TransactionModel> income;

  const _IncomeSourcesCard({required this.totalIncome, this.income = const []});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0');

    if (income.isEmpty) {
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
                Text('Income Sources',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Icon(Icons.account_balance_wallet_outlined, size: 36, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    const Text(
                      'No income sources recorded for this period',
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

    final Map<String, double> catMap = {};
    for (final t in income) {
      catMap[t.category] = (catMap[t.category] ?? 0.0) + t.amount;
    }
    final colors = [
      const Color(0xFF107C41),
      const Color(0xFF2563EB),
      const Color(0xFFF59E0B),
      const Color(0xFF8B5CF6),
      const Color(0xFF06B6D4),
    ];
    int colorIdx = 0;
    final sources = catMap.entries.map((e) {
      final ratio = totalIncome > 0 ? e.value / totalIncome : 0.0;
      final c = colors[colorIdx % colors.length];
      colorIdx++;
      return (e.key, e.value, ratio, c);
    }).toList();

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
              Text('Income Sources',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 90,
                height: 90,
                child: CustomPaint(
                  painter: _DonutChartPainter(
                    segments: sources
                        .map((s) => _DonutSegment(s.$3, s.$4))
                        .toList(),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'ETB',
                          style: const TextStyle(fontSize: 9, color: Color(0xFF5B7E6D)),
                        ),
                        Text(
                          fmt.format(totalIncome),
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: sources.map((s) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(width: 10, height: 10, decoration: BoxDecoration(color: s.$4, shape: BoxShape.circle)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(s.$1,
                                style: const TextStyle(fontSize: 13, color: Color(0xFF0F3E28), fontWeight: FontWeight.w500)),
                          ),
                          Text('ETB ${fmt.format(s.$2)}',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D))),
                          const SizedBox(width: 8),
                          Text('${(s.$3 * 100).round()}%',
                              style: TextStyle(fontSize: 13, color: s.$4, fontWeight: FontWeight.w700)),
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

// Reuse from spending_analysis_screen (copy the shared classes here too for self-containment)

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
                    if (i == 0 && selected)
                      const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 13),
                    if (i != 0 || !selected)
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
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: TextStyle(fontSize: 10, color: subtitleColor ?? const Color(0xFF5B7E6D), fontWeight: FontWeight.w600)),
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

  const _ChartCard({required this.title, required this.period, required this.onPeriodTap, required this.child});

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
                      Text(period, style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600)),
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
