import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import 'package:hisabe_mobile/app/theme/app_colors.dart';
import 'package:hisabe_mobile/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/registered_bank_account.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/presentation/providers/bank_sms_sync_providers.dart';

class RegisteredBankAccountsScreen extends ConsumerStatefulWidget {
  final String? initialBankCodeToAdd;

  const RegisteredBankAccountsScreen({super.key, this.initialBankCodeToAdd});

  @override
  ConsumerState<RegisteredBankAccountsScreen> createState() =>
      _RegisteredBankAccountsScreenState();
}

class _RegisteredBankAccountsScreenState
    extends ConsumerState<RegisteredBankAccountsScreen> {
  @override
  void initState() {
    super.initState();
    final code = widget.initialBankCodeToAdd;
    if (code != null && code.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showAddAccountSheet(context, initialBankCode: code);
        }
      });
    }
  }

  void _showAddAccountSheet(BuildContext context, {String? initialBankCode}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _AddAccountBottomSheet(initialBankCode: initialBankCode),
    );
  }

  @override
  Widget build(BuildContext context) {
    final syncState = ref.watch(bankSmsSyncNotifierProvider);
    final notifier = ref.read(bankSmsSyncNotifierProvider.notifier);
    final accounts = syncState.registeredAccounts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registered Bank Accounts'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Register Bank Account',
            onPressed: () => _showAddAccountSheet(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Privacy Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_outlined, color: Colors.blue, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Strict Bank Account Matching',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blue),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'HISABE only monitors SMS matching your explicitly registered accounts below. '
                        'Unmatched or unrelated SMS messages are never processed or saved.',
                        style: TextStyle(fontSize: 12, height: 1.35, color: Colors.black87),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Registered Accounts (${accounts.length})',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              TextButton.icon(
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Account', style: TextStyle(fontSize: 13)),
                onPressed: () => _showAddAccountSheet(context),
              ),
            ],
          ),

          const SizedBox(height: 8),

          if (accounts.isEmpty)
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
              color: Colors.grey.shade50,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                child: Column(
                  children: [
                    Icon(Icons.account_balance_rounded, size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    const Text(
                      'No Bank Accounts Registered Yet',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Register your CBE, Telebirr, or other bank account so HISABE knows which notifications belong to you.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Register First Account'),
                      onPressed: () => _showAddAccountSheet(context),
                    ),
                  ],
                ),
              ),
            )
          else
            ...accounts.map((acc) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: acc.isMonitoringEnabled
                        ? AppColors.primary.withValues(alpha: 0.3)
                        : Colors.grey.shade300,
                  ),
                ),
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              acc.bankCode,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            decoration: BoxDecoration(
                              color: acc.currency == 'USD'
                                  ? Colors.green.withValues(alpha: 0.15)
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              acc.currency,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: acc.currency == 'USD'
                                    ? Colors.green.shade800
                                    : Colors.black87,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              acc.accountDisplayName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ),
                          Switch(
                            value: acc.isMonitoringEnabled,
                            activeThumbColor: AppColors.primary,
                            onChanged: (val) {
                              notifier.toggleAccountMonitoring(acc.id, val);
                            },
                          ),
                        ],
                      ),
                      const Divider(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Account Number', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                const SizedBox(height: 2),
                                Text(
                                  acc.maskedAccountNumber,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Linked HISABE Account', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                const SizedBox(height: 2),
                                Text(
                                  acc.hisabeAccountName,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                            tooltip: 'Delete Account',
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: const Text('Delete Registered Account?'),
                                  content: Text('Stop monitoring SMS for ${acc.accountDisplayName}?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
                                    TextButton(
                                      onPressed: () {
                                        notifier.deleteRegisteredAccount(acc.id);
                                        Navigator.pop(c);
                                      },
                                      child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 38,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: BorderSide(color: AppColors.primary.withValues(alpha: 0.5)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.radar_rounded, size: 18),
                          label: Text(
                            'Scan SMS for ${acc.accountDisplayName} (30d - 10y)',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () {
                            context.push('/bank-sms-sync/scan-account', extra: acc);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 16),

          // How Sync Works Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.check_circle_outline, color: Colors.green, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'How Message Sync Works',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.green),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  '1. When your bank sends you a transaction SMS, HISABE detects it automatically in the background.\n'
                  '2. The message is matched strictly against your registered account numbers above.\n'
                  '3. Detected transactions appear in your Review list ready for confirmation.',
                  style: TextStyle(fontSize: 12, height: 1.45, color: Colors.black87),
                ),
              ],
            ),
          ),

          if (accounts.isNotEmpty && syncState.detectedTransactions.isNotEmpty) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.mark_email_read_rounded),
              label: Text(
                'Review Detected Transactions (${syncState.detectedTransactions.length})',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              onPressed: () => context.push('/bank-sms-sync/review'),
            ),
          ],

          const SizedBox(height: 8),

          // Shortcut to Test / Manual Import
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppColors.primary.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.paste_rounded, color: AppColors.primary),
            label: const Text(
              'Test SMS Detection with Paste',
              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
            onPressed: () => context.push('/bank-sms-sync/import'),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _AddAccountBottomSheet extends ConsumerStatefulWidget {
  final String? initialBankCode;

  const _AddAccountBottomSheet({this.initialBankCode});

  @override
  ConsumerState<_AddAccountBottomSheet> createState() => _AddAccountBottomSheetState();
}

class _AddAccountBottomSheetState extends ConsumerState<_AddAccountBottomSheet> {
  final _nameController = TextEditingController();
  final _accountController = TextEditingController();
  String _selectedBankCode = 'CBE';
  String _selectedCurrency = 'ETB';
  String? _selectedHisabeAccountId;
  String? _selectedHisabeAccountName;
  String? _accountError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialBankCode?.trim().toUpperCase();
    if (initial != null && initial.isNotEmpty) {
      final match = _supportedBanks.where((b) => b['code'] == initial).firstOrNull;
      if (match != null) {
        _selectedBankCode = match['code']!;
      }
    }
  }

  static const _supportedCurrencies = ['ETB', 'USD', 'EUR', 'GBP'];

  static const _supportedBanks = [
    {'code': 'CBE', 'name': 'Commercial Bank of Ethiopia', 'short': 'CBE'},
    {'code': 'CBEBIRR', 'name': 'CBE Birr Mobile Money', 'short': 'CBE Birr'},
    {'code': 'MPESA', 'name': 'M-PESA Safaricom', 'short': 'M-Pesa'},
    {'code': 'RAMMIS', 'name': 'Rammis Bank (Remiss)', 'short': 'Remiss'},
    {'code': 'TELEBIRR', 'name': 'Telebirr Mobile Money', 'short': 'Telebirr'},
    {'code': 'BOA', 'name': 'Bank of Abyssinia', 'short': 'Abyssinia'},
    {'code': 'DASHEN', 'name': 'Dashen Bank (Amole)', 'short': 'Dashen'},
    {'code': 'AWASH', 'name': 'Awash Bank', 'short': 'Awash'},
    {'code': 'OROMIA', 'name': 'Bank of Oromia / Coopbank', 'short': 'Oromia'},
    {'code': 'WEGAGEN', 'name': 'Wegagen Bank', 'short': 'Wegagen'},
    {'code': 'HIBRET', 'name': 'Hibret Bank', 'short': 'Hibret'},
    {'code': 'NIB', 'name': 'Nib International Bank', 'short': 'Nib'},
    {'code': 'ZEMEN', 'name': 'Zemen Bank', 'short': 'Zemen'},
    {'code': 'BERHAN', 'name': 'Berhan Bank', 'short': 'Berhan'},
    {'code': 'SIINQEE', 'name': 'Siinqee Bank', 'short': 'Siinqee'},
    {'code': 'ENAT', 'name': 'Enat Bank', 'short': 'Enat'},
    {'code': 'BUNNA', 'name': 'Bunna Bank', 'short': 'Bunna'},
    {'code': 'TSEDAY', 'name': 'Tseday Bank', 'short': 'Tseday'},
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _accountController.dispose();
    super.dispose();
  }

  Future<void> _saveAccount() async {
    final rawAccount = _accountController.text.trim();

    if (rawAccount.isEmpty) {
      setState(() {
        _accountError = 'Please enter your account number or last 4 digits';
      });
      return;
    }

    final cleanAcct = rawAccount.replaceAll(RegExp(r'\s+'), '');
    // Bank account pattern validation: prevent cross-bank account entry mistakes
    if (_selectedBankCode == 'CBE') {
      if (cleanAcct.length > 4 && !cleanAcct.startsWith('1000')) {
        setState(() {
          _accountError = 'CBE account numbers must start with 1000 (13 digits), or enter only your last 4 digits.';
        });
        return;
      }
    } else if (_selectedBankCode == 'DASHEN') {
      if (cleanAcct.startsWith('1000') && cleanAcct.length >= 10) {
        setState(() {
          _accountError = 'Account numbers starting with 1000 belong to CBE, not Dashen Bank.';
        });
        return;
      }
    } else if (_selectedBankCode == 'TELEBIRR') {
      if (cleanAcct.length > 4 && !cleanAcct.startsWith('09') && !cleanAcct.startsWith('07') && !cleanAcct.startsWith('251')) {
        setState(() {
          _accountError = 'Telebirr numbers start with 09... or 07..., or enter the last 4 digits.';
        });
        return;
      }
    }

    setState(() {
      _accountError = null;
      _isSaving = true;
    });

    try {
      final bank = _supportedBanks.firstWhere((b) => b['code'] == _selectedBankCode);
      final name = _nameController.text.trim();
      final displayName = name.isNotEmpty
          ? name
          : '${bank['short']} (${rawAccount.length > 4 ? rawAccount.substring(rawAccount.length - 4) : rawAccount})';

      final newAccount = RegisteredBankAccount.create(
        id: const Uuid().v4(),
        bankCode: _selectedBankCode,
        bankName: bank['name']!,
        accountDisplayName: displayName,
        rawAccountInput: rawAccount,
        currency: _selectedCurrency,
        hisabeAccountId: _selectedHisabeAccountId ?? 'default_account',
        hisabeAccountName: _selectedHisabeAccountName ?? 'Default Account',
        isMonitoringEnabled: true,
      );

      await ref.read(bankSmsSyncNotifierProvider.notifier).addRegisteredAccount(newAccount);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registered ${newAccount.accountDisplayName} for SMS monitoring!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save account: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(userAccountsProvider);

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Register Bank Account',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 1. Bank Provider
              const Text('1. Bank / Provider', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedBankCode,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: _supportedBanks.map((b) {
                  return DropdownMenuItem<String>(
                    value: b['code'],
                    child: Text('${b['name']} (${b['short']})', style: const TextStyle(fontSize: 13)),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedBankCode = val);
                },
              ),

              const SizedBox(height: 14),

              // 2. Account Currency
              const Text('2. Account Currency', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: _supportedCurrencies.map((c) {
                  return ButtonSegment<String>(
                    value: c,
                    label: Text(c, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  );
                }).toList(),
                selected: {_selectedCurrency},
                onSelectionChanged: (newSet) {
                  setState(() => _selectedCurrency = newSet.first);
                },
              ),

              const SizedBox(height: 14),

              // 3. Account Nickname (Optional)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('3. Account Nickname', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Text('Optional', style: TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  hintText: 'e.g. My Salary Account or Main Wallet',
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
              ),

              const SizedBox(height: 14),

              // 4. Account Number / Masked Identifier (Required)
              const Text('4. Account Number or Last 4 Digits', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: _accountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'e.g. 1000123456789 or 6789 (for matching)',
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
                  errorText: _accountError,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  prefixIcon: const Icon(Icons.credit_card_rounded),
                ),
                onChanged: (_) {
                  if (_accountError != null) setState(() => _accountError = null);
                },
              ),

              const SizedBox(height: 14),

              // 5. Linked HISABE Account
              const Text('5. Link to HISABE Account', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              accountsAsync.when(
                data: (accounts) {
                  if (accounts.isEmpty) {
                    _selectedHisabeAccountId ??= 'default_account';
                    _selectedHisabeAccountName ??= 'Default Account';
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.link_rounded, size: 18, color: Colors.grey),
                          SizedBox(width: 8),
                          Text('Default Account (Auto-linked)', style: TextStyle(fontSize: 13, color: Colors.black87)),
                        ],
                      ),
                    );
                  }
                  _selectedHisabeAccountId ??= accounts.first.id;
                  _selectedHisabeAccountName ??= accounts.first.name;

                  return DropdownButtonFormField<String>(
                    initialValue: _selectedHisabeAccountId,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: accounts.map((acct) {
                      return DropdownMenuItem<String>(
                        value: acct.id,
                        child: Text(acct.name, style: const TextStyle(fontSize: 13)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        final matching = accounts.firstWhere((a) => a.id == val);
                        setState(() {
                          _selectedHisabeAccountId = val;
                          _selectedHisabeAccountName = matching.name;
                        });
                      }
                    },
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (err, _) {
                  _selectedHisabeAccountId ??= 'default_account';
                  _selectedHisabeAccountName ??= 'Default Account';
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.link_rounded, size: 18, color: Colors.grey),
                        SizedBox(width: 8),
                        Text('Default Account (Offline Mode)', style: TextStyle(fontSize: 13, color: Colors.black87)),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_rounded),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save & Enable Monitoring',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  onPressed: _isSaving ? null : _saveAccount,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
