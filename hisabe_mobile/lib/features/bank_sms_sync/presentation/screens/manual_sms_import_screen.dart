import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:hisabe_mobile/app/theme/app_colors.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/presentation/providers/bank_sms_sync_providers.dart';

class ManualSmsImportScreen extends ConsumerStatefulWidget {
  const ManualSmsImportScreen({super.key});

  @override
  ConsumerState<ManualSmsImportScreen> createState() =>
      _ManualSmsImportScreenState();
}

class _ManualSmsImportScreenState extends ConsumerState<ManualSmsImportScreen> {
  final _smsTextController = TextEditingController();
  String _selectedSender = 'AUTO';
  ParsedBankTransaction? _parseResult;

  final List<Map<String, String>> _senders = [
    {'id': 'AUTO', 'label': '✨ Auto-Detect Bank / Wallet (Recommended)'},
    {'id': 'CBE', 'label': 'Commercial Bank of Ethiopia (CBE)'},
    {'id': 'CBEBIRR', 'label': 'CBE Birr'},
    {'id': '127', 'label': 'Telebirr (Ethio Telecom)'},
    {'id': 'MPESA', 'label': 'M-PESA Safaricom'},
    {'id': 'RAMMIS', 'label': 'Rammis Bank (Remiss)'},
    {'id': 'BOA', 'label': 'Bank of Abyssinia (BOA)'},
    {'id': 'DASHEN', 'label': 'Dashen Bank / Amole'},
    {'id': 'AWASH', 'label': 'Awash Bank'},
    {'id': 'COOP', 'label': 'Cooperative Bank of Oromia (Coopbank)'},
    {'id': 'OROMIA', 'label': 'Oromia Bank'},
    {'id': 'WEGAGEN', 'label': 'Wegagen Bank'},
    {'id': 'HIBRET', 'label': 'United Bank S.C. (Hibret)'},
    {'id': 'NIB', 'label': 'Nib International Bank'},
    {'id': 'ZEMEN', 'label': 'Zemen Bank'},
    {'id': 'ENAT', 'label': 'Enat Bank'},
    {'id': 'BERHAN', 'label': 'Berhan Bank'},
    {'id': 'BUNNA', 'label': 'Bunna Bank'},
    {'id': 'SIINQEE', 'label': 'Siinqee Bank'},
    {'id': 'AMHARA', 'label': 'Amhara Bank'},
    {'id': 'HIJRA', 'label': 'Hijra Bank'},
    {'id': 'ZAMZAM', 'label': 'ZamZam Bank'},
    {'id': 'TSEDAY', 'label': 'Tsedey Bank'},
    {'id': 'GADA', 'label': 'Gadaa Bank'},
    {'id': 'ABAY', 'label': 'Abay Bank'},
    {'id': 'ADDIS', 'label': 'Addis International Bank'},
    {'id': 'LION', 'label': 'Anbessa Bank (Lion International)'},
    {'id': 'GLOBAL', 'label': 'Global Bank Ethiopia'},
    {'id': 'AHADU', 'label': 'Ahadu Bank'},
    {'id': 'SHABELLE', 'label': 'Shabelle Bank'},
    {'id': 'TSEHAY', 'label': 'Tsehay Bank'},
    {'id': 'SIDAMA', 'label': 'Sidama Bank'},
  ];

  @override
  void dispose() {
    _smsTextController.dispose();
    super.dispose();
  }

