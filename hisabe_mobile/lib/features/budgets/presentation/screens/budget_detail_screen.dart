import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../../transactions/data/transaction_repository.dart';
import '../../../transactions/domain/models/transaction.dart';
import '../../data/budget_repository.dart';
import '../../domain/models/budget.dart';
import '../providers/budget_provider.dart';

class BudgetDetailScreen extends ConsumerWidget {
  final Budget budget;

  const BudgetDetailScreen({super.key, required this.budget});

  static IconData _getCategoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('food') || c.contains('dining') || c.contains('restaurant')) return Icons.restaurant_rounded;
    if (c.contains('transport') || c.contains('car') || c.contains('fuel')) return Icons.directions_car_rounded;
    if (c.contains('shop') || c.contains('grocer')) return Icons.shopping_bag_rounded;
    if (c.contains('entertain') || c.contains('game')) return Icons.sports_esports_rounded;
    if (c.contains('bill') || c.contains('util')) return Icons.bolt_rounded;
    if (c.contains('health') || c.contains('medic')) return Icons.medical_services_rounded;
    if (c.contains('edu')) return Icons.school_rounded;
    return Icons.category_rounded;
  }

  Future<void> _handleDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 24),
            SizedBox(width: 10),
            Text('Delete Budget', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Are you sure you want to delete the budget for "${budget.category}"? '
          'Your transaction history will remain unaffected.',
          style: const TextStyle(color: Color(0xFF4A5568), fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel',
                style: TextStyle(color: Color(0xFF718096), fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final repository = ref.read(budgetRepositoryProvider);
        await repository.deleteBudget(budget.id);
        ref.invalidate(budgetsProvider);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Budget deleted successfully.'),
                backgroundColor: Color(0xFF107C41)),
          );
          context.go('/budgets');
        }
      } on Failure catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(e.message), backgroundColor: Colors.redAccent));
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Failed to delete budget.'),
                backgroundColor: Colors.redAccent),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final initials = user?.name.isNotEmpty == true
        ? user!.name.trim().split(' ').map((p) => p.isNotEmpty ? p[0] : '').take(2).join().toUpperCase()
        : 'N';
    final unreadCount =
        ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 2;

    final currFmt = NumberFormat('#,##0', 'en_US');
    final pct = budget.percentage.clamp(0.0, 1.0);
    final pctInt = (pct * 100).toInt();
    final remaining = budget.remaining;
    final isOnTrack = pct <= 0.8;

    final displayCategory = budget.categoryDisplay.isNotEmpty
        ? budget.categoryDisplay
        : 'General Budget';
    final now = DateTime.now();
    final targetMonth = budget.month > 0 ? budget.month : now.month;
    final targetYear = budget.year > 0 ? budget.year : now.year;
    final startDate = DateTime(targetYear, targetMonth, 1);
    final endDate = DateTime(targetYear, targetMonth + 1, 0);
    final dateFmt = DateFormat('MMM d, yyyy');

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
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13)),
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
                    const Text('Budget Details',
                        style: TextStyle(
                            color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),

          // ── BODY ────────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── 1. Hero Budget Card ──────────────────────────
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBF7F0),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFD4EFE0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                  color: const Color(0xFF107C41),
                                  borderRadius: BorderRadius.circular(14)),
                              child: const Icon(Icons.calendar_month_rounded,
                                  color: Colors.white, size: 26),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(displayCategory,
                                      style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF0F3E28))),
                                  const Text('Monthly Budget',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF5B7E6D),
                                          fontWeight: FontWeight.w500)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                  color: isOnTrack
                                      ? const Color(0xFFD8F3DC)
                                      : const Color(0xFFFFEDED),
                                  borderRadius: BorderRadius.circular(20)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isOnTrack
                                        ? Icons.check_circle_rounded
                                        : Icons.warning_amber_rounded,
                                    color: isOnTrack
                                        ? const Color(0xFF1E7B4D)
                                        : const Color(0xFFE53935),
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(isOnTrack ? 'On Track' : 'Over Budget',
                                      style: TextStyle(
                                          color: isOnTrack
                                              ? const Color(0xFF1E7B4D)
                                              : const Color(0xFFE53935),
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text('ETB ${currFmt.format(budget.limit)}',
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F3E28))),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: pct,
                            minHeight: 10,
                            backgroundColor: const Color(0xFFD7E5DC),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              budget.isExceeded ? const Color(0xFFE53935) : const Color(0xFF1E8A52),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('$pctInt% Used',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F3E28))),
                            Text('ETB ${currFmt.format(remaining)} Remaining',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF5B7E6D))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // ── 2. Budget Info Rows ──────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFD4E0D9)),
                    ),
                    child: Column(
                      children: [
                        _DetailRow(
                            icon: Icons.calendar_month_rounded,
                            label: 'Period',
                            value: budget.period[0].toUpperCase() + budget.period.substring(1)),
                        const Divider(height: 1, indent: 54, color: Color(0xFFEDF2F0)),
                        _DetailRow(
                            icon: Icons.calendar_today_rounded,
                            label: 'Start Date',
                            value: dateFmt.format(startDate)),
                        const Divider(height: 1, indent: 54, color: Color(0xFFEDF2F0)),
                        _DetailRow(
                            icon: Icons.event_available_rounded,
                            label: 'End Date',
                            value: dateFmt.format(endDate)),
                        const Divider(height: 1, indent: 54, color: Color(0xFFEDF2F0)),
                        _DetailRow(
                            icon: Icons.description_rounded,
                            label: 'Notes',
                            value: 'Active limit for $displayCategory (${budget.period})'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── 3. Categories & Limits ───────────────────────
                  const Text('Categories & Limits',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28))),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      final allBudgets = ref.watch(budgetsProvider).valueOrNull ?? [budget];
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFD4E0D9)),
                        ),
                        child: Column(
                          children: allBudgets.asMap().entries.map((entry) {
                            final i = entry.key;
                            final b = entry.value;
                            final spent = b.spent;
                            final limit = b.limit;
                            final catPct = b.percentage.clamp(0.0, 1.0);
                            final catPctInt = (b.percentage * 100).toInt();
                            final isLast = i == allBudgets.length - 1;

                            return Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 38,
                                            height: 38,
                                            decoration: const BoxDecoration(
                                                color: Color(0xFFE8F5E9),
                                                shape: BoxShape.circle),
                                            child: Icon(_getCategoryIcon(b.category),
                                                color: const Color(0xFF107C41), size: 20),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(b.categoryDisplay.isNotEmpty ? b.categoryDisplay : 'General Budget',
                                                    style: const TextStyle(
                                                        fontSize: 14,
                                                        fontWeight: FontWeight.w700,
                                                        color: Color(0xFF0F3E28))),
                                                Text(b.isExceeded ? 'Over limit' : 'Active limit',
                                                    style: TextStyle(
                                                        fontSize: 11,
                                                        color: b.isExceeded ? const Color(0xFFE53935) : const Color(0xFF5B7E6D))),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            'ETB ${currFmt.format(spent)} / ${currFmt.format(limit)}',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF0F3E28)),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                                color: b.isExceeded
                                                    ? const Color(0xFFFFEDED)
                                                    : const Color(0xFFD8F3DC),
                                                borderRadius: BorderRadius.circular(10)),
                                            child: Text('$catPctInt%',
                                                style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    color: b.isExceeded
                                                        ? const Color(0xFFE53935)
                                                        : const Color(0xFF1E7B4D))),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(5),
                                        child: LinearProgressIndicator(
                                          value: catPct,
                                          minHeight: 6,
                                          backgroundColor: const Color(0xFFE2E8F0),
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                              b.isExceeded ? const Color(0xFFE53935) : const Color(0xFF1E8A52)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!isLast)
                                  const Divider(height: 1, indent: 60, color: Color(0xFFEDF2F0)),
                              ],
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // ── 3b. Transaction History for this Budget ──────
                  const Text('Transaction History',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28))),
                  const SizedBox(height: 12),
                  _BudgetTransactionsList(
                    budget: budget,
                    targetMonth: targetMonth,
                    targetYear: targetYear,
                  ),
                  const SizedBox(height: 20),

                  // ── 4. Quick Actions ─────────────────────────────
                  const Text('Quick Actions',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28))),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      // Edit Budget
                      Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              context.push('/budgets/${budget.id}/edit', extra: budget),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFD4E0D9)),
                            ),
                            child: const Column(
                              children: [
                                Icon(Icons.edit_rounded,
                                    color: Color(0xFF1E5BB0), size: 24),
                                SizedBox(height: 6),
                                Text('Edit Budget',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F3E28))),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // View History
                      Expanded(
                        child: GestureDetector(
                          onTap: () => context.push('/budgets/history'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFD4E0D9)),
                            ),
                            child: const Column(
                              children: [
                                Icon(Icons.bar_chart_rounded,
                                    color: Color(0xFF1E5BB0), size: 24),
                                SizedBox(height: 6),
                                Text('View History',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F3E28))),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Delete Budget
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _handleDelete(context, ref),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF1F1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFFFCDD2)),
                            ),
                            child: const Column(
                              children: [
                                Icon(Icons.delete_outline_rounded,
                                    color: Color(0xFFE53935), size: 24),
                                SizedBox(height: 6),
                                Text('Delete Budget',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFE53935))),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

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
                          child: Text(
                            'Review your budget regularly to stay on track and reach your financial goals.',
                            style: TextStyle(
                                fontSize: 12, color: Color(0xFF386641), height: 1.3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9), shape: BoxShape.circle),
            child: Icon(icon, color: const Color(0xFF107C41), size: 18),
          ),
          const SizedBox(width: 12),
          Text(label,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF5B7E6D))),
          const Spacer(),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E5BB0))),
          ),
        ],
      ),
    );
  }
}

