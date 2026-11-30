import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:hisabe_mobile/app/theme/app_colors.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/registered_bank_account.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/presentation/providers/bank_sms_sync_providers.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/services/automatic_sms_listener_service.dart';

class AccountSmsScanScreen extends ConsumerStatefulWidget {
  final RegisteredBankAccount account;

  const AccountSmsScanScreen({super.key, required this.account});

  @override
  ConsumerState<AccountSmsScanScreen> createState() => _AccountSmsScanScreenState();
}

class _AccountSmsScanScreenState extends ConsumerState<AccountSmsScanScreen> {
  // Available time ranges with Full Data (All Time from start to end) as default
  static const List<Map<String, dynamic>> _timeRanges = [
    {'label': 'All Time (Full Data)', 'days': 0},
    {'label': '30 Days', 'days': 30},
    {'label': '60 Days', 'days': 60},
    {'label': '180 Days (6 Mos)', 'days': 180},
    {'label': '1 Year', 'days': 365},
    {'label': '2 Years', 'days': 730},
    {'label': '5 Years', 'days': 1825},
    {'label': '10 Years', 'days': 3650},
  ];

  int _selectedDays = 0; // Default: All Time (Full Data from start to end)
  bool _isScanning = false;
  bool _hasScanned = false;
  List<ParsedBankTransaction> _scannedTransactions = [];

