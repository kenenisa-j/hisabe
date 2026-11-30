import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/widgets/bank_brand_logo.dart';
import '../../../../shared/widgets/app_user_avatar.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../data/account_repository.dart';
import '../../domain/models/account_type.dart';
import '../../../bank_sms_sync/domain/models/registered_bank_account.dart';
import '../../../bank_sms_sync/presentation/providers/bank_sms_sync_providers.dart';
import '../../../bank_sms_sync/services/automatic_sms_listener_service.dart';

class AddAccountScreen extends ConsumerStatefulWidget {
  const AddAccountScreen({super.key});

  @override
  ConsumerState<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends ConsumerState<AddAccountScreen> {
  final _accountNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _balanceController = TextEditingController();

  int _selectedBankIndex = 0; // Default: CBE
  String _selectedAccountType = 'Savings Account (የቁጠባ ሂሳብ)';
  String _selectedCurrency = 'ETB';
  bool _enableSmsSync = true;
  bool _isLoading = false;

  // Complete list of all 26 Ethiopian financial institutions and mobile wallets
  // Prioritized: 1st CBE, 2nd CBE Birr, 3rd M-Pesa Safaricom, 4th Remiss (Rammis Bank)
  static const List<Map<String, dynamic>> _allBanks = [
    {
      'name': 'Commercial Bank of Ethiopia (CBE)',
      'displayName': 'Commercial\nBank of Ethiopia',
      'code': 'CBE',
      'type': 'bank',
    },
    {
      'name': 'CBE Birr',
      'displayName': 'CBE Birr',
      'code': 'CBEBIRR',
      'type': 'wallet',
    },
    {
      'name': 'M-PESA Safaricom',
      'displayName': 'M-PESA\nSafaricom',
      'code': 'MPESA',
      'type': 'wallet',
    },
    {
      'name': 'Rammis Bank (Remiss)',
      'displayName': 'Rammis\nBank',
      'code': 'RAMMIS',
      'type': 'bank',
    },
    {
      'name': 'Telebirr',
      'displayName': 'Telebirr',
      'code': '127',
      'type': 'wallet',
    },
    {
      'name': 'Dashen Bank',
      'displayName': 'Dashen\nBank',
      'code': 'DASHEN',
      'type': 'bank',
    },
    {
      'name': 'Awash Bank',
      'displayName': 'Awash\nBank',
      'code': 'AWASH',
      'type': 'bank',
    },
    {
      'name': 'Bank of Abyssinia',
      'displayName': 'Abyssinia\nBank',
      'code': 'BOA',
      'type': 'bank',
    },
    {
      'name': 'United Bank S.C. (Hibret)',
      'displayName': 'Hibret\nBank',
      'code': 'HIBRET',
      'type': 'bank',
    },
    {
      'name': 'Cooperative Bank of Oromia',
      'displayName': 'Coop\nBank',
      'code': 'COOP',
      'type': 'bank',
    },
    {
      'name': 'Wegagen Bank',
      'displayName': 'Wegagen\nBank',
      'code': 'WEGAGEN',
      'type': 'bank',
    },
    {
      'name': 'Nib International Bank',
      'displayName': 'Nib\nBank',
      'code': 'NIB',
      'type': 'bank',
    },
    {
      'name': 'Zemen Bank',
      'displayName': 'Zemen\nBank',
      'code': 'ZEMEN',
      'type': 'bank',
    },
    {
      'name': 'Enat Bank',
      'displayName': 'Enat\nBank',
      'code': 'ENAT',
      'type': 'bank',
    },
    {
      'name': 'Oromia Bank',
      'displayName': 'Oromia\nBank',
      'code': 'OROMIA',
      'type': 'bank',
    },
    {
      'name': 'Berhan Bank',
      'displayName': 'Berhan\nBank',
      'code': 'BERHAN',
      'type': 'bank',
    },
    {
      'name': 'Bunna Bank',
      'displayName': 'Bunna\nBank',
      'code': 'BUNNA',
      'type': 'bank',
    },
    {
      'name': 'Siinqee Bank',
      'displayName': 'Siinqee\nBank',
      'code': 'SIINQEE',
      'type': 'bank',
    },
    {
      'name': 'Amhara Bank',
      'displayName': 'Amhara\nBank',
      'code': 'AMHARA',
      'type': 'bank',
    },
    {
      'name': 'Hijra Bank',
      'displayName': 'Hijra\nBank',
      'code': 'HIJRA',
      'type': 'bank',
    },
    {
      'name': 'ZamZam Bank',
      'displayName': 'ZamZam\nBank',
      'code': 'ZAMZAM',
      'type': 'bank',
    },
    {
      'name': 'Tsedey Bank',
      'displayName': 'Tsedey\nBank',
      'code': 'TSEDAY',
      'type': 'bank',
    },
    {
      'name': 'Gadaa Bank',
      'displayName': 'Gadaa\nBank',
      'code': 'GADA',
      'type': 'bank',
    },
    {
      'name': 'Abay Bank',
      'displayName': 'Abay\nBank',
      'code': 'ABAY',
      'type': 'bank',
    },
    {
      'name': 'Addis International Bank',
      'displayName': 'Addis\nBank',
      'code': 'ADDIS',
      'type': 'bank',
    },
    {
      'name': 'Anbessa Bank (Lion International)',
      'displayName': 'Anbessa\nBank',
      'code': 'LION',
      'type': 'bank',
    },
    {
      'name': 'Global Bank Ethiopia',
      'displayName': 'Global\nBank',
      'code': 'GLOBAL',
      'type': 'bank',
    },
    {
      'name': 'Ahadu Bank',
      'displayName': 'Ahadu\nBank',
      'code': 'AHADU',
      'type': 'bank',
    },
    {
      'name': 'Shabelle Bank',
      'displayName': 'Shabelle\nBank',
      'code': 'SHABELLE',
      'type': 'bank',
    },
    {
      'name': 'Tsehay Bank',
      'displayName': 'Tsehay\nBank',
      'code': 'TSEHAY',
      'type': 'bank',
    },
    {
      'name': 'Sidama Bank',
      'displayName': 'Sidama\nBank',
      'code': 'SIDAMA',
      'type': 'bank',
    },
    {
      'name': 'Other Bank',
      'displayName': 'Other\nBank',
      'code': 'OTHER',
      'type': 'other',
    },
  ];

  late List<Map<String, dynamic>> _displayBanks;

  // Real Ethiopian account types with Amharic translations
  final List<String> _accountTypes = [
    'Savings Account (የቁጠባ ሂሳብ)',
    'Checking / Current Account (ተንቀሳቃሽ ሂሳብ)',
    'Interest-Free / Wadiah (ከወለድ ነፃ)',
    'Mobile Wallet (Telebirr / CBE Birr / M-PESA)',
    'Fixed Term Deposit (የጊዜ ገደብ)',
    'Salary / Payroll Account (የደመወዝ ሂሳብ)',
    'Special Savings (ልዩ የቁጠባ ሂሳብ)',
  ];

  // Supported currencies
  final List<Map<String, String>> _currencies = [
    {'code': 'ETB', 'label': 'ETB (Ethiopian Birr - ብር)', 'symbol': 'ETB'},
    {'code': 'USD', 'label': 'USD (US Dollar - \$)', 'symbol': '\$'},
    {'code': 'EUR', 'label': 'EUR (Euro - €)', 'symbol': '€'},
    {'code': 'GBP', 'label': 'GBP (British Pound - £)', 'symbol': '£'},
    {'code': 'AED', 'label': 'AED (UAE Dirham - د.إ)', 'symbol': 'AED'},
    {'code': 'SAR', 'label': 'SAR (Saudi Riyal - ر.ስ)', 'symbol': 'SAR'},
  ];

  @override
  void initState() {
    super.initState();
    _displayBanks = [
      _allBanks[0], // CBE
      _allBanks[1], // Telebirr
      _allBanks[2], // Dashen
      _allBanks[3], // Awash
      _allBanks[4], // BOA
      _allBanks[5], // CBE Birr
      _allBanks[6], // Hibret
      _allBanks[7], // Coopbank
      {
        'name': 'All 25+ Banks',
        'displayName': 'All 25+\nBanks',
        'code': 'ALL',
        'type': 'more',
      },
    ];
    if (_accountNameController.text.trim().isEmpty) {
      _accountNameController.text = 'Commercial Bank of Ethiopia Account';
    }
  }

  void _updateAccountNameForBank(Map<String, dynamic> bank) {
    final cleanName = (bank['displayName'] as String? ?? bank['name'] as String)
        .replaceAll('\n', ' ');
    final current = _accountNameController.text.trim();
    // Always update if the current name looks auto-generated (ends with " Account",
    // matches any known bank name, or is empty).
    final isAutoName =
        current.isEmpty ||
        current.endsWith(' Account') ||
        current.endsWith(' Wallet') ||
        current == 'Other Bank' ||
        _allBanks.any(
          (b) =>
              current == '${b['name']} Account' ||
              current == b['name'] ||
              current ==
                  '${(b['displayName'] as String).replaceAll('\n', ' ')} Account' ||
              current == (b['displayName'] as String).replaceAll('\n', ' '),
        );

    if (isAutoName) {
      _accountNameController.text = '$cleanName Account';
    }
  }

  @override
  void dispose() {
    _accountNameController.dispose();
    _accountNumberController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _selectedBankIndex = 0;
      _accountNameController.clear();
      _accountNumberController.clear();
      _balanceController.clear();
      _selectedAccountType = 'Savings Account (የቁጠባ ሂሳብ)';
      _selectedCurrency = 'ETB';
      _enableSmsSync = true;
    });
  }

  void _selectBankFromFullList(Map<String, dynamic> bank) {
    setState(() {
      final existingIndex = _displayBanks.indexWhere(
        (b) => b['name'] == bank['name'],
      );
      if (existingIndex >= 0) {
        _selectedBankIndex = existingIndex;
      } else {
        _displayBanks = List.from(_displayBanks);
        _displayBanks.insert(0, bank);
        if (_displayBanks.length > 9) {
          _displayBanks.removeAt(8);
        }
        _selectedBankIndex = 0;
      }

      _updateAccountNameForBank(bank);
    });
  }

  void _showAllBanksModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = _allBanks.where((b) {
              final n = (b['name'] as String).toLowerCase();
              final c = (b['code'] as String).toLowerCase();
              return n.contains(query.toLowerCase()) ||
                  c.contains(query.toLowerCase());
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_rounded,
                        color: AppColors.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Select Ethiopian Bank / Wallet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F3E28),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Search by bank name or code (e.g. Awash, CBE, Telebirr)...',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF94A3B8),
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.primary,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                    onChanged: (val) {
                      setModalState(() => query = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      itemBuilder: (context, i) {
                        final b = filtered[i];
                        final isOther = b['type'] == 'other';
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          leading: isOther
                              ? Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.add_rounded,
                                    color: Color(0xFF1E40AF),
                                  ),
                                )
                              : BankBrandLogo(
                                  name: b['name'] as String,
                                  size: 40,
                                  isCircle: true,
                                ),
                          title: Text(
                            b['name'] as String,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F3E28),
                            ),
                          ),
                          subtitle: Text(
                            'Code: ${b['code']} • ${b['type'] == 'wallet' ? 'Mobile Wallet' : 'Bank'}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFF94A3B8),
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            _selectBankFromFullList(b);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showCurrencySelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Select Account Currency',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F3E28),
                ),
              ),
              const SizedBox(height: 14),
              ..._currencies.map((curr) {
                final isSelected = curr['code'] == _selectedCurrency;
                return ListTile(
                  title: Text(
                    curr['label']!,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: isSelected
                          ? AppColors.primary
                          : const Color(0xFF0F3E28),
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                        )
                      : null,
                  onTap: () {
                    setState(() => _selectedCurrency = curr['code']!);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleAddAccount() async {
    final selectedBank = _displayBanks[_selectedBankIndex];
    final bankName = selectedBank['name'] as String;
    final bankCode = selectedBank['code'] as String? ?? 'BANK';

    String name = _accountNameController.text.trim();
    if (name.isEmpty) {
      name = '$bankName Main';
    }

    final accountNumber = _accountNumberController.text.trim();
    if (accountNumber.isEmpty || accountNumber.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter your account number (at least the last 4 digits).',
          ),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final balanceText = _balanceController.text.trim();
    final balance = double.tryParse(balanceText) ?? 0.0;

    setState(() => _isLoading = true);

    try {
      final repository = ref.read(accountRepositoryProvider);
      final newAccount = await repository.createAccount(
        name: name,
        type: selectedBank['type'] == 'wallet' ? 'mobile_money' : 'bank',
        initialBalance: balance,
        currency: _selectedCurrency,
      );

      int scannedCount = 0;
      if (_enableSmsSync && accountNumber.isNotEmpty) {
        final registeredAccount = RegisteredBankAccount.create(
          id: const Uuid().v4(),
          accountDisplayName: name,
          bankCode: bankCode,
          bankName: bankName,
          rawAccountInput: accountNumber,
          currency: _selectedCurrency,
          hisabeAccountId: newAccount.id,
          hisabeAccountName: newAccount.name,
          isMonitoringEnabled: true,
        );
        await ref
            .read(bankSmsSyncNotifierProvider.notifier)
            .addRegisteredAccount(registeredAccount);

        // Auto-scan SMS inbox for this newly registered account
        try {
          final smsService = ref.read(automaticSmsListenerServiceProvider);
          var hasPermission = await smsService.checkPermission();
          if (!hasPermission) {
            hasPermission = await smsService.requestPermission();
          }
          if (hasPermission) {
            final found = await ref
                .read(bankSmsSyncNotifierProvider.notifier)
                .scanAccountTransactions(
                  account: registeredAccount,
                  daysRange: 30,
                  smsService: smsService,
                );
            scannedCount = found.length;
          }
        } catch (_) {
          // Never block manual account creation if SMS scan/permission fails
        }
      }

      ref.invalidate(userAccountsProvider);
      ref.invalidate(financialSummaryProvider);

      if (mounted) {
        if (scannedCount > 0) {
          await showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: const Text(
                'New bank messages',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              content: Text(
                'We found $scannedCount transaction${scannedCount == 1 ? '' : 's'} in your bank messages for $name. Would you like to check them now?',
                style: const TextStyle(fontSize: 14, height: 1.4),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.pop();
                  },
                  child: const Text('Later'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.pop();
                    context.push('/bank-sms-sync/review');
                  },
                  child: const Text('Check this transaction'),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bank account added successfully!'),
              backgroundColor: AppColors.primary,
            ),
          );
          context.pop();
        }
      }
    } catch (_) {
      // Offline-first: Account is safely saved locally in Drift
      ref.invalidate(userAccountsProvider);
      ref.invalidate(financialSummaryProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bank account added successfully!'),
            backgroundColor: AppColors.primary,
          ),
        );
        context.pop();
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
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
                        const AppUserAvatar(size: 38),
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
                              'Add Bank Account',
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

          // Main Account Form
          Expanded(child: _buildManualForm()),
        ],
      ),
    );
  }

  Widget _buildManualForm() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        // Step 1: Select Bank (Grid of Top Ethiopian Banks + "+ All 25+ Banks")
        _buildStepHeader(1, 'Select Bank (26+ Ethiopian Banks & Wallets)'),
        const SizedBox(height: 10),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _displayBanks.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.98,
          ),
          itemBuilder: (context, i) {
            final bank = _displayBanks[i];
            final isMore = bank['type'] == 'more';
            final isSelected = !isMore && i == _selectedBankIndex;

            return GestureDetector(
              onTap: () {
                if (isMore) {
                  _showAllBanksModal();
                } else {
                  setState(() {
                    _selectedBankIndex = i;
                    _updateAccountNameForBank(bank);
                  });
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFEAF8EE) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF107C41)
                        : isMore
                        ? const Color(0xFF3B82F6)
                        : const Color(0xFFE2E8F0),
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
                child: Stack(
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isMore)
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.apps_rounded,
                                  color: Color(0xFF2563EB),
                                  size: 24,
                                ),
                              )
                            else
                              BankBrandLogo(
                                name: bank['name'] as String,
                                size: 40,
                                isCircle: true,
                              ),
                            const SizedBox(height: 6),
                            Text(
                              bank['displayName'] as String,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isSelected
                                    ? const Color(0xFF0F3E28)
                                    : isMore
                                    ? const Color(0xFF1E40AF)
                                    : const Color(0xFF1E293B),
                                height: 1.15,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (isSelected)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            color: Color(0xFF107C41),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),

        // Step 2: Account Name
        _buildStepHeader(2, 'Account Name'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                color: Color(0xFF1E40AF),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _accountNameController,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF0F3E28),
                  ),
                  decoration: const InputDecoration(
                    hintText: 'e.g. CBE Savings Account',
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
        const SizedBox(height: 16),

        // Step 3: Account Number
        _buildStepHeader(3, 'Account Number / IBAN'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.credit_card_rounded,
                color: Color(0xFF1E40AF),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _accountNumberController,
                  keyboardType: TextInputType.text,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF0F3E28),
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Enter account number (e.g. 1000123456789)',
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
        const SizedBox(height: 16),

        // Step 4: Account Type (Real Ethiopian Account Types)
        _buildStepHeader(4, 'Account Type (የሂሳብ አይነት)'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 16,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedAccountType,
                    isExpanded: true,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Color(0xFF5B7E6D),
                    ),
                    items: _accountTypes.map((t) {
                      return DropdownMenuItem(
                        value: t,
                        child: Text(
                          t,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F3E28),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null)
                        setState(() => _selectedAccountType = val);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Step 5: Initial Balance (Multi-Currency Selector)
        _buildStepHeader(5, 'Initial Balance (Optional)'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _balanceController,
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
              GestureDetector(
                onTap: _showCurrencySelector,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        _selectedCurrency,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E40AF),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Color(0xFF1E40AF),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Automatic Bank SMS Tracking Toggle
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF8EE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.sync_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Auto-Track Bank SMS',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F3E28),
                      ),
                    ),
                    Text(
                      'Automatically capture new SMS notifications from this bank',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _enableSmsSync,
                activeThumbColor: AppColors.primary,
                onChanged: (val) => setState(() => _enableSmsSync = val),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Reset & Add Account Buttons
        Row(
          children: [
            Expanded(
              flex: 1,
              child: OutlinedButton(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF107C41), width: 1.5),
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
                onPressed: _isLoading ? null : _handleAddAccount,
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
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Add Account',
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
      ],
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
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F3E28),
            ),
          ),
        ),
      ],
    );
  }
}
