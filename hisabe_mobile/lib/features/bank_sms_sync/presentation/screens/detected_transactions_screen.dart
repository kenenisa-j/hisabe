import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:hisabe_mobile/app/theme/app_colors.dart';
import 'package:hisabe_mobile/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:hisabe_mobile/features/accounts/presentation/widgets/account_selector_sheet.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/presentation/providers/bank_sms_sync_providers.dart';

class DetectedTransactionsScreen extends ConsumerStatefulWidget {
  final String? focusFingerprint;

  const DetectedTransactionsScreen({super.key, this.focusFingerprint});

  @override
  ConsumerState<DetectedTransactionsScreen> createState() =>
      _DetectedTransactionsScreenState();
}

class _DetectedTransactionsScreenState
    extends ConsumerState<DetectedTransactionsScreen> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bankSmsSyncNotifierProvider);
    final notifier = ref.read(bankSmsSyncNotifierProvider.notifier);
    final accountsAsync = ref.watch(userAccountsProvider);

    final pendingTransactions = state.detectedTransactions
        .where(
          (t) =>
              t.reviewStatus == SmsReviewStatus.needsReview ||
              t.reviewStatus == SmsReviewStatus.possibleDuplicate ||
              t.reviewStatus == SmsReviewStatus.accountSelectionRequired,
        )
        .toList();

    final isFocused = widget.focusFingerprint != null && !_showAll;
    final transactions = isFocused
        ? state.detectedTransactions
            .where((t) => t.fingerprint == widget.focusFingerprint)
            .toList()
        : pendingTransactions;

    return Scaffold(
      appBar: AppBar(
        title: Text(isFocused ? 'Check this transaction' : 'Check bank messages'),
        actions: [
          if (isFocused && pendingTransactions.length > 1)
            TextButton(
              onPressed: () => setState(() => _showAll = true),
              child: Text('Show all (${pendingTransactions.length})'),
            )
          else if (transactions.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all_rounded),
              tooltip: 'Clear All',
              onPressed: () => _confirmClearAll(context, notifier),
            ),
        ],
      ),
      body: transactions.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No bank messages to check',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'New bank messages will appear here when detected.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final tx = transactions[index];
                return _buildTransactionCard(context, tx, accountsAsync);
              },
            ),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    ParsedBankTransaction tx,
    AsyncValue accountsAsync,
  ) {
    final isIncome = tx.direction == BankTransactionDirection.income;
    final color = isIncome ? Colors.green : Colors.redAccent;
    final currencyFormat = NumberFormat('#,##0.00');

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bank & Duplicate Warning Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        tx.bankCode,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tx.bankName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isIncome ? 'INCOME' : 'EXPENSE',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),

            if (tx.reviewStatus == SmsReviewStatus.possibleDuplicate ||
                tx.isDuplicateCandidate) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.shade400),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.amber.shade800,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'You may have already added this transaction.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.amber.shade900,
                              side: BorderSide(color: Colors.amber.shade600),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                            ),
                            onPressed: () async {
                              await ref
                                  .read(bankSmsSyncNotifierProvider.notifier)
                                  .linkToExistingTransaction(tx);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Linked to your existing transaction.',
                                  ),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                            },
                            child: const Text(
                              'Link to existing transaction',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber.shade700,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 6),
                            ),
                            onPressed: () => _openConfirmationSheet(
                              context,
                              tx,
                              accountsAsync,
                            ),
                            child: const Text(
                              'Save as separate transaction',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            if (tx.reviewStatus == SmsReviewStatus.accountSelectionRequired ||
                tx.matchedAccountId == null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.help_outline_rounded,
                      color: Colors.blue.shade700,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Please check this transaction. Tap Confirm transaction to select which account it belongs to.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const Divider(height: 24),

            // Amount and Direction Summary
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${isIncome ? "+" : "-"}${currencyFormat.format(tx.amount)} ${tx.currency}',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isIncome
                            ? 'You received ${tx.currency} ${currencyFormat.format(tx.amount)} in ${tx.matchedAccountName ?? tx.bankName}.'
                            : 'You sent ${tx.currency} ${currencyFormat.format(tx.amount)} from ${tx.matchedAccountName ?? tx.bankName}.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade800,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      DateFormat('MMM dd, yyyy').format(tx.transactionDate),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    Text(
                      DateFormat('HH:mm').format(tx.transactionDate),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Complete Counterparty Details Box (Requirement E & F)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDetailRow(
                    label: isIncome ? 'From (Sender):' : 'From (Account):',
                    value: isIncome
                        ? (tx.senderName ??
                              tx.senderOrCounterparty ??
                              'Not provided by bank SMS')
                        : (tx.matchedAccountName != null
                              ? '${tx.matchedAccountName} (${tx.matchedAccountMasked ?? "****${tx.accountSuffix ?? ""}"})'
                              : (tx.accountSuffix != null
                                    ? 'Account ****${tx.accountSuffix}'
                                    : 'Not provided by bank SMS')),
                    isHighlight: !isIncome,
                  ),
                  const SizedBox(height: 6),
                  _buildDetailRow(
                    label: isIncome
                        ? 'To (Registered Account):'
                        : 'To (Recipient):',
                    value: isIncome
                        ? (tx.matchedAccountName != null
                              ? '${tx.matchedAccountName} (${tx.matchedAccountMasked ?? "****${tx.accountSuffix ?? ""}"})'
                              : (tx.accountSuffix != null
                                    ? 'Account ****${tx.accountSuffix}'
                                    : 'Not provided by bank SMS'))
                        : (tx.receiverName ??
                              tx.senderOrCounterparty ??
                              'Not provided by bank SMS'),
                    isHighlight: isIncome,
                  ),
                  const SizedBox(height: 6),
                  _buildDetailRow(
                    label: 'Destination Bank:',
                    value:
                        tx.destinationBank ??
                        (isIncome ? tx.bankName : 'Not provided by bank SMS'),
                  ),
                  const SizedBox(height: 6),
                  _buildDetailRow(
                    label: 'Source Bank:',
                    value:
                        tx.sourceBank ??
                        (!isIncome ? tx.bankName : 'Not provided by bank SMS'),
                  ),
                  const SizedBox(height: 6),
                  _buildDetailRow(
                    label: 'Transaction Ref:',
                    value:
                        tx.transactionReference ?? 'Not provided by bank SMS',
                  ),
                  if (tx.fee != null) ...[
                    const SizedBox(height: 6),
                    _buildDetailRow(
                      label: 'Fee:',
                      value: '${currencyFormat.format(tx.fee)} ${tx.currency}',
                    ),
                  ],
                  if (tx.availableBalance != null) ...[
                    const SizedBox(height: 6),
                    _buildDetailRow(
                      label: 'Balance After Txn:',
                      value:
                          '${currencyFormat.format(tx.availableBalance)} ${tx.currency}',
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Action Buttons: Reject & Confirm
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      ref
                          .read(bankSmsSyncNotifierProvider.notifier)
                          .rejectTransaction(tx);
                    },
                    child: const Text('Reject transaction'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () =>
                        _openConfirmationSheet(context, tx, accountsAsync),
                    child: const Text('Confirm transaction'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required String label,
    required String value,
    bool isHighlight = false,
  }) {
    final isNotProvided = value == 'Not provided by bank SMS';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.blueGrey,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
              color: isNotProvided
                  ? Colors.grey.shade400
                  : (isHighlight ? AppColors.primary : Colors.black87),
              fontStyle: isNotProvided ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ),
      ],
    );
  }

  void _openConfirmationSheet(
    BuildContext context,
    ParsedBankTransaction tx,
    AsyncValue accountsAsync,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return _TransactionConfirmationSheet(tx: tx);
      },
    );
  }

  void _confirmClearAll(BuildContext context, BankSmsSyncNotifier notifier) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Detected Transactions?'),
        content: const Text(
          'This will remove all pending unconfirmed transactions from your review list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              notifier.clearAll();
              Navigator.pop(ctx);
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}