  Future<void> _parseSms() async {
    final text = _smsTextController.text.trim();
    if (text.isEmpty) return;

    final notifier = ref.read(bankSmsSyncNotifierProvider.notifier);
    final result = await notifier.importSms(
      senderId: _selectedSender == 'AUTO' ? '' : _selectedSender,
      message: text,
      timestamp: DateTime.now(),
    );

    if (!mounted) return;
    setState(() {
      _parseResult = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manual SMS Import'), elevation: 0),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Text(
            'Test or Import Bank SMS',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Paste an authentic bank SMS to test detection and review without requiring automatic Android SMS permissions.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),

          // Sender Selector
          const Text(
            'Sender / Provider ID',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _selectedSender,
            isExpanded: true,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
            items: _senders.map((s) {
              return DropdownMenuItem<String>(
                value: s['id'],
                child: Text(
                  s['label']!,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedSender = val);
            },
          ),

          const SizedBox(height: 16),

          // Raw SMS text input
          const Text(
            'Raw SMS Message Text',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _smsTextController,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'Paste SMS message here (e.g., Dear Customer, your Account has been Credited with ETB...)',
              hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),

          const SizedBox(height: 16),

          // Parse Button
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.flash_on_rounded),
              label: const Text('Analyze & Parse SMS'),
              onPressed: _parseSms,
            ),
          ),

          const SizedBox(height: 24),

          // Parsed Result Card
          if (_parseResult != null) _buildResultCard(_parseResult!),
        ],
      ),
    );
  }

  Widget _buildResultCard(ParsedBankTransaction result) {
    final statusColor = result.parsingStatus == ParsingStatus.parsed
        ? Colors.green
        : (result.parsingStatus.shouldIgnore ? Colors.orange : Colors.red);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Detection Result',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    result.parsingStatus.name.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),

            if (result.parsingStatus == ParsingStatus.parsed) ...[
              // Counterparty Details Box
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    if (result.direction ==
                        BankTransactionDirection.income) ...[
                      _buildRow(
                        'From (Sender)',
                        result.senderName ?? 'Not provided by bank SMS',
                        isHighlight: result.senderName != null,
                      ),
                      _buildRow(
                        'To (Your Account)',
                        result.matchedAccountName != null
                            ? '${result.matchedAccountName} (${result.matchedAccountMasked ?? "****${result.accountSuffix ?? ''}"})'
                            : (result.accountSuffix != null
                                  ? 'Account ****${result.accountSuffix}'
                                  : 'Not provided by bank SMS'),
                        isHighlight: true,
                      ),
                      if (result.sourceBank != null)
                        _buildRow('Source Bank', result.sourceBank!),
                    ] else ...[
                      _buildRow(
                        'From (Your Account)',
                        result.matchedAccountName != null
                            ? '${result.matchedAccountName} (${result.matchedAccountMasked ?? "****${result.accountSuffix ?? ''}"})'
                            : (result.accountSuffix != null
                                  ? 'Account ****${result.accountSuffix}'
                                  : 'Not provided by bank SMS'),
                        isHighlight: true,
                      ),
                      _buildRow(
                        'To (Recipient)',
                        result.receiverName ??
                            (result.senderOrCounterparty ??
                                'Not provided by bank SMS'),
                        isHighlight:
                            result.receiverName != null ||
                            result.senderOrCounterparty != null,
                      ),
                      _buildRow(
                        'Destination Bank',
                        result.destinationBank ?? 'Not provided by bank SMS',
                      ),
                    ],
                  ],
                ),
              ),

              _buildRow(
                'Bank Provider',
                '${result.bankName} (${result.bankCode})',
              ),
              _buildRow('Direction', result.direction.name.toUpperCase()),
              _buildRow(
                'Amount',
                '${NumberFormat("#,##0.00").format(result.amount)} ${result.currency}',
              ),
              if (result.transactionReference != null)
                _buildRow('Reference', result.transactionReference!),
              _buildRow(
                'Date',
                DateFormat('yyyy-MM-dd HH:mm').format(result.transactionDate),
              ),
              if (result.availableBalance != null)
                _buildRow(
                  'Available Balance',
                  '${NumberFormat("#,##0.00").format(result.availableBalance)} ETB',
                ),
              if (result.fee != null)
                _buildRow(
                  'Fee',
                  '${NumberFormat("#,##0.00").format(result.fee)} ETB',
                ),
              _buildRow(
                'Confidence',
                '${(result.confidenceScore * 100).toInt()}%',
              ),
              if (result.isDuplicateCandidate) ...[
                const SizedBox(height: 8),
                Text(
                  'Duplicate Warning: ${result.failureReason}',
                  style: const TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ] else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        result.failureReason ?? 'Message could not be recognized as a valid transaction.',
                        style: TextStyle(
                          color: Colors.red.shade800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isHighlight = false}) {
    final isNotProvided = value == 'Not provided by bank SMS';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isHighlight ? FontWeight.bold : FontWeight.w600,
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
