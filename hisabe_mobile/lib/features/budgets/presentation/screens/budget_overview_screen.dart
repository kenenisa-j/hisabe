import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../domain/models/budget.dart';
import '../providers/budget_intelligence_provider.dart';
import '../providers/budget_provider.dart';
import '../widgets/budget_alert_settings_sheet.dart';

class BudgetOverviewScreen extends ConsumerStatefulWidget {
  const BudgetOverviewScreen({super.key});

  @override
  ConsumerState<BudgetOverviewScreen> createState() =>
      _BudgetOverviewScreenState();
}

class _BudgetOverviewScreenState extends ConsumerState<BudgetOverviewScreen> {
  final List<Map<String, dynamic>> _mockCategories = const [
    {
      'id': 'mock_food',
      'name': 'Food',
      'spent': 12000.0,
      'limit': 15000.0,
      'icon': Icons.restaurant_rounded,
      'iconBg': Color(0xFF107C41),
    },
    {
      'id': 'mock_transport',
      'name': 'Transport',
      'spent': 5000.0,
      'limit': 8000.0,
      'icon': Icons.directions_bus_rounded,
      'iconBg': Color(0xFF1E5BB0),
    },
    {
      'id': 'mock_entertainment',
      'name': 'Entertainment',
      'spent': 3000.0,
      'limit': 5000.0,
      'icon': Icons.sports_esports_rounded,
      'iconBg': Color(0xFF107C41),
    },
    {
      'id': 'mock_shopping',
      'name': 'Shopping',
      'spent': 4000.0,
      'limit': 7000.0,
      'icon': Icons.shopping_bag_rounded,
      'iconBg': Color(0xFF107C41),
    },
    {
      'id': 'mock_others',
      'name': 'Others',
      'spent': 8000.0,
      'limit': 15000.0,
      'icon': Icons.more_horiz_rounded,
      'iconBg': Color(0xFF107C41),
    },
  ];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final initials = user?.name.isNotEmpty == true
        ? user!.name
              .trim()
              .split(' ')
              .map((p) => p.isNotEmpty ? p[0] : '')
              .take(2)
              .join()
              .toUpperCase()
        : 'N';
    final unreadCount =
        ref
            .watch(notificationsProvider)
            .valueOrNull
            ?.where((n) => !n.isRead)
            .length ??
        0;
    final budgetsAsync = ref.watch(budgetsProvider);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF7FBF8),
      body: Column(
        children: [
          // ── CURVED EMERALD GREEN APP HEADER ───────────────────────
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
              crossAxisAlignment: CrossAxisAlignment.start,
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
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.eco_rounded,
                            color: Colors.white,
                            size: 20,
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
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                              ),
                            ),
                            Text(
                              'Manage Money Easily',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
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
                              icon: const Icon(
                                Icons.notifications_none_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                              onPressed: () => context.push('/notifications'),
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                right: 6,
                                top: 6,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEF4444),
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    '$unreadCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 4),
                        const AppUserAvatar(size: 36),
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
                            context.go('/home');
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Text(
                      'Budgets Overview',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── SCROLLABLE BODY ────────────────────────────────────────
          Expanded(
            child: RefreshIndicator(
              color: AppColors.deepGreen,
              onRefresh: () async {
                ref.invalidate(budgetsProvider);
                ref.invalidate(financialOverviewProvider);
                ref.invalidate(spendingInsightsProvider);
                ref.invalidate(unusualSpendingProvider);
                ref.invalidate(budgetMetricsProvider);
              },
              child: budgetsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.deepGreen),
                ),
                error: (_, __) => _buildBody(context, []),
                data: (budgets) => _buildBody(context, budgets),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, List<Budget> budgets) {
    final currencyFormatter = NumberFormat('#,##0', 'en_US');

    // Aggregate figures dynamically from real recorded budgets
    final double totalLimit = budgets.fold(0.0, (s, b) => s + b.limit);
    final double totalSpent = budgets.fold(0.0, (s, b) => s + b.spent);
    final double remaining = (totalLimit - totalSpent).clamp(
      0.0,
      double.infinity,
    );
    final double pct = totalLimit > 0
        ? (totalSpent / totalLimit).clamp(0.0, 1.0)
        : 0.0;
    final int pctInt = (pct * 100).toInt();

    // Days until reset
    final now = DateTime.now();
    final endOfMonth = DateTime(now.year, now.month + 1, 0);
    final daysUntilReset = endOfMonth.difference(now).inDays.clamp(1, 31);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(18),
      children: [
        // ── 1. Hero Monthly Budget Card ──────────────────────────────
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFEBF7F0),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFD4EFE0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pie Chart Icon
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0xFF107C41),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.pie_chart_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Monthly Budget',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5B7E6D),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'ETB ${currencyFormatter.format(totalLimit)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F3E28),
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Spent: ETB ${currencyFormatter.format(totalSpent)} • Remaining: ETB ${currencyFormatter.format(remaining)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF0F3E28),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Used % Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8F3DC),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$pctInt% Used',
                      style: const TextStyle(
                        color: Color(0xFF1E7B4D),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 10,
                  backgroundColor: const Color(0xFFD7E5DC),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF1E8A52),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // ── 2. Budget Categories Header ──────────────────────────────
        const Text(
          'Budget Categories',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F3E28),
          ),
        ),
        const SizedBox(height: 12),

        // ── 3. Category Items ────────────────────────────────────────
        if (budgets.isNotEmpty) ...[
          for (final b in budgets) _buildBudgetCategoryCard(context, b),
        ] else ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD8F3DC),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.pie_chart_outline_rounded,
                    color: Color(0xFF107C41),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'No Budgets Set Yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F3E28),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Create custom limits for Food, Transport, Shopping or other categories to track monthly spending limits.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),

        // ── 4. + Create Budget Button ────────────────────────────────
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: () => context.push('/budgets/add'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF107C41),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
              elevation: 1,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_rounded, size: 20),
                SizedBox(width: 8),
                Text(
                  'Create Budget',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),

        // ── 5. Quick Insights Section ────────────────────────────────
        const Text(
          'Quick Insights',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F3E28),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // Card 1: Remaining
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5ECE8)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.trending_up_rounded,
                      color: Color(0xFF1E8A52),
                      size: 22,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'ETB ${currencyFormatter.format(remaining)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F3E28),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Remaining',
                      style: TextStyle(fontSize: 11, color: Color(0xFF5B7E6D)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Card 2: Until Reset
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5ECE8)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.calendar_month_rounded,
                      color: Color(0xFF1E8A52),
                      size: 22,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$daysUntilReset days',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F3E28),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Until Reset',
                      style: TextStyle(fontSize: 11, color: Color(0xFF5B7E6D)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Card 3: Keep going
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5ECE8)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      color: Color(0xFF1E8A52),
                      size: 22,
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Keep going!',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F3E28),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "You're on track.",
                      style: TextStyle(fontSize: 11, color: Color(0xFF5B7E6D)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // ── 6. Tip Card ──────────────────────────────────────────────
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
              Icon(
                Icons.lightbulb_outline_rounded,
                color: Color(0xFF1E8A52),
                size: 24,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tip',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF0F3E28),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Try to stay within your budget to reach your financial goals faster.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF386641),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildMockCategoryCard(
    BuildContext context,
    Map<String, dynamic> item,
  ) {
    final currencyFormatter = NumberFormat('#,##0', 'en_US');
    final spent = item['spent'] as double;
    final limit = item['limit'] as double;
    final pct = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
    final pctInt = (pct * 100).toInt();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5ECE8)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Circular icon
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: item['iconBg'] as Color,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  item['icon'] as IconData,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'] as String,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F3E28),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'ETB ${currencyFormatter.format(spent)} / ${currencyFormatter.format(limit)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF5B7E6D),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD8F3DC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$pctInt%',
                  style: const TextStyle(
                    color: Color(0xFF1E7B4D),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF1E5BB0),
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 7,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF1E8A52),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetCategoryCard(BuildContext context, Budget budget) {
    final currencyFormatter = NumberFormat('#,##0', 'en_US');
    final pct = budget.limit > 0
        ? (budget.spent / budget.limit).clamp(0.0, 1.0)
        : 0.0;
    final pctInt = (pct * 100).toInt();

    final cat = budget.categoryDisplay.toLowerCase();
    IconData icon = Icons.account_balance_wallet_rounded;
    Color iconBg = const Color(0xFF107C41);

    if (cat.contains('food') ||
        cat.contains('restaurant') ||
        cat.contains('drink')) {
      icon = Icons.restaurant_rounded;
    } else if (cat.contains('transport') || cat.contains('travel')) {
      icon = Icons.directions_bus_rounded;
      iconBg = const Color(0xFF1E5BB0);
    } else if (cat.contains('entertainment') || cat.contains('game')) {
      icon = Icons.sports_esports_rounded;
    } else if (cat.contains('shopping') || cat.contains('store')) {
      icon = Icons.shopping_bag_rounded;
    } else if (cat.contains('bill') || cat.contains('util')) {
      icon = Icons.receipt_long_rounded;
    } else if (cat.contains('health') || cat.contains('medic')) {
      icon = Icons.medical_services_rounded;
    } else if (cat.contains('edu')) {
      icon = Icons.school_rounded;
    }

    final displayName = budget.categoryDisplay.isNotEmpty
        ? budget.categoryDisplay
        : 'General Budget';

    return InkWell(
      onTap: () => context.push('/budgets/${budget.id}', extra: budget),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE5ECE8)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F3E28),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${budget.currency} ${currencyFormatter.format(budget.spent)} / ${currencyFormatter.format(budget.limit)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF5B7E6D),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8F3DC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$pctInt%',
                    style: const TextStyle(
                      color: Color(0xFF1E7B4D),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF1E5BB0),
                  size: 20,
                ),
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
                  budget.isExceeded
                      ? const Color(0xFFE53935)
                      : const Color(0xFF1E8A52),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