  // Search state
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _startScan() async {
    final smsService = ref.read(automaticSmsListenerServiceProvider);

    if (Platform.isAndroid) {
      final granted = await smsService.requestPermission();
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('SMS permission is required to scan your bank messages.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }
    }

    setState(() {
      _isScanning = true;
      _hasScanned = false;
    });

    final notifier = ref.read(bankSmsSyncNotifierProvider.notifier);
    final results = await notifier.scanAccountTransactions(
      account: widget.account,
      daysRange: _selectedDays,
      smsService: smsService,
    );

    if (mounted) {
      setState(() {
        _isScanning = false;
        _hasScanned = true;
        _scannedTransactions = results;
      });
    }
  }

  /// Groups transactions strictly by calendar day (newest day first)
  Map<String, List<ParsedBankTransaction>> _groupTransactionsByDay(
    List<ParsedBankTransaction> list,
  ) {
    final Map<String, List<ParsedBankTransaction>> groups = {};
    final now = DateTime.now();

    for (final tx in list) {
      final date = tx.transactionDate;
      String key;
      if (date.year == now.year && date.month == now.month && date.day == now.day) {
        key = 'Today • ${DateFormat('MMM dd, yyyy').format(date)}';
      } else if (date.year == now.year &&
          date.month == now.month &&
          date.day == now.day - 1) {
        key = 'Yesterday • ${DateFormat('MMM dd, yyyy').format(date)}';
      } else {
        key = DateFormat('EEEE, MMM dd, yyyy').format(date);
      }

      groups.putIfAbsent(key, () => []).add(tx);
    }

    return groups;
  }

  @override
  Widget build(BuildContext context) {
    // Filter transactions by search query before grouping
    final filtered = _searchQuery.isEmpty
        ? _scannedTransactions
        : _scannedTransactions.where((tx) {
            final q = _searchQuery.toLowerCase();
            return tx.amount.toString().contains(q) ||
                (tx.senderName ?? '').toLowerCase().contains(q) ||
                (tx.receiverName ?? '').toLowerCase().contains(q) ||
                (tx.senderOrCounterparty ?? '').toLowerCase().contains(q) ||
                (tx.transactionReference ?? '').toLowerCase().contains(q) ||
                (tx.rawMessage ?? '').toLowerCase().contains(q);
          }).toList();

    final grouped = _groupTransactionsByDay(filtered);
    final totalIncome = _scannedTransactions
        .where((t) => t.direction == BankTransactionDirection.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    final totalExpense = _scannedTransactions
        .where((t) => t.direction == BankTransactionDirection.expense)
        .fold(0.0, (sum, t) => sum + t.amount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Account SMS'),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // 1. Target Account Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        widget.account.bankCode,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              widget.account.accountDisplayName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: widget.account.currency == 'USD'
                                    ? Colors.green.withValues(alpha: 0.15)
                                    : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                widget.account.currency,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: widget.account.currency == 'USD'
                                      ? Colors.green.shade800
                                      : Colors.black87,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.account.bankName} • ${widget.account.maskedAccountNumber}',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Matching Suffix: ****${widget.account.accountSuffix}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 2. Scan Time Window Selector
          const Text(
            'Scan Time Window',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Select how far back in your device messages to look for transactions:',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 10),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _timeRanges.map((range) {
              final isSelected = _selectedDays == range['days'];
              return ChoiceChip(
                label: Text(range['label'] as String),
                selected: isSelected,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 12,
                ),
                onSelected: _isScanning
                    ? null
                    : (selected) {
                        if (selected) {
                          setState(() => _selectedDays = range['days'] as int);
                        }
                      },
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // 3. Scan Trigger Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: _isScanning
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.radar_rounded),
              label: Text(
                _isScanning
                    ? 'Scanning Full Data for ${widget.account.bankCode}...'
                    : (_selectedDays == 0
                        ? 'Scan Full Data (Start to End)'
                        : 'Scan Last $_selectedDays Days for ${widget.account.accountDisplayName}'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                overflow: TextOverflow.ellipsis,
              ),
              onPressed: _isScanning ? null : _startScan,
            ),
          ),

          const SizedBox(height: 20),

          // 4. Scan Results View
          if (_hasScanned) ...[
            // Summary Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Found ${_scannedTransactions.length} Transactions',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Strictly ****${widget.account.accountSuffix}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text('Income', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          const SizedBox(height: 2),
                          Text(
                            '+${NumberFormat('#,##0.00').format(totalIncome)} ETB',
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      Container(width: 1, height: 28, color: Colors.grey.shade300),
                      Column(
                        children: [
                          const Text('Expense', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          const SizedBox(height: 2),
                          Text(
                            '-${NumberFormat('#,##0.00').format(totalExpense)} ETB',
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      Container(width: 1, height: 28, color: Colors.grey.shade300),
                      Column(
                        children: [
                          const Text('Net', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          const SizedBox(height: 2),
                          Text(
                            '${(totalIncome - totalExpense) >= 0 ? '+' : ''}${NumberFormat('#,##0.00').format(totalIncome - totalExpense)} ETB',
                            style: TextStyle(
                              color: (totalIncome - totalExpense) >= 0
                                  ? Colors.blue.shade700
                                  : Colors.orange.shade800,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Search bar (only shown after scan with results)
            if (_scannedTransactions.isNotEmpty) ...[
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value.trim()),
                decoration: InputDecoration(
                  hintText: 'Search transactions…',
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (filtered.isEmpty && _searchQuery.isNotEmpty)
              Card(
                elevation: 0,
                color: Colors.grey.shade50,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  child: Column(
                    children: [
                      Icon(Icons.search_off_rounded, size: 40, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      const Text(
                        'No Matching Transactions Found',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'No transactions match your search. Try a different amount, name, or date.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
                      ),
                    ],
                  ),
                ),
              )
            else if (_scannedTransactions.isEmpty)
              Card(
                elevation: 0,
                color: Colors.grey.shade50,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  child: Column(
                    children: [
                      Icon(Icons.search_off_rounded, size: 40, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      const Text(
                        'No Matching Transactions Found',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'No transaction SMS connecting with account suffix ****${widget.account.accountSuffix} were found in the selected time range.\n'
                        'Non-transaction messages and other accounts were strictly filtered out.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              // Grouped by Day
              ...grouped.entries.map((entry) {
                final dayLabel = entry.key;
                final dayTransactions = entry.value;
                final dayIncome = dayTransactions
                    .where((t) => t.direction == BankTransactionDirection.income)
                    .fold(0.0, (sum, t) => sum + t.amount);
                final dayExpense = dayTransactions
                    .where((t) => t.direction == BankTransactionDirection.expense)
                    .fold(0.0, (sum, t) => sum + t.amount);
                final dayNet = dayIncome - dayExpense;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Day header with label and count
                    Padding(
                      padding: const EdgeInsets.only(top: 14.0, bottom: 4.0, left: 4.0, right: 4.0),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              dayLabel,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          Text(
                            '(${dayTransactions.length})',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    // Per-day income / expense / net mini summary
                    Container(
                      margin: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _miniStat('In', '+${NumberFormat('#,##0').format(dayIncome)}', Colors.green),
                          Container(width: 1, height: 20, color: Colors.grey.shade300),
                          _miniStat('Out', '-${NumberFormat('#,##0').format(dayExpense)}', Colors.redAccent),
                          Container(width: 1, height: 20, color: Colors.grey.shade300),
                          _miniStat(
                            'Net',
                            '${dayNet >= 0 ? '+' : ''}${NumberFormat('#,##0').format(dayNet)}',
                            dayNet >= 0 ? Colors.blue.shade700 : Colors.orange.shade800,
                          ),
                        ],
                      ),
                    ),

                    ...dayTransactions.map((tx) {
                      final isIncome = tx.direction == BankTransactionDirection.income;
                      final color = isIncome ? Colors.green : Colors.redAccent;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          isIncome
                                              ? Icons.arrow_downward_rounded
                                              : Icons.arrow_upward_rounded,
                                          color: color,
                                          size: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        isIncome ? 'Money Received' : 'Money Sent',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: color,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${isIncome ? '+' : '-'}${NumberFormat("#,##0.00").format(tx.amount)} ${tx.currency}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: color,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 16),

                              // Counterparty Box
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  children: [
                                    if (isIncome) ...[
                                      _buildRow(
                                        'From (Sender)',
                                        tx.senderName ?? (tx.senderOrCounterparty ?? 'Not provided by bank SMS'),
                                        isHighlight: tx.senderName != null || tx.senderOrCounterparty != null,
                                      ),
                                      _buildRow(
                                        'To (Your Account)',
                                        '${widget.account.accountDisplayName} (****${widget.account.accountSuffix}) [${widget.account.currency}]',
                                        isHighlight: true,
                                      ),
                                      _buildRow('Source Bank', tx.sourceBank ?? tx.bankName),
                                      _buildRow('Destination Bank', tx.destinationBank ?? tx.bankName),
                                    ] else ...[
                                      _buildRow(
                                        'From (Your Account)',
                                        '${widget.account.accountDisplayName} (****${widget.account.accountSuffix}) [${widget.account.currency}]',
                                        isHighlight: true,
                                      ),
                                      _buildRow(
                                        'To (Recipient)',
                                        tx.receiverName ?? (tx.senderOrCounterparty ?? 'Not provided by bank SMS'),
                                        isHighlight: tx.receiverName != null || tx.senderOrCounterparty != null,
                                      ),
                                      _buildRow('Source Bank', tx.sourceBank ?? tx.bankName),
                                      _buildRow('Destination Bank', tx.destinationBank ?? 'Not provided by bank SMS'),
                                    ],
                                    if (tx.transactionReference != null)
                                      _buildRow('Reference', tx.transactionReference!),
                                    if (tx.availableBalance != null)
                                      _buildRow('Balance After Txn', '${NumberFormat("#,##0.00").format(tx.availableBalance)} ${tx.currency}'),
                                    if (tx.fee != null && tx.fee! > 0)
                                      _buildRow('Fee', '${NumberFormat("#,##0.00").format(tx.fee)} ${tx.currency}'),
                                    _buildRow('Time', DateFormat('HH:mm').format(tx.transactionDate)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              }),

              const SizedBox(height: 16),

              // Bottom Button to Review & Confirm
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.checklist_rounded),
                label: const Text(
                  'Open Detected Transactions to Review & Confirm',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                onPressed: () => context.push('/bank-sms-sync/review'),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }

  Widget _buildRow(String label, String value, {bool isHighlight = false}) {
    final isNotProvided = value == 'Not provided by bank SMS';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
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
      ),
    );
  }
}
