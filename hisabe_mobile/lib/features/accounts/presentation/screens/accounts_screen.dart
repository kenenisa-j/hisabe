import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/bank_brand_logo.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../domain/models/account.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount =
        ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 0;
    final accountsAsync = ref.watch(userAccountsProvider);
    final fmt = NumberFormat('#,##0');

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F7),
      body: Column(
        children: [
          // Gradient Top Header
          Container(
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
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5),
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
                                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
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
                                      child: Text('$unreadCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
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
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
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
                              'Bank Accounts',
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
          ),

          // Scrollable Body
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => ref.invalidate(userAccountsProvider),
              child: accountsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                error: (_, __) => _buildContent(context, [], fmt),
                data: (accounts) => _buildContent(context, accounts, fmt),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<Account> accounts, NumberFormat fmt) {
    final hasAccounts = accounts.isNotEmpty;
    final totalBalance = hasAccounts
        ? accounts.fold(0.0, (sum, a) => sum + a.balance)
        : 87500.0;
    final totalCount = hasAccounts ? accounts.length : 2;
    final largestBalance = hasAccounts
        ? accounts.map((a) => a.balance).fold(0.0, (max, b) => b > max ? b : max)
        : 45000.0;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        // Total Balance Top Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF8EE),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFB6E8C8)),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFD4EFE0),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.account_balance_rounded, color: AppColors.primary, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Balance', style: TextStyle(fontSize: 12, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(
                      'ETB ${fmt.format(totalBalance)}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Icon(Icons.trending_up_rounded, color: AppColors.primary, size: 22),
                  const SizedBox(height: 4),
                  Text('$totalCount Accounts', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Your Accounts Header
        const Text(
          'Your Accounts',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28)),
        ),
        const SizedBox(height: 12),

        // Account Cards (with REAL Ethiopian Bank Logos)
        if (!hasAccounts) ...[
          // Default Mock Dashen Bank
          _buildAccountCard(
            context: context,
            id: 'mock-dashen',
            bankName: 'Dashen Bank',
            accountName: 'Main Wallet',
            accountNumber: '1234567890',
            type: 'Savings Account',
            balance: 42500,
            fmt: fmt,
          ),
          const SizedBox(height: 12),
          // Default Mock CBE
          _buildAccountCard(
            context: context,
            id: 'mock-cbe',
            bankName: 'Commercial Bank of Ethiopia (CBE)',
            accountName: 'Savings Account',
            accountNumber: '9876543210',
            type: 'Savings Account',
            balance: 45000,
            fmt: fmt,
          ),
        ] else ...[
          ...accounts.map((acc) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildAccountCard(
              context: context,
              id: acc.id,
              bankName: acc.name,
              accountName: acc.name,
              accountNumber: '1234567890',
              type: acc.type.toUpperCase(),
              balance: acc.balance,
              fmt: fmt,
            ),
          )),
        ],
        const SizedBox(height: 12),

        // Add New Account Action Card
        GestureDetector(
          onTap: () => context.push('/accounts/add'),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF8EE),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFB6E8C8)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Color(0xFF107C41),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add New Account',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28)),
                      ),
                      Text(
                        'Link or add another bank account',
                        style: TextStyle(fontSize: 11, color: Color(0xFF5B7E6D)),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.primary, size: 22),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Account Insights Section
        const Row(
          children: [
            Icon(Icons.bar_chart_rounded, color: AppColors.primary, size: 20),
            SizedBox(width: 8),
            Text(
              'Account Insights',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28)),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: _buildInsightCard(
                icon: Icons.account_balance_wallet_rounded,
                iconColor: const Color(0xFF2563EB),
                bgColor: const Color(0xFFEFF6FF),
                value: '$totalCount',
                label: 'Total Accounts',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildInsightCard(
                icon: Icons.attach_money_rounded,
                iconColor: const Color(0xFF16A34A),
                bgColor: const Color(0xFFF0FDF4),
                value: 'ETB ${fmt.format(totalBalance)}',
                label: 'Total Balance',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildInsightCard(
                icon: Icons.pie_chart_rounded,
                iconColor: const Color(0xFF7C3AED),
                bgColor: const Color(0xFFF5F3FF),
                value: 'ETB ${fmt.format(largestBalance)}',
                label: 'Largest Account',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Tip Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF8EE),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFB6E8C8)),
          ),
          child: Row(
            children: [
              const Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 22),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tip:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                    Text('Keep your bank accounts updated to manage your money better.',
                        style: TextStyle(fontSize: 11, color: Color(0xFF5B7E6D))),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF5B7E6D)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAccountCard({
    required BuildContext context,
    required String id,
    required String bankName,
    required String accountName,
    required String accountNumber,
    required String type,
    required double balance,
    required NumberFormat fmt,
  }) {
    return GestureDetector(
      onTap: () => context.push('/accounts/$id'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                BankBrandLogo(name: bankName, size: 44, isCircle: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bankName,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(accountName, style: const TextStyle(fontSize: 12, color: Color(0xFF5B7E6D))),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: Color(0xFF107C41), size: 12),
                          SizedBox(width: 4),
                          Text('Active', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF107C41))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'ETB ${fmt.format(balance)}',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF5B7E6D)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 20, color: Color(0xFFF1F5F9)),
            Row(
              children: [
                const Icon(Icons.credit_card_rounded, size: 14, color: Color(0xFF1E40AF)),
                const SizedBox(width: 6),
                Text(accountNumber, style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text('|', style: TextStyle(color: Color(0xFFCBD5E1))),
                ),
                const Icon(Icons.account_balance_rounded, size: 14, color: Color(0xFF1E40AF)),
                const SizedBox(width: 6),
                Text(type, style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightCard({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(color: iconColor, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: iconColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D))),
        ],
      ),
    );
  }
}
