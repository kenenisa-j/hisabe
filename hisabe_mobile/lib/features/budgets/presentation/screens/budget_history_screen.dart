import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../providers/budget_provider.dart';

class BudgetHistoryScreen extends ConsumerStatefulWidget {
  const BudgetHistoryScreen({super.key});

  @override
  ConsumerState<BudgetHistoryScreen> createState() => _BudgetHistoryScreenState();
}

class _BudgetHistoryScreenState extends ConsumerState<BudgetHistoryScreen> {
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final initials = user?.name.isNotEmpty == true
        ? user!.name.trim().split(' ').map((p) => p.isNotEmpty ? p[0] : '').take(2).join().toUpperCase()
        : 'N';
    final unreadCount =
        ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 2;
    final currFmt = NumberFormat('#,##0', 'en_US');
    final budgetsAsync = ref.watch(budgetsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FBF8),
      body: Column(
        children: [
          // ── HEADER ──────────────────────────────────────────────
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              left: 20,
              right: 20,
              bottom: 22,
            ),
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
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.eco_rounded, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 10),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('HISABE',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1)),
                            Text('Manage Money Easily',
                                style: TextStyle(color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.notifications_none_rounded,
                                  color: Colors.white, size: 24),
                              onPressed: () => context.push('/notifications'),
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                right: 6,
                                top: 6,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                      color: Color(0xFFEF4444), shape: BoxShape.circle),
                                  constraints:
                                      const BoxConstraints(minWidth: 16, minHeight: 16),
                                  child: Text('$unreadCount',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold),
                                      textAlign: TextAlign.center),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => context.push('/profile'),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            child: Text(initials,
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/budgets');
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
                          child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Text('Budget History',
                        style: TextStyle(
                            color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),

          // ── BODY ────────────────────────────────────────────────
          Expanded(
            child: budgetsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
              error: (err, _) => Center(
                child: Text('Failed to load budgets: $err', style: const TextStyle(color: Color(0xFF5B7E6D))),
              ),
              data: (budgets) {
                final totalBudgets = budgets.length;
                final totalSpent = budgets.fold(0.0, (s, b) => s + b.spent);
                final totalLimit = budgets.fold(0.0, (s, b) => s + b.limit);
                final totalSaved = (totalLimit - totalSpent).clamp(0.0, double.infinity);

                final filteredBudgets = _selectedFilter == 'All'
                    ? budgets
                    : _selectedFilter == 'Active'
                        ? budgets.where((b) => !b.isPastPeriod && !b.isExceeded).toList()
                        : _selectedFilter == 'Completed'
                            ? budgets.where((b) => b.isPastPeriod && !b.isExceeded).toList()
                            : budgets.where((b) => b.isExceeded).toList();

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── 1. Filter Tabs ───────────────────────────────
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['All', 'Active', 'Completed', 'Expired'].map((f) {
                            final selected = _selectedFilter == f;
                            Color? tabBg;
                            Color? tabText;
                            IconData? tabIcon;
                            if (f == 'Active') {
                              tabBg = selected ? const Color(0xFF107C41) : Colors.white;
                              tabText = selected ? Colors.white : const Color(0xFF107C41);
                              tabIcon = Icons.circle;
                            } else if (f == 'Completed') {
                              tabBg = selected ? const Color(0xFF107C41) : Colors.white;
                              tabText = selected ? Colors.white : const Color(0xFF107C41);
                              tabIcon = Icons.check_circle_rounded;
                            } else if (f == 'Expired') {
                              tabBg = selected ? const Color(0xFF64748B) : Colors.white;
                              tabText = selected ? Colors.white : const Color(0xFF64748B);
                              tabIcon = Icons.calendar_today_rounded;
                            } else {
                              tabBg = selected ? const Color(0xFF107C41) : Colors.white;
                              tabText = selected ? Colors.white : const Color(0xFF0F3E28);
                              tabIcon = Icons.history_rounded;
                            }

                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedFilter = f),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: tabBg,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: const Color(0xFFD4E0D9)),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(tabIcon, color: tabText, size: 13),
                                      const SizedBox(width: 5),
                                      Text(
                                        '$f (${f == 'All' ? budgets.length : f == 'Active' ? budgets.where((b) => !b.isPastPeriod && !b.isExceeded).length : f == 'Completed' ? budgets.where((b) => b.isPastPeriod && !b.isExceeded).length : budgets.where((b) => b.isExceeded).length})',
                                          style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: tabText)),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── 2. Aggregate Stats Card ──────────────────────
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEBF7F0),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFD4EFE0)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                  color: const Color(0xFF107C41),
                                  borderRadius: BorderRadius.circular(14)),
                              child: const Icon(Icons.bar_chart_rounded,
                                  color: Colors.white, size: 26),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      _StatMini(
                                        label: 'Total Budgets',
                                        value: '$totalBudgets',
                                      ),
                                      const SizedBox(width: 24),
                                      _StatMini(
                                        label: 'Total Spent',
                                        value: 'ETB ${currFmt.format(totalSpent)}',
                                      ),
                                      const SizedBox(width: 24),
                                      _StatMini(
                                        label: 'Total Saved',
                                        value: 'ETB ${currFmt.format(totalSaved)}',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // ── 3. Budget List ───────────────────────────────
                      if (filteredBudgets.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE5ECE8)),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.account_balance_wallet_outlined, size: 36, color: Color(0xFF5B7E6D)),
                              SizedBox(height: 8),
                              Text(
                                'No budgets found for this filter',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F3E28)),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Create a budget to track your spending limits.',
                                style: TextStyle(fontSize: 11, color: Color(0xFF5B7E6D)),
                              ),
                            ],
                          ),
                        )
                      else
                        ...filteredBudgets.map((b) {
                          final spent = b.spent;
                          final amount = b.limit;
                          final pct = amount > 0 ? (spent / amount).clamp(0.0, 1.0) : 0.0;
                          final remaining = (amount - spent).clamp(0.0, double.infinity);
                          final status = b.isExceeded
                              ? 'Expired'
                              : b.isPastPeriod
                                  ? 'Completed'
                                  : 'Active';

                          Color statusBg;
                          Color statusText;
                          IconData statusIcon;
                          if (status == 'Active') {
                            statusBg = const Color(0xFFD8F3DC);
                            statusText = const Color(0xFF1E7B4D);
                            statusIcon = Icons.check_circle_rounded;
                          } else if (status == 'Completed') {
                            statusBg = const Color(0xFFD8F3DC);
                            statusText = const Color(0xFF1E7B4D);
                            statusIcon = Icons.check_circle_outline_rounded;
                          } else {
                            statusBg = const Color(0xFFE2E8F0);
                            statusText = const Color(0xFF64748B);
                            statusIcon = Icons.calendar_today_rounded;
                          }

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              onTap: () => context.push('/budgets/${b.id}', extra: b),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: const Color(0xFFE5ECE8)),
                                ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: const BoxDecoration(
                                          color: Color(0xFF107C41), shape: BoxShape.circle),
                                      child: const Icon(Icons.restaurant_rounded,
                                          color: Colors.white, size: 22),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(b.categoryDisplay.isNotEmpty ? b.categoryDisplay : 'General Budget',
                                              style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF0F3E28))),
                                          Text(
                                            'ETB ${currFmt.format(amount)} / ${b.period}',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF5B7E6D),
                                                fontWeight: FontWeight.w500),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                          color: statusBg,
                                          borderRadius: BorderRadius.circular(20)),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(statusIcon, color: statusText, size: 13),
                                          const SizedBox(width: 4),
                                          Text(status,
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: statusText)),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(Icons.chevron_right_rounded,
                                        color: Color(0xFF5B7E6D), size: 18),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(5),
                                  child: LinearProgressIndicator(
                                    value: pct,
                                    minHeight: 7,
                                    backgroundColor: const Color(0xFFE2E8F0),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      status == 'Completed'
                                          ? const Color(0xFF1E8A52)
                                          : status == 'Expired'
                                              ? const Color(0xFF94A3B8)
                                              : const Color(0xFF1E8A52),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  status == 'Completed'
                                      ? 'Spent: ETB ${currFmt.format(spent)} • Goal Reached!'
                                      : 'Spent: ETB ${currFmt.format(spent)} • Remaining: ETB ${currFmt.format(remaining)}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF5B7E6D),
                                      fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 10),

                      // ── 4. Recent Budget Activity ────────────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Recent Budget Activity',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F3E28))),
                          TextButton(
                            onPressed: () {},
                            child: const Text('See all >',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF107C41))),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (budgets.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE5ECE8)),
                          ),
                          child: const Center(
                            child: Text(
                              'No recent budget activity',
                              style: TextStyle(fontSize: 12, color: Color(0xFF5B7E6D)),
                            ),
                          ),
                        )
                      else
                        ...budgets.take(4).map((b) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              onTap: () => context.push('/budgets/${b.id}', extra: b),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFFE5ECE8)),
                                ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                      color: Color(0xFFE8F5E9), shape: BoxShape.circle),
                                  child: const Icon(Icons.check_circle_rounded,
                                      color: Color(0xFF107C41), size: 18),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Budget: ${b.categoryDisplay.isNotEmpty ? b.categoryDisplay : 'General Budget'}',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0F3E28))),
                                      const SizedBox(height: 2),
                                      Text('Limit: ETB ${currFmt.format(b.limit)} • Spent: ETB ${currFmt.format(b.spent)}',
                                          style: const TextStyle(
                                              fontSize: 11, color: Color(0xFF5B7E6D))),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 16),

                      // ── 5. Tip Card ──────────────────────────────────
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF8EE),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFCEEFD8)),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.lightbulb_outline_rounded,
                                color: Color(0xFF1E8A52), size: 22),
                            SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Tip:',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: Color(0xFF0F3E28))),
                                  SizedBox(height: 2),
                                  Text(
                                    'Review your budget history to better plan for your future spending goals.',
                                    style: TextStyle(fontSize: 12, color: Color(0xFF5B7E6D)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatMini extends StatelessWidget {
  final String label;
  final String value;
  const _StatMini({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style:
                const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28))),
      ],
    );
  }
}