class _BudgetTransactionsList extends ConsumerWidget {
  final Budget budget;
  final int targetMonth;
  final int targetYear;

  const _BudgetTransactionsList({
    required this.budget,
    required this.targetMonth,
    required this.targetYear,
  });

  bool _matchesBudget(TransactionModel tx) {
    if (tx.date.month != targetMonth || tx.date.year != targetYear) {
      return false;
    }
    final budgetCat = budget.categoryDisplay.toLowerCase();
    final isOverall = budgetCat.isEmpty ||
        const ['monthly expenses', 'all', 'overall', 'general', 'total']
            .contains(budgetCat);
    if (isOverall) return true;
    final txCat = tx.category.trim().toLowerCase();
    return txCat == budgetCat ||
        txCat.contains(budgetCat) ||
        budgetCat.contains(txCat);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(transactionRepositoryProvider);
    final currFmt = NumberFormat('#,##0', 'en_US');
    final dateFmt = DateFormat('MMM d, yyyy • h:mm a');

    return FutureBuilder<List<TransactionModel>>(
      future: repo.getTransactions(type: 'expense'),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: CircularProgressIndicator(color: Color(0xFF107C41)),
            ),
          );
        }

        final matching = (snapshot.data ?? []).where(_matchesBudget).toList();
        if (matching.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFD4E0D9)),
            ),
            child: const Column(
              children: [
                Icon(Icons.receipt_long_outlined, size: 32, color: Color(0xFF5B7E6D)),
                SizedBox(height: 8),
                Text(
                  'No transactions recorded for this budget yet.',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF5B7E6D)),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD4E0D9)),
          ),
          child: Column(
            children: matching.asMap().entries.map((entry) {
              final i = entry.key;
              final tx = entry.value;
              final isLast = i == matching.length - 1;
              final title = (tx.note != null && tx.note!.trim().isNotEmpty)
                  ? '${tx.category} • ${tx.note!.trim()}'
                  : tx.category;
              final accountPart = (tx.accountName != null && tx.accountName!.isNotEmpty)
                  ? ' • ${tx.accountName}'
                  : '';

              return Column(
                children: [
                  InkWell(
                    onTap: () => context.push('/transactions/${tx.id}', extra: tx),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFEE2E2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              BudgetDetailScreen._getCategoryIcon(tx.category),
                              color: const Color(0xFFDC2626),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F3E28),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${dateFmt.format(tx.date)}$accountPart',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF5B7E6D),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '-${tx.currency} ${currFmt.format(tx.amount)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isLast)
                    const Divider(height: 1, indent: 60, color: Color(0xFFEDF2F0)),
                ],
              );
            }).toList(),
          ),
        );
      },
    );
  }
}
