import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../accounts/domain/models/account.dart';
import '../../../accounts/presentation/widgets/account_selector_sheet.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../notifications/data/notifications_repository.dart';

class TransferMoneyScreen extends ConsumerStatefulWidget {
  const TransferMoneyScreen({super.key});

  @override
  ConsumerState<TransferMoneyScreen> createState() =>
      _TransferMoneyScreenState();
}

class _TransferMoneyScreenState extends ConsumerState<TransferMoneyScreen> {
  final _amountController = TextEditingController();
  final _recipientController = TextEditingController();
  final _descController = TextEditingController();

  int _transferType = 0; // 0=Internal Transfer, 1=Send to Someone
  String? _sourceAccountId;
  String? _destinationAccountId;
  String? _sourceAccountError;
  String? _destAccountError;
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _recipientController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _amountController.clear();
      _recipientController.clear();
      _descController.clear();
      _sourceAccountId = null;
      _destinationAccountId = null;
      _sourceAccountError = null;
      _destAccountError = null;
      _transferType = 0;
    });
  }

  void _showAccountPicker(BuildContext context, List<Account> accounts, bool isSource) {
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No accounts registered yet. Please add a bank account first.')),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    isSource ? 'Select Source Account' : 'Select Destination Account',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F3E28),
                    ),
                  ),
                ),
                const Divider(),
                ...accounts.map((acc) {
                  return ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE8F5E9),
                      child: Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF107C41)),
                    ),
                    title: Text(acc.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('ETB ${acc.balance.toStringAsFixed(2)} • ${acc.type}'),
                    onTap: () {
                      setState(() {
                        if (isSource) {
                          _sourceAccountId = acc.id;
                        } else {
                          _destinationAccountId = acc.id;
                        }
                      });
                      Navigator.pop(ctx);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleTransfer(List<Account> accounts) async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount.')),
      );
      return;
    }

    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No accounts found. Please add an account first.')),
      );
      return;
    }

    if (_sourceAccountId == null) {
      if (accounts.length == 1) {
        _sourceAccountId = accounts.first.id;
      } else {
        setState(() => _sourceAccountError = 'Please select a source account.');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select where money is transferred from.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }
    }

    final fromId = _sourceAccountId!;
    final fromAcc = accounts.firstWhere((a) => a.id == fromId, orElse: () => accounts.first);

    if (amount > fromAcc.balance) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Insufficient balance. Available: ETB ${fromAcc.balance.toStringAsFixed(2)}')),
      );
      return;
    }

    if (_transferType == 0) {
      if (_destinationAccountId == null) {
        setState(() => _destAccountError = 'Please select a destination account.');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select destination account for internal transfer.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }
      if (_destinationAccountId == fromId) {
        setState(() => _destAccountError = 'Source and destination accounts must be different.');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Source and destination accounts must be different.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }
      final toId = _destinationAccountId!;
      final toAcc = accounts.firstWhere((a) => a.id == toId, orElse: () => accounts.last);

      context.push(
        '/transactions/transfer/confirm',
        extra: {
          'amount': amount,
          'fromAccountId': fromAcc.id,
          'toAccountId': toAcc.id,
          'fromAccount': '${fromAcc.name} (ETB ${fromAcc.balance.toStringAsFixed(0)})',
          'toAccount': '${toAcc.name} (ETB ${toAcc.balance.toStringAsFixed(0)})',
          'fromBalance': fromAcc.balance,
          'description': _descController.text.trim().isNotEmpty ? _descController.text.trim() : 'Internal Transfer',
          'type': 'Internal Transfer',
        },
      );
    } else {
      // Send to someone
      if (_recipientController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter recipient phone or account.')),
        );
        return;
      }

      context.push(
        '/transactions/transfer/confirm',
        extra: {
          'amount': amount,
          'fromAccountId': fromAcc.id,
          'toAccountId': null,
          'fromAccount': '${fromAcc.name} (ETB ${fromAcc.balance.toStringAsFixed(0)})',
          'toAccount': _recipientController.text.trim(),
          'fromBalance': fromAcc.balance,
          'description': _descController.text.trim().isNotEmpty ? _descController.text.trim() : 'Transfer to recipient',
          'type': 'Send to Someone',
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount =
        ref
            .watch(notificationsProvider)
            .valueOrNull
            ?.where((n) => !n.isRead)
            .length ??
        0;
    final accountsAsync = ref.watch(userAccountsProvider);
    final accounts = accountsAsync.valueOrNull ?? [];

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
                              ),
                            ),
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
                                    width: 18,
                                    height: 18,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFEF4444),
                                      shape: BoxShape.circle,
                                    ),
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
                            child: const Icon(
                              Icons.person_outline_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Transfer Money',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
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

          // Body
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
                        child: const Icon(
                          Icons.swap_horiz_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Send Money',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F3E28),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Transfer money between your accounts or to others.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF5B7E6D),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Step 1: Transfer Type
                _buildStepHeader(1, 'Transfer Type'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _transferType = 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: _transferType == 0
                                ? const Color(0xFF107C41)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _transferType == 0
                                  ? const Color(0xFF107C41)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.swap_horiz_rounded,
                                color: _transferType == 0
                                    ? Colors.white
                                    : const Color(0xFF107C41),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Internal Transfer',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _transferType == 0
                                            ? Colors.white
                                            : const Color(0xFF0F3E28),
                                      ),
                                    ),
                                    Text(
                                      'Between my accounts',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: _transferType == 0
                                            ? Colors.white70
                                            : const Color(0xFF5B7E6D),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _transferType = 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: _transferType == 1
                                ? const Color(0xFF107C41)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _transferType == 1
                                  ? const Color(0xFF107C41)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.people_alt_rounded,
                                color: _transferType == 1
                                    ? Colors.white
                                    : const Color(0xFF2563EB),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Send to Someone',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _transferType == 1
                                            ? Colors.white
                                            : const Color(0xFF0F3E28),
                                      ),
                                    ),
                                    Text(
                                      'To other people',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: _transferType == 1
                                            ? Colors.white70
                                            : const Color(0xFF5B7E6D),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Step 2: From Account
                AccountSelectorField(
                  label: 'From Account (የሚወጣበት ሂሳብ)',
                  selectedAccountId: _sourceAccountId,
                  errorMessage: _sourceAccountError,
                  helperText: 'Select account to transfer money from',
                  onAccountSelected: (acc) {
                    setState(() {
                      _sourceAccountId = acc.id;
                      _sourceAccountError = null;
                      if (_destinationAccountId == acc.id) {
                        _destinationAccountId = null;
                      }
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Step 3: To Account / Recipient
                if (_transferType == 0) ...[
                  AccountSelectorField(
                    label: 'To Account (የሚገባበት ሂሳብ)',
                    selectedAccountId: _destinationAccountId,
                    excludedAccountId: _sourceAccountId,
                    errorMessage: _destAccountError,
                    helperText: 'Select destination account (must be different)',
                    onAccountSelected: (acc) {
                      setState(() {
                        _destinationAccountId = acc.id;
                        _destAccountError = null;
                      });
                    },
                  ),
                ] else ...[
                  _buildStepHeader(3, 'Recipient Phone or Account'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.person_outline_rounded,
                          color: Color(0xFF2563EB),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _recipientController,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF0F3E28),
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Enter Recipient Phone or Account',
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF94A3B8),
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Step 4: Amount
                _buildStepHeader(4, 'Amount'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F3E28),
                          ),
                          decoration: const InputDecoration(
                            hintText: '0.00',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          children: [
                            Text(
                              'ETB',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E40AF),
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: Color(0xFF1E40AF),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Step 5: Description
                _buildStepHeader(5, 'Description (Optional)'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: TextField(
                    controller: _descController,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF0F3E28),
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Add a note...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF94A3B8),
                      ),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Secure & Safe Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF8EE),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFB6E8C8)),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Secure & Safe',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F3E28),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Your transfer is protected and will be processed securely.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF5B7E6D),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Reset & Transfer Money Buttons
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: OutlinedButton(
                        onPressed: _reset,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: Color(0xFF107C41),
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.refresh_rounded,
                              color: Color(0xFF107C41),
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Reset',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF107C41),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () => _handleTransfer(accounts),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF107C41),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          elevation: 0,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.send_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Transfer Money',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Quick Tips
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF8EE),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFB6E8C8)),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Quick Tips',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F3E28),
                              ),
                            ),
                            Text(
                              'Double-check the recipient and amount before sending.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF5B7E6D),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: Color(0xFF5B7E6D),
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

  Widget _buildStepHeader(int step, String title) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: Color(0xFF1E40AF),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$step',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F3E28),
          ),
        ),
      ],
    );
  }
}
