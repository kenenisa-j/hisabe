import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../budgets/presentation/providers/budget_provider.dart';
import '../../../bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import '../../../bank_sms_sync/presentation/providers/bank_sms_sync_providers.dart';
import '../../../settings/presentation/providers/regional_provider.dart';
import '../../domain/models/period_filter.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/dashboard_skeletons.dart';
import '../widgets/daily_activity_card.dart';
import '../widgets/bank_net_flow_card.dart';
import '../widgets/budget_overview_card.dart';
import '../widgets/my_financial_tools_card.dart';
import '../widgets/quick_actions_bar.dart';
import '../widgets/stats_summary_row.dart';
import '../widgets/summary_hero_card.dart';
import '../widgets/transaction_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(financialSummaryProvider);
    final transactionsAsync = ref.watch(recentTransactionsProvider);
    final budgetsAsync = ref.watch(budgetsProvider);
    final smsState = ref.watch(bankSmsSyncNotifierProvider);
    final pendingSmsCount = smsState.detectedTransactions
        .where(
          (t) =>
              t.reviewStatus == SmsReviewStatus.needsReview ||
              t.reviewStatus == SmsReviewStatus.possibleDuplicate ||
              t.reviewStatus == SmsReviewStatus.accountSelectionRequired,
        )
        .length;
    int? budgetPct;
    if (budgetsAsync.hasValue && budgetsAsync.value!.isNotEmpty) {
      final totalLimit = budgetsAsync.value!.fold<double>(
        0,
        (sum, b) => sum + b.limit,
      );
      final totalSpent = budgetsAsync.value!.fold<double>(
        0,
        (sum, b) => sum + b.spent,
      );
      if (totalLimit > 0) {
        budgetPct = (totalSpent / totalLimit * 100).round();
      }
    }

    // Make status bar text white on the green header
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    final currentSummary =
        summaryAsync.value ??
        FinancialSummary(
          totalBalance: 0.0,
          totalIncome: 0.0,
          totalExpense: 0.0,
          totalSavings: 0.0,
          period: PeriodFilter.thisMonth,
        );

    final lang = ref.watch(regionalSettingsProvider).language;
    final s = AppStrings.of(lang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF07110D) : Colors.white,
      body: RefreshIndicator(
        color: const Color(0xFF0D5C3A),
        onRefresh: () async {
          ref.invalidate(financialSummaryProvider);
          ref.invalidate(dailyFinancialSummaryProvider);
          ref.invalidate(accountsNetFlowProvider);
          ref.invalidate(recentTransactionsProvider);
          ref.invalidate(budgetsProvider);
        },
        child: ListView(
          primary: false,
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            // ── GREEN HEADER SECTION ──────────────────────────────
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF034426),
                    Color(0xFF076037),
                    Color(0xFF0D7847),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    children: [
                      // Greeting & Profile row
                      const DashboardHeader(),
                      const SizedBox(height: 16),

                      // Floating White Balance Card
                      SummaryHeroCard(summary: currentSummary),
                    ],
                  ),
                ),
              ),
            ),

            // ── WHITE BODY SECTION ────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quick Actions Row (Add Money, Send Money, Transfer, More)
                  const QuickActionsBar(),

                  const SizedBox(height: 20),

                  // Feature 2: Daily Income & Expense Overview
                  const DailyActivityCard(),

                  const SizedBox(height: 24),

                  // Feature 3: Net of Each Bank Card
                  const BankNetFlowCard(),

                  if (pendingSmsCount > 0 && smsState.registeredAccounts.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0E1D17) : const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark ? const Color(0xFF1F382D) : const Color(0xFFBBF7D0),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF13261E) : const Color(0xFFDCFCE7),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.sms_outlined,
                              color: isDark ? const Color(0xFF34D399) : const Color(0xFF15803D),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'New bank messages',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? const Color(0xFFF1F5F3) : const Color(0xFF14532D),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$pendingSmsCount transaction${pendingSmsCount == 1 ? '' : 's'} to check',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isDark ? const Color(0xFF94A89E) : const Color(0xFF166534),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0D7847),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 38),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () =>
                                context.push('/bank-sms-sync/review'),
                            child: const Text(
                              'Check',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Feature 4: Budget Overview Card
                  const BudgetOverviewCard(),

                  const SizedBox(height: 24),

                  // Feature 5: My Financial Tools
                  const MyFinancialToolsCard(),

                  const SizedBox(height: 28),

                  // Recent Transactions Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recent Transactions',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: isDark ? const Color(0xFFF1F5F3) : const Color(0xFF111827),
                          letterSpacing: -0.3,
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => context.go('/transactions-tab'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Text(
                            'View all',
                            style: TextStyle(
                              color: isDark ? const Color(0xFF34D399) : const Color(0xFF15803D),
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Transactions List
                  transactionsAsync.when(
                    loading: () => Column(
                      children: List.generate(
                        4,
                        (_) => const TransactionTileSkeleton(),
                      ),
                    ),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (transactions) {
                      if (transactions.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              'No transactions yet',
                              style: TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 14,
                              ),
                            ),
                          ),
                        );
                      }
                      return Column(
                        children: transactions.asMap().entries.map((entry) {
                          return TransactionTile(
                            transaction: entry.value,
                            showDivider: entry.key < transactions.length - 1,
                          );
                        }).toList(),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Stats Summary Row (Income | Expenses | Savings | Budget)
                  StatsSummaryRow(
                    summary: currentSummary,
                    budgetPercentage: budgetPct,
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
