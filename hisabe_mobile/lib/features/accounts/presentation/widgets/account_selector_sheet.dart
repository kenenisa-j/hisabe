import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/bank_brand_logo.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../domain/models/account.dart';

/// Provider tracking the most recently selected account ID for quick access
final mostRecentAccountIdProvider = StateProvider<String?>((ref) => null);

/// Reusable interactive field that displays the selected account and opens the account selection sheet
class AccountSelectorField extends ConsumerWidget {
  final String label;
  final String? selectedAccountId;
  final ValueChanged<Account> onAccountSelected;
  final String? errorMessage;
  final String? helperText;
  final bool isRequired;
  final String? excludedAccountId; // Prevent selecting the same account in transfers

  const AccountSelectorField({
    super.key,
    required this.label,
    required this.selectedAccountId,
    required this.onAccountSelected,
    this.errorMessage,
    this.helperText,
    this.isRequired = true,
    this.excludedAccountId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(userAccountsProvider);
    final accounts = accountsAsync.valueOrNull ?? [];
    final selectedAccount = accounts.where((a) => a.id == selectedAccountId).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F3E28),
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => showAccountSelectorSheet(
            context: context,
            title: label,
            selectedAccountId: selectedAccountId,
            excludedAccountId: excludedAccountId,
            onAccountSelected: onAccountSelected,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: errorMessage != null
                    ? const Color(0xFFDC2626)
                    : selectedAccount != null
                        ? const Color(0xFF107C41)
                        : const Color(0xFFE2E8F0),
                width: selectedAccount != null || errorMessage != null ? 1.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                if (selectedAccount != null) ...[
                  _buildAccountIcon(selectedAccount),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedAccount.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F3E28),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _formatAccountType(selectedAccount.type),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                            if (selectedAccount.accountNumber != null &&
                                selectedAccount.accountNumber!.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Text(
                                _maskAccountNumber(selectedAccount.accountNumber!),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                            const Spacer(),
                            Text(
                              '${selectedAccount.currency} ${NumberFormat('#,##0.00').format(selectedAccount.balance)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF107C41),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF64748B), size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Account',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                        Text(
                          'Choose where money is moving',
                          style: TextStyle(fontSize: 11, color: Color(0xFFCBD5E1)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B)),
              ],
            ),
          ),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              errorMessage!,
              style: const TextStyle(
                color: Color(0xFFDC2626),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ] else if (helperText != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              helperText!,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 11,
              ),
            ),
          ),
        ],
      ],
    );
  }

  static Widget _buildAccountIcon(Account acc) {
    final typeLower = acc.type.toLowerCase();
    if (typeLower == 'cash' || acc.name.toLowerCase().contains('cash')) {
      return Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFFEAF8EE),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.payments_rounded, color: Color(0xFF107C41), size: 20),
      );
    }
    if (typeLower == 'mobile_money' ||
        typeLower.contains('wallet') ||
        acc.name.toLowerCase().contains('telebirr') ||
        acc.name.toLowerCase().contains('cbe birr') ||
        acc.name.toLowerCase().contains('mpesa')) {
      return Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.phone_android_rounded, color: Color(0xFF1E40AF), size: 20),
      );
    }
    return BankBrandLogo(name: acc.name, size: 38, isCircle: true);
  }

  static String _formatAccountType(String type) {
    switch (type.toLowerCase()) {
      case 'cash':
        return 'Cash Account';
      case 'mobile_money':
        return 'Mobile Wallet';
      case 'bank':
      default:
        return 'Bank Account';
    }
  }

  static String _maskAccountNumber(String raw) {
    final clean = raw.replaceAll(RegExp(r'\s+'), '');
    if (clean.length > 4) {
      return '****${clean.substring(clean.length - 4)}';
    }
    return clean;
  }
}

/// Opens the reusable bottom sheet modal for choosing a registered account
void showAccountSelectorSheet({
  required BuildContext context,
  required String title,
  required String? selectedAccountId,
  String? excludedAccountId,
  required ValueChanged<Account> onAccountSelected,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Consumer(
      builder: (context, ref, _) {
        final accountsAsync = ref.watch(userAccountsProvider);
        final recentId = ref.watch(mostRecentAccountIdProvider);

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F3E28),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Select which registered account to use',
                              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 18),
                Expanded(
                  child: accountsAsync.when(
                    data: (accounts) {
                      final availableAccounts = accounts
                          .where((a) => !a.isArchived && a.id != excludedAccountId)
                          .toList();

                      if (availableAccounts.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.account_balance_outlined, size: 48, color: Color(0xFF94A3B8)),
                                const SizedBox(height: 12),
                                const Text(
                                  'No Suitable Accounts Found',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Add an account to record transactions.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    context.push('/accounts/add');
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Add Account'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      // Sort with recently used or selected account near the top
                      final sorted = List<Account>.from(availableAccounts);
                      if (recentId != null) {
                        sorted.sort((a, b) {
                          if (a.id == recentId) return -1;
                          if (b.id == recentId) return 1;
                          return 0;
                        });
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: sorted.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final acc = sorted[index];
                          final isSelected = acc.id == selectedAccountId;
                          final isRecent = acc.id == recentId;

                          return GestureDetector(
                            onTap: () {
                              ref.read(mostRecentAccountIdProvider.notifier).state = acc.id;
                              onAccountSelected(acc);
                              Navigator.pop(ctx);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFFEAF8EE) : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected ? const Color(0xFF107C41) : const Color(0xFFE2E8F0),
                                  width: isSelected ? 2 : 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.02),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  AccountSelectorField._buildAccountIcon(acc),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                acc.name,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                                                  color: const Color(0xFF0F3E28),
                                                ),
                                              ),
                                            ),
                                            if (isRecent && !isSelected)
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFEFF6FF),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: const Text(
                                                  'Recent',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF1E40AF),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Text(
                                              AccountSelectorField._formatAccountType(acc.type),
                                              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                            ),
                                            if (acc.accountNumber != null && acc.accountNumber!.isNotEmpty) ...[
                                              const Text(' • ', style: TextStyle(color: Color(0xFFCBD5E1))),
                                              Text(
                                                AccountSelectorField._maskAccountNumber(acc.accountNumber!),
                                                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                              ),
                                            ],
                                            const Spacer(),
                                            Text(
                                              '${acc.currency} ${NumberFormat('#,##0.00').format(acc.balance)}',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: isSelected ? const Color(0xFF107C41) : const Color(0xFF1E293B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (isSelected)
                                    const Icon(Icons.check_circle_rounded, color: Color(0xFF107C41), size: 22)
                                  else
                                    const Icon(Icons.circle_outlined, color: Color(0xFFCBD5E1), size: 22),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                    error: (e, _) => Center(child: Text('Failed to load accounts: $e')),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push('/accounts/add');
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF107C41),
                      side: const BorderSide(color: Color(0xFF107C41), width: 1.2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Another Account', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
