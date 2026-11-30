import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/bank_brand_logo.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../data/account_repository.dart';
import '../../domain/models/account.dart';

class AccountDetailScreen extends ConsumerStatefulWidget {
  final String accountId;

  const AccountDetailScreen({
    super.key,
    required this.accountId,
  });

  @override
  ConsumerState<AccountDetailScreen> createState() => _AccountDetailScreenState();
}

class _AccountDetailScreenState extends ConsumerState<AccountDetailScreen> {
  bool _isNumberVisible = false;
  bool _isSmsScanningEnabled = true;

  Future<void> _handleDelete(Account? account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Account', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F3E28))),
        content: const Text(
          'Are you sure you want to remove this account permanently? All linked data will be deleted.',
          style: TextStyle(color: Color(0xFF5B7E6D)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF5B7E6D))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final repository = ref.read(accountRepositoryProvider);
        await repository.deleteAccount(widget.accountId);
        ref.invalidate(userAccountsProvider);
        ref.invalidate(financialSummaryProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Account deleted successfully.'), backgroundColor: AppColors.primary),
          );
          context.pop();
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to delete account.'), backgroundColor: Color(0xFFDC2626)),
          );
        }
      }
    }
  }

  Future<void> _showEditAccountSheet(Account? account) async {
    if (account == null) return;
    final nameController = TextEditingController(text: account.name);
    String selectedType = ['bank', 'mobile_money', 'cash', 'wallet'].contains(account.type)
        ? account.type
        : 'bank';
    String selectedCurrency = ['ETB', 'USD', 'EUR', 'GBP', 'AED', 'SAR'].contains(account.currency)
        ? account.currency
        : 'ETB';
    bool isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Account Details',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Account Name',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedType,
                decoration: InputDecoration(
                  labelText: 'Account Type',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: const [
                  DropdownMenuItem(value: 'bank', child: Text('Bank Account')),
                  DropdownMenuItem(value: 'mobile_money', child: Text('Mobile Wallet')),
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'wallet', child: Text('Wallet')),
                ],
                onChanged: (val) {
                  if (val != null) setModalState(() => selectedType = val);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedCurrency,
                decoration: InputDecoration(
                  labelText: 'Currency',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: const [
                  DropdownMenuItem(value: 'ETB', child: Text('ETB')),
                  DropdownMenuItem(value: 'USD', child: Text('USD')),
                  DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                  DropdownMenuItem(value: 'GBP', child: Text('GBP')),
                  DropdownMenuItem(value: 'AED', child: Text('AED')),
                  DropdownMenuItem(value: 'SAR', child: Text('SAR')),
                ],
                onChanged: (val) {
                  if (val != null) setModalState(() => selectedCurrency = val);
                },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final trimmed = nameController.text.trim();
                          if (trimmed.isEmpty) return;
                          setModalState(() => isSaving = true);
                          try {
                            await ref.read(accountRepositoryProvider).updateAccount(
                                  id: account.id,
                                  name: trimmed,
                                  type: selectedType,
                                  currency: selectedCurrency,
                                );
                            ref.invalidate(userAccountsProvider);
                            ref.invalidate(financialSummaryProvider);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text('Account details updated!'),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                            }
                          } finally {
                            if (ctx.mounted) setModalState(() => isSaving = false);
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    nameController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount =
        ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 0;
    final accountsAsync = ref.watch(userAccountsProvider);
    final accounts = accountsAsync.valueOrNull ?? [];
    final account = accounts.where((a) => a.id == widget.accountId).firstOrNull;
    final netFlows = ref.watch(accountsNetFlowProvider).valueOrNull ?? [];
    final netFlow = netFlows.where((f) => f.accountId == widget.accountId).firstOrNull;
    final currentUser = ref.watch(currentUserProvider);

    if (accountsAsync.isLoading && account == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF5F9F7),
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (account == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F9F7),
        appBar: AppBar(title: const Text('Account Details')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.account_balance_wallet_outlined, size: 52, color: Color(0xFF5B7E6D)),
              const SizedBox(height: 12),
              const Text('Account not found', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: const Size(120, 42)),
                onPressed: () => context.pop(),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    final fmt = NumberFormat('#,##0');
    final bankName = account.name;
    final accountHolder = (currentUser?.name.trim().isNotEmpty == true)
        ? currentUser!.name.trim()
        : account.name;
    final balance = account.balance;
    final currency = account.currency;
    final totalInflows = netFlow?.totalIncome ?? 0.0;
    final totalOutflows = netFlow?.totalExpense ?? 0.0;
    final netChange = totalInflows - totalOutflows;
    final accountTypeLabel = switch (account.type.toLowerCase()) {
      'cash' => 'Cash Wallet',
      'mobile_money' => 'Mobile Wallet',
      'wallet' => 'Digital Wallet',
      _ => 'Bank Account',
    };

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
                              'Bank Account Details',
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
                // Top Hero Card with REAL Bank Logo
                Container(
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
                          BankBrandLogo(name: bankName, size: 48, isCircle: true),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bankName,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)),
                                ),
                                const SizedBox(height: 2),
                                const Text('Main Wallet', style: TextStyle(fontSize: 12, color: Color(0xFF5B7E6D))),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.check_circle_rounded, color: Color(0xFF107C41), size: 13),
                                SizedBox(width: 4),
                                Text('Active', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF107C41))),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '$currency ${fmt.format(balance)}',
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF0F3E28)),
                      ),
                      const Text(
                        'Available Balance',
                        style: TextStyle(fontSize: 11, color: Color(0xFF5B7E6D), fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Account Information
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
                          Text('Account Information', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1E40AF))),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _infoRow(Icons.account_balance_rounded, 'Account Label', bankName),
                      const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      _infoRow(Icons.person_outline_rounded, 'Owner Name', accountHolder),
                      const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      _infoRow(Icons.person_pin_outlined, 'Account Type', accountTypeLabel),
                      const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      _infoRow(Icons.currency_exchange_rounded, 'Currency', currency),
                      const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      _infoRow(Icons.account_balance_wallet_outlined, 'Current Balance', '$currency ${fmt.format(balance)}'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Account Insights
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.bar_chart_rounded, color: AppColors.primary, size: 20),
                          SizedBox(width: 8),
                          Text('Account Insights', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28))),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _statColumn(
                              icon: Icons.account_balance_wallet_rounded,
                              label: 'Total Inflows',
                              value: '$currency ${fmt.format(totalInflows)}',
                              color: const Color(0xFF107C41),
                            ),
                          ),
                          Container(width: 1, height: 40, color: const Color(0xFFE2E8F0)),
                          Expanded(
                            child: _statColumn(
                              icon: Icons.account_balance_wallet_rounded,
                              label: 'Total Outflows',
                              value: '$currency ${fmt.format(totalOutflows)}',
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                          Container(width: 1, height: 40, color: const Color(0xFFE2E8F0)),
                          Expanded(
                            child: _statColumn(
                              icon: Icons.trending_up_rounded,
                              label: 'Net Change',
                              value: '${netChange < 0 ? "-" : ""}$currency ${fmt.format(netChange.abs())}',
                              color: netChange >= 0 ? const Color(0xFF107C41) : const Color(0xFFDC2626),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Actions List
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      _actionTile(
                        icon: Icons.settings_outlined,
                        iconBg: const Color(0xFFEFF6FF),
                        iconColor: const Color(0xFF2563EB),
                        title: 'Edit Account Details',
                        subtitle: 'Update account information',
                        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF5B7E6D), size: 20),
                        onTap: () => _showEditAccountSheet(account),
                      ),
                      const Divider(height: 1, indent: 60, color: Color(0xFFF1F5F9)),
                      ListTile(
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(color: const Color(0xFFEAF8EE), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.verified_user_rounded, color: AppColors.primary, size: 20),
                        ),
                        title: const Text('Enable Bank SMS Scanning',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                        subtitle: const Text('Auto-import transactions from bank SMS',
                            style: TextStyle(fontSize: 11, color: Color(0xFF5B7E6D))),
                        trailing: Switch(
                          value: _isSmsScanningEnabled,
                          activeColor: AppColors.primary,
                          onChanged: (val) => setState(() => _isSmsScanningEnabled = val),
                        ),
                      ),
                      const Divider(height: 1, indent: 60, color: Color(0xFFF1F5F9)),
                      _actionTile(
                        icon: Icons.delete_outline_rounded,
                        iconBg: const Color(0xFFFEF2F2),
                        iconColor: const Color(0xFFDC2626),
                        title: 'Delete Account',
                        subtitle: 'Remove this account permanently',
                        titleColor: const Color(0xFFDC2626),
                        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFDC2626), size: 20),
                        onTap: () => _handleDelete(account),
                      ),
                    ],
                  ),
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
                  child: const Row(
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 22),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tip:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
                            Text('Keep your account details up to date for better tracking and accurate reports.',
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

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF1E40AF)),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF5B7E6D),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F3E28),
            ),
          ),
        ),
      ],
    );
  }

  Widget _statColumn({required IconData icon, required String label, required String value, required Color color}) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF5B7E6D)), textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color), textAlign: TextAlign.center),
      ],
    );
  }

  Widget _actionTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    Color? titleColor,
    required Widget trailing,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: titleColor ?? const Color(0xFF0F3E28))),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF5B7E6D))),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
