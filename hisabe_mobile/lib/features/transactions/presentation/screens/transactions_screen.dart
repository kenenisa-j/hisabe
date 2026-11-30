import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_user_avatar.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../domain/models/transaction.dart';
import '../../domain/models/transaction_filter.dart';
import '../providers/transaction_provider.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  bool _isSearchOpen = false;
  String _sourceFilter = 'All'; // 'All', 'Added by me', 'From bank messages'
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(filteredTransactionsProvider);
    final filter = ref.watch(transactionFilterProvider);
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
          // ── Curved Top Header ─────────────────────────────────────────────
          _TopHeader(
            unreadCount: unreadCount,
            isSearchOpen: _isSearchOpen,
            searchController: _searchController,
            onToggleSearch: () {
              setState(() {
                _isSearchOpen = !_isSearchOpen;
                if (!_isSearchOpen) {
                  _searchController.clear();
                }
              });
            },
            onSearchChanged: (val) {
              setState(() {});
            },
            onBellTap: () => context.push('/notifications'),
          ),

          // ── Subheader & Filter Chips ──────────────────────────────────────
          _SubheaderAndFilter(
            filter: filter,
            ref: ref,
            sourceFilter: _sourceFilter,
            onSourceChanged: (val) => setState(() => _sourceFilter = val),
          ),

          // ── Transactions & Content ────────────────────────────────────────
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async =>
                  ref.invalidate(filteredTransactionsProvider),
              child: transactionsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (err, _) => const _EmptyView(),
                data: (rawTransactions) {
                  final sourceFiltered = _sourceFilter == 'All'
                      ? rawTransactions
                      : rawTransactions.where((t) {
                          final noteLower = (t.note ?? '').toLowerCase();
                          final isSms = noteLower.contains('[bank sms]') ||
                              (noteLower.contains('ref:') &&
                                  noteLower.contains('bank:'));
                          return _sourceFilter == 'From bank messages'
                              ? isSms
                              : !isSms;
                        }).toList();
                  final query = _searchController.text.trim().toLowerCase();
                  final transactions = _isSearchOpen && query.isNotEmpty
                      ? sourceFiltered.where((t) {
                          final cat = t.category.toLowerCase();
                          final note = (t.note ?? '').toLowerCase();
                          final acc = (t.accountName ?? '').toLowerCase();
                          return cat.contains(query) ||
                              note.contains(query) ||
                              acc.contains(query);
                        }).toList()
                      : sourceFiltered;
                  final totalIncome = transactions
                      .where((t) => t.type == TransactionType.income)
                      .fold(0.0, (sum, t) => sum + t.amount);
                  final totalExpense = transactions
                      .where((t) => t.type == TransactionType.expense)
                      .fold(0.0, (sum, t) => sum + t.amount);
                  final netBalance = totalIncome - totalExpense;

                  final currency = transactions.isNotEmpty
                      ? transactions.first.currency
                      : 'ETB';

                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 120),
                    children: [
                      // ── 3 Summary Cards Side-by-Side ──────────────────────
                      _SummaryCardsRow(
                        totalIncome: totalIncome,
                        totalExpense: totalExpense,
                        netBalance: netBalance,
                        currency: currency,
                      ),

                      // ── Recent Transactions Header ────────────────────────
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.lightImpact();
                                ref.invalidate(filteredTransactionsProvider);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Transactions refreshed'),
                                    duration: Duration(seconds: 1),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.refresh_rounded,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Recent Transactions',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                ref
                                    .read(
                                      transactionFilterProvider.notifier,
                                    )
                                    .state = const TransactionFilter();
                                context.push('/transactions/all');
                              },
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                child: Row(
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
                            ),
                          ],
                        ),
                      ),

                      if (transactions.isEmpty)
                        const _EmptyView()
                      else ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            children: transactions.take(15).map((tx) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _TransactionListItem(
                                  transaction: tx,
                                  onTap: () =>
                                      context.push('/transactions/${tx.id}'),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],

                      // ── Quick Actions Section ─────────────────────────────
                      const SizedBox(height: 16),
                      _QuickActionsSection(
                        onAddExpense: () =>
                            context.push('/transactions/add?type=expense'),
                        onAddIncome: () =>
                            context.push('/transactions/add?type=income'),
                        onMoveMoney: () =>
                            context.push('/transactions/add?type=transfer'),
                        onBankSms: () => context.push('/bank-sms-sync'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/transactions/add?type=expense'),
        backgroundColor: AppColors.primary,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
    );
  }
}

// ── Top Header with Curved Brand Background ──────────────────────────────────

