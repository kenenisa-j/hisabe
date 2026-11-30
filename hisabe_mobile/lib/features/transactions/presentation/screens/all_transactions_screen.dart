import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../accounts/domain/models/account.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../../transactions/domain/models/transaction.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';

/// All Transactions — date-grouped list with working period/category/account filter
/// dropdowns, type tabs, dynamic summary cards, and real backend/local data.
class AllTransactionsScreen extends ConsumerStatefulWidget {
  const AllTransactionsScreen({super.key});

  @override
  ConsumerState<AllTransactionsScreen> createState() => _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends ConsumerState<AllTransactionsScreen> {
  int _typeIndex = 0; // 0=All 1=Income 2=Expenses 3=Transfers
  String _periodFilter = 'This Month';
  String _categoryFilter = 'All Categories';
  String _accountFilter = 'All Accounts';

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

  static const _periodOptions = [
    'This Week',
    'This Month',
    'Last Month',
    'Last 3 Months',
    'This Year',
    'All Time',
  ];

  String? get _selectedType {
    switch (_typeIndex) {
      case 1:
        return 'income';
      case 2:
        return 'expense';
      case 3:
        return 'transfer';
      default:
        return null;
    }
  }

  bool _matchesPeriod(DateTime date, String period) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDate = DateTime(date.year, date.month, date.day);

    switch (period) {
      case 'This Week':
        final daysFromMonday = (now.weekday - DateTime.monday) % 7;
        final startOfWeek = today.subtract(Duration(days: daysFromMonday));
        return !txDate.isBefore(startOfWeek);
      case 'This Month':
        return txDate.year == now.year && txDate.month == now.month;
      case 'Last Month':
        final lastMonthYear = now.month == 1 ? now.year - 1 : now.year;
        final lastMonth = now.month == 1 ? 12 : now.month - 1;
        return txDate.year == lastMonthYear && txDate.month == lastMonth;
      case 'Last 3 Months':
        final threeMonthsAgo = DateTime(now.year, now.month - 2, 1);
        return !txDate.isBefore(threeMonthsAgo);
      case 'This Year':
        return txDate.year == now.year;
      case 'All Time':
      default:
        return true;
    }
  }

  bool _matchesCategory(String category, String filter) {
    if (filter == 'All Categories') return true;
    return category.trim().toLowerCase() == filter.trim().toLowerCase();
  }

  bool _matchesAccount(TransactionModel tx, String filter, List<Account> accounts) {
    if (filter == 'All Accounts') return true;
    if (tx.accountName != null && tx.accountName!.trim().toLowerCase() == filter.trim().toLowerCase()) {
      return true;
    }
    final matching = accounts.where((a) => a.name.trim().toLowerCase() == filter.trim().toLowerCase());
    if (matching.isNotEmpty) {
      final accId = matching.first.id;
      return tx.accountId == accId || tx.destinationAccountId == accId;
    }
    return false;
  }

