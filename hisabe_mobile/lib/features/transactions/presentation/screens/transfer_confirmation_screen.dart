import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../accounts/data/account_repository.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../data/transaction_repository.dart';

class TransferConfirmationScreen extends ConsumerWidget {
  final Map<String, dynamic>? transferData;

  const TransferConfirmationScreen({
    super.key,
    this.transferData,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount =
        ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 0;
    final fmt = NumberFormat('#,##0');

    final data = transferData ?? {};
    final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
    final fromAccountId = data['fromAccountId'] as String?;
    final toAccountId = data['toAccountId'] as String?;
    final fromAccount = data['fromAccount'] as String? ?? 'From Account';
    final toAccount = data['toAccount'] as String? ?? 'To Account';
    final description = data['description'] as String? ?? 'Account Transfer';
    final type = data['type'] as String? ?? 'Internal Transfer';
    final fromBalance = (data['fromBalance'] as num?)?.toDouble() ?? 0.0;
    const fee = 0.0;
    final newBalance = (fromBalance - amount).clamp(0.0, double.infinity);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F7),
      body: Column(
        children: [
          // Curved Top Header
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
                              'Transfer Details & Confirmation',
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

          // Content
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                // Top Banner Card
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
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4EFE0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.swap_horiz_rounded, color: AppColors.primary, size: 26),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Confirm Your Transfer',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Please review the details before confirming.',
                              style: TextStyle(fontSize: 12, color: Color(0xFF5B7E6D)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Transfer Summary
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.info_outline_rounded, color: Color(0xFF1E40AF), size: 18),
                          SizedBox(width: 8),
                          Text('Transfer Summary', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1E40AF))),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(Icons.swap_horiz_rounded, size: 18, color: Color(0xFF1E40AF)),
                          const SizedBox(width: 10),
                          const Text('Transfer Type', style: TextStyle(fontSize: 13, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(type, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF107C41))),
                          ),
                        ],
                      ),
                      const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      _summaryRow(Icons.account_balance_wallet_rounded, 'From Account', fromAccount),
                      const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      _summaryRow(Icons.account_balance_wallet_rounded, 'To Account', toAccount),
                      const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      Row(
                        children: [
                          const Icon(Icons.attach_money_rounded, size: 18, color: Color(0xFF1E40AF)),
                          const SizedBox(width: 10),
                          const Text('Amount', style: TextStyle(fontSize: 13, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
                          const Spacer(),
                          Text('ETB ${fmt.format(amount)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF107C41))),
                        ],
                      ),
                      const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      _summaryRow(Icons.description_outlined, 'Description', description),
                      const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      _summaryRow(Icons.calendar_today_rounded, 'Date & Time', 'Nov 16, 2025 • 09:41 PM'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Fees and Balance Section
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF8EE),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFB6E8C8)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.receipt_long_rounded, color: Color(0xFF107C41), size: 18),
                          const SizedBox(width: 8),
                          const Text('Transfer Fee', style: TextStyle(fontSize: 13, color: Color(0xFF0F3E28), fontWeight: FontWeight.w600)),
                          const SizedBox(width: 4),
                          const Icon(Icons.info_outline_rounded, color: Color(0xFF5B7E6D), size: 14),
                          const Spacer(),
                          Text('ETB ${fee.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF107C41))),
                        ],
                      ),
                      const Divider(height: 20, color: Color(0xFFB6E8C8)),
                      Row(
                        children: [
                          const Icon(Icons.trending_up_rounded, color: Color(0xFF107C41), size: 18),
                          const SizedBox(width: 8),
                          const Text('New Balance (From Account)', style: TextStyle(fontSize: 13, color: Color(0xFF0F3E28), fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text('ETB ${fmt.format(newBalance)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Secure Transfer Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.shield_rounded, color: Color(0xFF2563EB), size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Secure Transfer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E40AF))),
                            SizedBox(height: 2),
                            Text('Your transfer is protected and will be processed securely.',
                                style: TextStyle(fontSize: 11, color: Color(0xFF3B82F6))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Buttons: Edit & Confirm Transfer
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: OutlinedButton(
                        onPressed: () => context.pop(),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF107C41), width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.undo_rounded, color: Color(0xFF107C41), size: 18),
                            SizedBox(width: 6),
                            Text('Edit', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF107C41))),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () async {
                          try {
                            if (fromAccountId != null && toAccountId != null) {
                              await ref.read(accountRepositoryProvider).transferFunds(
                                    sourceAccountId: fromAccountId,
                                    destinationAccountId: toAccountId,
                                    amount: amount,
                                    note: description,
                                  );
                            } else if (fromAccountId != null) {
                              await ref.read(transactionRepositoryProvider).createTransaction(
                                    amount: amount,
                                    type: 'expense',
                                    accountId: fromAccountId,
                                    category: 'Transfer',
                                    date: DateTime.now(),
                                    note: '$description ($toAccount)',
                                  );
                            }
                            ref.invalidate(userAccountsProvider);
                            ref.invalidate(financialSummaryProvider);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Transfer confirmed and processed successfully!'),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                              context.pop();
                              context.pop();
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Transfer failed: $e'),
                                  backgroundColor: const Color(0xFFDC2626),
                                ),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF107C41),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          elevation: 0,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 6),
                            Text('Confirm Transfer', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Tip Card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF8EE),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFB6E8C8)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 22),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tip:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                            Text('Keep your account balance safe and only transfer to trusted people.',
                                style: TextStyle(fontSize: 11, color: Color(0xFF5B7E6D))),
                          ],
                        ),
                      ),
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

  Widget _summaryRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF1E40AF)),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500)),
        const Spacer(),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
      ],
    );
  }
}