class _TopHeader extends StatelessWidget {
  final int unreadCount;
  final bool isSearchOpen;
  final TextEditingController searchController;
  final VoidCallback onToggleSearch;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onBellTap;

  const _TopHeader({
    required this.unreadCount,
    required this.isSearchOpen,
    required this.searchController,
    required this.onToggleSearch,
    required this.onSearchChanged,
    required this.onBellTap,
  });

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
          child: Column(
            children: [
              Row(
                children: [
                  // Brand Leaf Logo
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.eco_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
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

                  // Search button
                  GestureDetector(
                    onTap: onToggleSearch,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isSearchOpen
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isSearchOpen
                            ? Icons.close_rounded
                            : Icons.search_rounded,
                        color: isSearchOpen ? AppColors.primary : Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Notification Bell with Badge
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
                  const AppUserAvatar(size: 38),
                ],
              ),

              if (isSearchOpen) ...[
                const SizedBox(height: 12),
                Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    autofocus: true,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Search note, account, category...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Subheader & Filter Chips ──────────────────────────────────────────────────

class _SubheaderAndFilter extends StatelessWidget {
  final TransactionFilter filter;
  final WidgetRef ref;
  final String sourceFilter;
  final ValueChanged<String> onSourceChanged;

  const _SubheaderAndFilter({
    required this.filter,
    required this.ref,
    required this.sourceFilter,
    required this.onSourceChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Subheader row (Photo 3)
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.swap_horiz_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transactions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    'Your money activity',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 4 Filter Chips (All, Income, Expense, Transfer)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChipButton(
                  label: 'All',
                  icon: Icons.calendar_today_rounded,
                  isSelected: filter.type == null,
                  onTap: () {
                    ref.read(transactionFilterProvider.notifier).state =
                        const TransactionFilter();
                  },
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'Income',
                  icon: Icons.arrow_upward_rounded,
                  iconColor: const Color(0xFF16A34A),
                  isSelected: filter.type == 'income',
                  onTap: () {
                    ref.read(transactionFilterProvider.notifier).state = filter
                        .copyWith(type: 'income');
                  },
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'Expense',
                  icon: Icons.arrow_downward_rounded,
                  iconColor: const Color(0xFFDC2626),
                  isSelected: filter.type == 'expense',
                  onTap: () {
                    ref.read(transactionFilterProvider.notifier).state = filter
                        .copyWith(type: 'expense');
                  },
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'Transfer',
                  icon: Icons.swap_horiz_rounded,
                  iconColor: const Color(0xFF2563EB),
                  isSelected: filter.type == 'transfer',
                  onTap: () {
                    ref.read(transactionFilterProvider.notifier).state = filter
                        .copyWith(type: 'transfer');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChipButton(
                  label: 'All',
                  icon: Icons.list_rounded,
                  isSelected: sourceFilter == 'All',
                  onTap: () => onSourceChanged('All'),
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'Added by me',
                  icon: Icons.edit_rounded,
                  isSelected: sourceFilter == 'Added by me',
                  onTap: () => onSourceChanged('Added by me'),
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'From bank messages',
                  icon: Icons.sms_outlined,
                  isSelected: sourceFilter == 'From bank messages',
                  onTap: () => onSourceChanged('From bank messages'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? iconColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.icon,
    this.iconColor,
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
            Icon(
              icon,
              size: 14,
              color: isSelected
                  ? Colors.white
                  : (iconColor ?? AppColors.textSecondary),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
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

// ── 3 Summary Cards Side-by-Side (Photo 3) ───────────────────────────────────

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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          // Total Received (Green)
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFC8E6C9)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2E7D32),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Total Received',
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
                      totalIncome > 0 ? 'Active' : 'No Income',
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

          // Total Spent (Red)
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFCDD2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Color(0xFFD32F2F),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.credit_card_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Total Spent',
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
                          ? '$expenseRate% spent'
                          : (totalExpense > 0 ? '100% spent' : '0%'),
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

          // Net Balance (Teal/Mint)
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2F1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFB2DFDB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Color(0xFF00796B),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.balance_rounded,
                      color: Colors.white,
                      size: 16,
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
      ),
    );
  }
}

// ── Transaction List Item (Matching Photo 3) ──────────────────────────────────

class _TransactionListItem extends StatelessWidget {
  final TransactionModel transaction;
  final VoidCallback onTap;

  const _TransactionListItem({required this.transaction, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');
    final isIncome = transaction.type == TransactionType.income;
    final isTransfer = transaction.type == TransactionType.transfer;

    final title = transaction.note?.isNotEmpty == true
        ? transaction.note!
        : transaction.category.isNotEmpty
        ? transaction.category
        : 'Transaction';

    final dateStr = DateFormat('MMM d, yyyy • h:mm a').format(transaction.date);

    final amountStr =
        '${isIncome ? '+' : '-'} ${transaction.currency} ${fmt.format(transaction.amount)}';

    final amountColor = isIncome
        ? const Color(0xFF16A34A)
        : isTransfer
        ? const Color(0xFF2563EB)
        : const Color(0xFFDC2626);

    // Pill badge setup
    final badgeLabel = isIncome
        ? 'Income'
        : isTransfer
        ? 'Transfer'
        : (transaction.category.toLowerCase().contains('bill')
              ? 'Bill'
              : 'Expense');

    final badgeBg = isIncome
        ? const Color(0xFFDCFCE7)
        : isTransfer
        ? const Color(0xFFDBEAFE)
        : const Color(0xFFFEE2E2);

    final badgeColor = isIncome
        ? const Color(0xFF15803D)
        : isTransfer
        ? const Color(0xFF1D4ED8)
        : const Color(0xFFB91C1C);

    // Icon setup
    IconData iconData = Icons.receipt_long_rounded;
    Color iconColor = const Color(0xFF64748B);
    Color iconBg = const Color(0xFFF1F5F9);

    if (isIncome) {
      iconData = Icons.arrow_downward_rounded;
      iconColor = const Color(0xFF16A34A);
      iconBg = const Color(0xFFDCFCE7);
    } else if (isTransfer) {
      iconData = Icons.swap_horiz_rounded;
      iconColor = const Color(0xFF2563EB);
      iconBg = const Color(0xFFDBEAFE);
    } else {
      final cat = transaction.category.toLowerCase();
      if (cat.contains('food') ||
          cat.contains('drink') ||
          cat.contains('restaurant')) {
        iconData = Icons.restaurant_rounded;
        iconColor = const Color(0xFFE11D48);
        iconBg = const Color(0xFFFFE4E6);
      } else if (cat.contains('transport') ||
          cat.contains('taxi') ||
          cat.contains('fuel')) {
        iconData = Icons.directions_car_rounded;
        iconColor = const Color(0xFF0284C7);
        iconBg = const Color(0xFFE0F2FE);
      } else if (cat.contains('bill') ||
          cat.contains('electric') ||
          cat.contains('water')) {
        iconData = Icons.receipt_rounded;
        iconColor = const Color(0xFF7C3AED);
        iconBg = const Color(0xFFEDE9FE);
      } else {
        iconData = Icons.shopping_bag_rounded;
        iconColor = const Color(0xFFEA580C);
        iconBg = const Color(0xFFFFEDD5);
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Circular icon
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(iconData, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),

                // Name & Date
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        dateStr,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Amount & Pill Badge
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      amountStr,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: amountColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Quick Actions Section (Photo 3 Bottom) ───────────────────────────────────

class _QuickActionsSection extends StatelessWidget {
  final VoidCallback onAddExpense;
  final VoidCallback onAddIncome;
  final VoidCallback onMoveMoney;
  final VoidCallback onBankSms;

  const _QuickActionsSection({
    required this.onAddExpense,
    required this.onAddIncome,
    required this.onMoveMoney,
    required this.onBankSms,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              GestureDetector(
                onTap: () => context.push('/transactions/add'),
                child: const Row(
                  children: [
                    Text(
                      'New',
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

          Row(
            children: [
              Expanded(
                child: _QuickActionCard(
                  label: 'Add\nExpense',
                  icon: Icons.arrow_downward_rounded,
                  iconColor: const Color(0xFFDC2626),
                  cardBg: const Color(0xFFFEF2F2),
                  onTap: onAddExpense,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionCard(
                  label: 'Add\nIncome',
                  icon: Icons.arrow_upward_rounded,
                  iconColor: const Color(0xFF16A34A),
                  cardBg: const Color(0xFFF0FDF4),
                  onTap: onAddIncome,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionCard(
                  label: 'Move\nMoney',
                  icon: Icons.swap_horiz_rounded,
                  iconColor: const Color(0xFF2563EB),
                  cardBg: const Color(0xFFEFF6FF),
                  onTap: onMoveMoney,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionCard(
                  label: 'Bank\nSMS',
                  icon: Icons.chat_bubble_outline_rounded,
                  iconColor: const Color(0xFF0D9488),
                  cardBg: const Color(0xFFF0FDFA),
                  onTap: onBankSms,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color cardBg;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.cardBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white, width: 1.5),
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
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty State ───────────────────────────────────────────────────────────────

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 32,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Transactions Yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Your recorded income, expenses, and bank SMS imports will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