  void _showFilterPicker({
    required BuildContext context,
    required String title,
    required List<String> options,
    required String selectedOption,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.65),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: options.length,
                separatorBuilder: (_, __) => const Divider(height: 1, indent: 12, endIndent: 12),
                itemBuilder: (ctx, index) {
                  final option = options[index];
                  final isSelected = option == selectedOption;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    title: Text(
                      option,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? AppColors.primary : AppColors.textPrimary,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20)
                        : null,
                    onTap: () {
                      onSelected(option);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(filteredTransactionsProvider);
    final accounts = ref.watch(userAccountsProvider).valueOrNull ?? [];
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
              error: (_, __) => _buildList(context, [], accounts),
              data: (allTxns) {
                // Apply all filters dynamically
                final filtered = allTxns.where((t) {
                  if (_selectedType != null && t.type.value != _selectedType) {
                    return false;
                  }
                  if (!_matchesPeriod(t.date, _periodFilter)) {
                    return false;
                  }
                  if (!_matchesCategory(t.category, _categoryFilter)) {
                    return false;
                  }
                  if (!_matchesAccount(t, _accountFilter, accounts)) {
                    return false;
                  }
                  return true;
                }).toList();

                return _buildList(context, filtered, accounts, allTxns: allTxns);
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
                      Text(
                        'HISABE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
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
                                child: Text(
                                  '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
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
              Row(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.pop(),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'All Transactions',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      ref.invalidate(filteredTransactionsProvider);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Transactions refreshed'),
                          duration: Duration(seconds: 1),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      child: Icon(Icons.refresh_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Type tabs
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

  Widget _buildList(
    BuildContext context,
    List<TransactionModel> txns,
    List<Account> accounts, {
    List<TransactionModel> allTxns = const [],
  }) {
    final fmt = NumberFormat('#,##0.00');
    final totalIncome = txns
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final totalExpense = txns
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    final netBalance = totalIncome - totalExpense;

    // Build dynamic category options from actual data
    final dynamicCategories = <String>{'All Categories'};
    for (final t in allTxns.isNotEmpty ? allTxns : txns) {
      if (t.category.trim().isNotEmpty) {
        dynamicCategories.add(t.category.trim());
      }
    }
    // Also include common presets if empty
    if (dynamicCategories.length == 1) {
      dynamicCategories.addAll([
        'Salary',
        'Food & Dining',
        'Shopping',
        'Transportation',
        'Bills & Utilities',
        'Entertainment',
        'Health',
        'Education',
        'Transfer',
        'Other',
      ]);
    }

    // Build dynamic account options
    final dynamicAccounts = <String>['All Accounts'];
    for (final a in accounts) {
      if (a.name.trim().isNotEmpty && !dynamicAccounts.contains(a.name.trim())) {
        dynamicAccounts.add(a.name.trim());
      }
    }

    // Group by date
    final Map<String, List<TransactionModel>> grouped = {};
    for (final tx in txns) {
      final key = DateFormat('MMM d, yyyy').format(tx.date);
      grouped.putIfAbsent(key, () => []).add(tx);
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => ref.invalidate(filteredTransactionsProvider),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
        children: [
          // Filter dropdown row
          Row(
            children: [
              Expanded(
                child: _FilterDropdown(
                  label: _periodFilter,
                  icon: Icons.calendar_today_rounded,
                  onTap: () {
                    _showFilterPicker(
                      context: context,
                      title: 'Select Period',
                      options: _periodOptions,
                      selectedOption: _periodFilter,
                      onSelected: (val) => setState(() => _periodFilter = val),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FilterDropdown(
                  label: _categoryFilter,
                  icon: Icons.label_outline_rounded,
                  onTap: () {
                    _showFilterPicker(
                      context: context,
                      title: 'Select Category',
                      options: dynamicCategories.toList(),
                      selectedOption: _categoryFilter,
                      onSelected: (val) => setState(() => _categoryFilter = val),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FilterDropdown(
                  label: _accountFilter,
                  icon: Icons.account_balance_wallet_outlined,
                  onTap: () {
                    _showFilterPicker(
                      context: context,
                      title: 'Select Account',
                      options: dynamicAccounts,
                      selectedOption: _accountFilter,
                      onSelected: (val) => setState(() => _accountFilter = val),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 3 Summary cards with REAL computed values
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  label: 'Total Income',
                  value: 'ETB ${fmt.format(totalIncome)}',
                  valueColor: const Color(0xFF16A34A),
                  icon: Icons.arrow_upward_rounded,
                  iconBg: const Color(0xFF16A34A),
                  bg: const Color(0xFFF0FDF4),
                  border: const Color(0xFFBBF7D0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryCard(
                  label: 'Total Expenses',
                  value: 'ETB ${fmt.format(totalExpense)}',
                  valueColor: const Color(0xFFDC2626),
                  icon: Icons.arrow_downward_rounded,
                  iconBg: const Color(0xFFDC2626),
                  bg: const Color(0xFFFEF2F2),
                  border: const Color(0xFFFECACA),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryCard(
                  label: 'Net Balance',
                  value: 'ETB ${fmt.format(netBalance)}',
                  valueColor: const Color(0xFF2563EB),
                  icon: Icons.balance_rounded,
                  iconBg: const Color(0xFF2563EB),
                  bg: const Color(0xFFEFF6FF),
                  border: const Color(0xFFBFDBFE),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Date-grouped transactions or clean empty state
          if (txns.isEmpty)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 24),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEBF7F0),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      size: 30,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'No Transactions Found',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'No transactions match "$_periodFilter" and the selected filters.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            ...grouped.entries.map((e) {
              final dateKey = e.key;
              final isToday = e.value.first.date.day == DateTime.now().day &&
                  e.value.first.date.month == DateTime.now().month &&
                  e.value.first.date.year == DateTime.now().year;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DateHeader(label: '$dateKey${isToday ? ' (Today)' : ''}'),
                  ...e.value.map(
                    (tx) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: _DateGroupTile(
                        tx: tx,
                        fmt: fmt,
                        onTap: () => context.push('/transactions/${tx.id}'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              );
            }),

          const SizedBox(height: 10),

          // Dynamic Quick Insights banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFEBF7F0),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFB6E8C8)),
            ),
            child: Row(
              children: [
                const Icon(Icons.bar_chart_rounded, color: AppColors.primary, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    txns.isEmpty
                        ? 'Quick Insights\nNo transaction activity found for $_periodFilter.'
                        : 'Quick Insights\n${txns.length} transaction${txns.length == 1 ? '' : 's'} in $_periodFilter totaling ETB ${fmt.format(totalExpense)} in expenses.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF0F3E28)),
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

class _DateHeader extends StatelessWidget {
  final String label;
  const _DateHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF7F0),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F3E28),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateGroupTile extends StatelessWidget {
  final TransactionModel tx;
  final NumberFormat fmt;
  final VoidCallback onTap;
  const _DateGroupTile({required this.tx, required this.fmt, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isIncome = tx.type == TransactionType.income;
    final isTransfer = tx.type == TransactionType.transfer;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isTransfer
                    ? const Color(0xFFEFF6FF)
                    : (isIncome ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2)),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isTransfer
                    ? Icons.swap_horiz_rounded
                    : (isIncome ? Icons.business_center_rounded : Icons.restaurant_rounded),
                color: isTransfer
                    ? const Color(0xFF2563EB)
                    : (isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.category,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F3E28),
                    ),
                  ),
                  Text(
                    tx.note != null && tx.note!.isNotEmpty
                        ? tx.note!
                        : (tx.accountName ?? tx.category),
                    style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isIncome ? '+' : (isTransfer ? '' : '-')}ETB ${fmt.format(tx.amount)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isIncome
                        ? const Color(0xFF16A34A)
                        : (isTransfer ? const Color(0xFF2563EB) : const Color(0xFFDC2626)),
                  ),
                ),
                Text(
                  DateFormat('hh:mm a').format(tx.date),
                  style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D)),
                ),
              ],
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF5B7E6D)),
          ],
        ),
      ),
    );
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
                    color: selected
                        ? (colors[i] == Colors.white ? AppColors.primary : colors[i])
                        : Colors.white,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    types[i],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? (colors[i] == Colors.white ? AppColors.primary : colors[i])
                          : Colors.white,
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

class _FilterDropdown extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  const _FilterDropdown({required this.label, required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 13, color: const Color(0xFF5B7E6D)),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF0F3E28),
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: Color(0xFF5B7E6D)),
          ],
        ),
      ),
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
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 15),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D))),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: valueColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