class _TransactionConfirmationSheet extends ConsumerStatefulWidget {
  final ParsedBankTransaction tx;

  const _TransactionConfirmationSheet({required this.tx});

  @override
  ConsumerState<_TransactionConfirmationSheet> createState() =>
      _TransactionConfirmationSheetState();
}

class _TransactionConfirmationSheetState
    extends ConsumerState<_TransactionConfirmationSheet> {
  String? _selectedAccountId;
  String _selectedCategory = 'General';
  late final TextEditingController _noteController;

  final List<String> _categories = [
    'General',
    'Food & Dining',
    'Transportation',
    'Shopping',
    'Utilities',
    'Salary & Income',
    'Transfer',
    'Health',
    'Entertainment',
  ];

  @override
  void initState() {
    super.initState();
    _selectedAccountId = widget.tx.matchedAccountId;
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(userAccountsProvider);
    final notifier = ref.read(bankSmsSyncNotifierProvider.notifier);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Confirm Transaction',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Target Account Selector
          accountsAsync.when(
            data: (accounts) {
              if (accounts.isEmpty) {
                return const Text(
                  'No accounts found. Please create an account first.',
                );
              }
              if (_selectedAccountId == null && accounts.length == 1) {
                _selectedAccountId = accounts.first.id;
              }
              final matchedName = widget.tx.matchedAccountName;
              return AccountSelectorField(
                label: widget.tx.direction == BankTransactionDirection.income
                    ? 'Receiving Account (የሚገባበት ሂሳብ)'
                    : 'Spending Account (የሚወጣበት ሂሳብ)',
                selectedAccountId: _selectedAccountId,
                helperText:
                    widget.tx.accountMatchStatus == AccountMatchStatus.matched
                    ? 'Auto-matched: ${matchedName ?? widget.tx.bankName}'
                    : 'Select registered account for this transaction',
                onAccountSelected: (acc) {
                  setState(() => _selectedAccountId = acc.id);
                },
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (err, _) => Text('Error loading accounts: $err'),
          ),

          const SizedBox(height: 16),

          // Category Selector
          const Text('Category', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
            items: _categories.map((cat) {
              return DropdownMenuItem<String>(value: cat, child: Text(cat));
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedCategory = val);
            },
          ),

          const SizedBox(height: 16),

          // Custom Note
          const Text(
            'Description / Note (Optional)',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _noteController,
            decoration: InputDecoration(
              hintText: 'Add an optional note or description...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Confirm Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _selectedAccountId == null
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(context);

                      final success = await notifier.confirmTransaction(
                        tx: widget.tx,
                        targetAccountId: _selectedAccountId!,
                        category: _selectedCategory,
                        customNote: _noteController.text,
                      );

                      if (mounted) {
                        navigator.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              success
                                  ? 'Transaction saved successfully!'
                                  : 'Failed to record transaction.',
                            ),
                            backgroundColor: success
                                ? Colors.green
                                : Colors.red,
                          ),
                        );
                      }
                    },
              child: const Text(
                'Save Transaction',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
