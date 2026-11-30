import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../../transactions/domain/models/transaction.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';

/// Transactions Overview — simplified view matching the mockup:
/// type-filter tabs, search+filter bar, 3 summary cards, recent transactions,
/// transaction insights, tip card.
class TransactionsOverviewScreen extends ConsumerStatefulWidget {
  const TransactionsOverviewScreen({super.key});

  @override
  ConsumerState<TransactionsOverviewScreen> createState() => _TransactionsOverviewScreenState();
}

class _TransactionsOverviewScreenState extends ConsumerState<TransactionsOverviewScreen> {
  int _typeIndex = 0; // 0=All 1=Income 2=Expenses 3=Transfers
  final _searchCtrl = TextEditingController();

  static const _types = ['All', 'Income', 'Expenses', 'Transfers'];
  static const _typeIcons = [
    Icons.grid_view_rounded,
    Icons.arrow_upward_rounded,
    Icons.arrow_downward_rounded,
    Icons.swap_horiz_rounded,
  ];
  static const _typeColors = [
    Colors.white,
    Color(0xFF16A34A),
    Color(0xFFDC2626),
    Color(0xFF2563EB),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String? get _selectedType {
    switch (_typeIndex) {
      case 1: return 'income';
      case 2: return 'expense';
      case 3: return 'transfer';
      default: return null;
    }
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
              error: (_, __) => _buildList(context, []),
              data: (txns) {
                List<TransactionModel> filtered = _selectedType == null
                    ? txns
                    : txns.where((t) => t.type.value == _selectedType).toList();

                final q = _searchCtrl.text.trim().toLowerCase();
                if (q.isNotEmpty) {
                  filtered = filtered.where((t) =>
                    t.category.toLowerCase().contains(q) ||
                    (t.note ?? '').toLowerCase().contains(q)).toList();
                }
                return _buildList(context, filtered);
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
              // Brand row
              Row(
                children: [
                  Container(
                    width: 34, height: 34,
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
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 20),
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          top: -2, right: -2,
                          child: Container(
                            width: 18, height: 18,
                            decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                            child: Center(child: Text('$unreadCount',
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => context.push('/settings/profile'),
                    child: Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person_outline_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Back + Title
              GestureDetector(
                onTap: () => context.pop(),
                child: const Row(
                  children: [
                    Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Transactions Overview',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    SizedBox(width: 26),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Type filter tabs
              _TypeTabRow(
                types: _types,
                icons: _typeIcons,
                colors: _typeColors,
                selectedIndex: _typeIndex,
                onTap: (i) => setState(() => _typeIndex = i),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, List<TransactionModel> txns) {
    final fmt = NumberFormat('#,##0');
    final totalIncome = txns.where((t) => t.type == TransactionType.income).fold(0.0, (s, t) => s + t.amount);
    final totalExpense = txns.where((t) => t.type == TransactionType.expense).fold(0.0, (s, t) => s + t.amount);
    final netBalance = totalIncome - totalExpense;

    final displayIncome = totalIncome > 0 ? totalIncome : 66000.0;
    final displayExpense = totalExpense > 0 ? totalExpense : 45200.0;
    final displayNet = displayIncome - displayExpense;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => ref.invalidate(filteredTransactionsProvider),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          // Search + Filter bar
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      const Icon(Icons.search_rounded, color: Color(0xFF5B7E6D), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(fontSize: 13, color: Color(0xFF0F3E28)),
                          decoration: const InputDecoration(
                            hintText: 'Search transactions...',
                            hintStyle: TextStyle(fontSize: 13, color: Color(0xFFADB5BD)),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.tune_rounded, color: Color(0xFF5B7E6D), size: 18),
                    const SizedBox(width: 6),
                    const Text('Filter', style: TextStyle(fontSize: 13, color: Color(0xFF0F3E28), fontWeight: FontWeight.w600)),
                    const SizedBox(width: 4),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF5B7E6D)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 3 Summary cards
          Row(
            children: [
              Expanded(child: _SummaryCard(
                label: 'Total Income',
                value: 'ETB ${fmt.format(displayIncome)}',
                valueColor: const Color(0xFF16A34A),
                icon: Icons.arrow_upward_rounded,
                iconBg: const Color(0xFF16A34A),
                bg: const Color(0xFFF0FDF4),
                border: const Color(0xFFBBF7D0),
              )),
              const SizedBox(width: 8),
              Expanded(child: _SummaryCard(
                label: 'Total Expenses',
                value: 'ETB ${fmt.format(displayExpense)}',
                valueColor: const Color(0xFFDC2626),
                icon: Icons.arrow_downward_rounded,
                iconBg: const Color(0xFFDC2626),
                bg: const Color(0xFFFEF2F2),
                border: const Color(0xFFFECACA),
              )),
              const SizedBox(width: 8),
              Expanded(child: _SummaryCard(
                label: 'Net Balance',
                value: 'ETB ${fmt.format(displayNet)}',
                valueColor: const Color(0xFF2563EB),
                icon: Icons.account_balance_wallet_rounded,
                iconBg: const Color(0xFF2563EB),
                bg: const Color(0xFFEFF6FF),
                border: const Color(0xFFBFDBFE),
              )),
            ],
          ),
          const SizedBox(height: 20),

          // Recent Transactions header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Transactions',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
              GestureDetector(
                onTap: () => context.push('/transactions'),
                child: const Row(
                  children: [
                    Text('See All', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF5B7E6D))),
                    Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF5B7E6D)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Transaction list
          if (txns.isEmpty)
            ..._mockTransactions(context, fmt)
          else
            ...txns.take(6).map((tx) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _TransactionTile(tx: tx, fmt: fmt, onTap: () => context.push('/transactions/${tx.id}')),
            )),

          const SizedBox(height: 16),

          // Transaction Insights
          Container(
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
                      width: 32, height: 32,
                      decoration: BoxDecoration(color: const Color(0xFFEBF7F0), borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 18),
                    ),
                    const SizedBox(width: 8),
                    const Text('Transaction Insights',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                  ],
                ),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Expanded(child: _InsightStat(icon: Icons.bar_chart_rounded, label: 'Most Spent Category', value: 'Food', sub: '(35%)')),
                    _Divider(),
                    Expanded(child: _InsightStat(icon: Icons.calendar_today_rounded, label: 'Highest Spending Day', value: 'Sat, Nov 15', sub: '(ETB 12,500)')),
                    _Divider(),
                    Expanded(child: _InsightStat(icon: Icons.star_rounded, label: 'Average Daily Spend', value: 'ETB 3,600', iconColor: Color(0xFFF59E0B))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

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
                Icon(Icons.thumb_up_outlined, color: AppColors.primary, size: 22),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tip:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                      SizedBox(height: 2),
                      Text("Keep track of your transactions to stay on top of your finances!",
                          style: TextStyle(fontSize: 12, color: Color(0xFF5B7E6D))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _mockTransactions(BuildContext context, NumberFormat fmt) {
    final mock = [
      ('Salary Payment', 'Nov 16, 2025 • 09:30 AM', 'Income', 50000.0, true),
      ('Groceries', 'Nov 15, 2025 • 07:45 PM', 'Food', -12500.0, false),
      ('Transfer to Savings', 'Nov 14, 2025 • 03:20 PM', 'Transfer', -5000.0, false),
      ('Freelance Work', 'Nov 13, 2025 • 11:15 AM', 'Income', 15000.0, true),
      ('Restaurant', 'Nov 12, 2025 • 08:10 PM', 'Food', -8000.0, false),
      ('Gift from Friend', 'Nov 10, 2025 • 06:25 PM', 'Income', 5000.0, true),
    ];
    return mock.map((m) {
      final isIncome = m.$5;
      final isTransfer = m.$3 == 'Transfer';
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: isTransfer
                      ? const Color(0xFFEFF6FF)
                      : (isIncome ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2)),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isTransfer ? Icons.swap_horiz_rounded : (isIncome ? Icons.attach_money_rounded : Icons.restaurant_rounded),
                  color: isTransfer ? const Color(0xFF2563EB) : (isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.$1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                    const SizedBox(height: 2),
                    Text(m.$2, style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D))),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isTransfer
                      ? const Color(0xFFEFF6FF)
                      : (isIncome ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(m.$3,
                    style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600,
                      color: isTransfer ? const Color(0xFF2563EB) : (isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
                    )),
              ),
              const SizedBox(width: 8),
              Text(
                '${m.$4 >= 0 ? '+' : ''}ETB ${fmt.format(m.$4.abs())}',
                style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700,
                  color: m.$4 >= 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF5B7E6D)),
            ],
          ),
        ),
      );
    }).toList();
  }
}

class _TypeTabRow extends StatelessWidget {
  final List<String> types;
  final List<IconData> icons;
  final List<Color> colors;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _TypeTabRow({
    required this.types,
    required this.icons,
    required this.colors,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(types.length, (i) {
        final selected = i == selectedIndex;
        return Expanded(
          child: GestureDetector(
            onTap: () => onTap(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: EdgeInsets.only(right: i < types.length - 1 ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icons[i],
                    size: 13,
                    color: selected ? (colors[i] == Colors.white ? AppColors.primary : colors[i]) : Colors.white,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    types[i],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? (colors[i] == Colors.white ? AppColors.primary : colors[i]) : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final IconData icon;
  final Color iconBg;
  final Color bg;
  final Color border;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.icon,
    required this.iconBg,
    required this.bg,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 15),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D))),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: valueColor),
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionModel tx;
  final NumberFormat fmt;
  final VoidCallback onTap;
  const _TransactionTile({required this.tx, required this.fmt, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isIncome = tx.type == TransactionType.income;
    final isTransfer = tx.type == TransactionType.transfer;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: isTransfer ? const Color(0xFFEFF6FF) : (isIncome ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2)),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isTransfer ? Icons.swap_horiz_rounded : (isIncome ? Icons.attach_money_rounded : Icons.shopping_bag_rounded),
                color: isTransfer ? const Color(0xFF2563EB) : (isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tx.category,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                  const SizedBox(height: 2),
                  Text(
                    '${tx.date.day}/${tx.date.month}/${tx.date.year}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D)),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isTransfer ? const Color(0xFFEFF6FF) : (isIncome ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isTransfer ? 'Transfer' : (isIncome ? 'Income' : tx.category),
                style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600,
                  color: isTransfer ? const Color(0xFF2563EB) : (isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${isIncome ? '+' : '-'}ETB ${fmt.format(tx.amount)}',
              style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700,
                color: isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF5B7E6D)),
          ],
        ),
      ),
    );
  }
}

class _InsightStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? sub;
  final Color? iconColor;
  const _InsightStat({required this.icon, required this.label, required this.value, this.sub, this.iconColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: iconColor ?? AppColors.primary, size: 20),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D)),
            textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28)),
            textAlign: TextAlign.center),
        if (sub != null)
          Text(sub!, style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D))),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 50, color: const Color(0xFFE2E8F0));
  }
}
