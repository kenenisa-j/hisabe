import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_user_avatar.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/widgets/bank_brand_logo.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../domain/models/registered_bank_account.dart';
import '../../services/automatic_sms_listener_service.dart';
import '../providers/bank_sms_sync_providers.dart';

class BankSmsSyncScreen extends ConsumerStatefulWidget {
  const BankSmsSyncScreen({super.key});

  @override
  ConsumerState<BankSmsSyncScreen> createState() => _BankSmsSyncScreenState();
}

class _BankSmsSyncScreenState extends ConsumerState<BankSmsSyncScreen> {
  bool _hasSmsPermission = false;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    if (Platform.isAndroid) {
      final service = ref.read(automaticSmsListenerServiceProvider);
      final granted = await service.checkPermission();
      if (mounted) {
        setState(() => _hasSmsPermission = granted);
      }
    }
  }

  Future<void> _requestAutomaticPermission() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.security_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('SMS Detection', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HISABE detects incoming transaction notifications from verified Ethiopian banks (CBE, BOA, Dashen, Awash, Oromia, Telebirr) directly on your device.',
              style: TextStyle(fontSize: 14, height: 1.4),
            ),
            SizedBox(height: 12),
            Text(
              '• Personal SMS and non-bank messages are strictly ignored.\n'
              '• Verification OTPs and security codes are never stored.\n'
              '• All processing happens locally on your phone.',
              style: TextStyle(fontSize: 12, color: Colors.blueGrey, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              minimumSize: const Size(0, 40),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Allow & Enable'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final service = ref.read(automaticSmsListenerServiceProvider);
      final granted = await service.requestPermission();
      if (mounted) {
        setState(() => _hasSmsPermission = granted);
        if (granted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('SMS Detection is now active!'),
              backgroundColor: AppColors.primary,
            ),
          );
        }
      }
    }
  }

  Future<void> _triggerInboxScan() async {
    if (!_hasSmsPermission && Platform.isAndroid) {
      await _requestAutomaticPermission();
    }
    if (!_hasSmsPermission) return;

    final state = ref.read(bankSmsSyncNotifierProvider);
    final accounts = state.registeredAccounts;

    if (!mounted) return;

    if (accounts.isEmpty) {
      _showNoAccountsForScanSheet();
    } else {
      _showSelectAccountToScanSheet(accounts);
    }
  }

  void _showNoAccountsForScanSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: Color(0xFFD1FAE5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Select Your Bank Account First',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'To protect your personal privacy and ensure HISABE only scans your real bank messages without reading personal SMS, please register or select your bank account first.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 20),
                label: const Text(
                  'Register Bank Account',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/bank-sms-sync/accounts');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSelectAccountToScanSheet(List<RegisteredBankAccount> accounts) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Icon(Icons.filter_list_rounded, color: AppColors.primary, size: 22),
                SizedBox(width: 8),
                Text(
                  'Select Account to Scan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'HISABE will only scan SMS from this specific bank account to keep your data secure.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.45,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: accounts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final acc = accounts[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      leading: _BankEmblemCircle(
                        bankCode: acc.bankCode,
                        size: 40,
                      ),
                      title: Text(
                        acc.bankName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Account: ${acc.maskedAccountNumber} • ${acc.currency}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          minimumSize: const Size(0, 34),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _scanSingleAccount(acc);
                        },
                        child: const Text(
                          'Scan',
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: Text('Scan All (${accounts.length})'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _scanAllRegisteredAccounts();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 18, color: Colors.white),
                    label: const Text('Add Bank', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      // Navigate to registered accounts and open the add-account sheet
                      context.push('/bank-sms-sync/accounts');
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _scanSingleAccount(RegisteredBankAccount account) async {
    final notifier = ref.read(bankSmsSyncNotifierProvider.notifier);
    final service = ref.read(automaticSmsListenerServiceProvider);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Scanning SMS for ${account.bankName} (${account.maskedAccountNumber})...'),
        duration: const Duration(seconds: 2),
      ),
    );

    final txs = await notifier.scanAccountTransactions(
      account: account,
      daysRange: 30,
      smsService: service,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            txs.isNotEmpty
                ? 'Found ${txs.length} transactions for ${account.bankName}!'
                : 'No new transactions found for ${account.bankName}.',
          ),
          backgroundColor: AppColors.primary,
          action: txs.isNotEmpty
              ? SnackBarAction(
                  label: 'Review',
                  textColor: Colors.white,
                  onPressed: () => context.push('/bank-sms-sync/review'),
                )
              : null,
        ),
      );
    }
  }

  Future<void> _scanAllRegisteredAccounts() async {
    final notifier = ref.read(bankSmsSyncNotifierProvider.notifier);
    final service = ref.read(automaticSmsListenerServiceProvider);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Scanning SMS for all your registered bank accounts...'),
        duration: Duration(seconds: 2),
      ),
    );

    final count = await notifier.scanRegisteredAccountsOnly(
      daysRange: 30,
      smsService: service,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count > 0
                ? 'Found $count bank transactions across your registered accounts!'
                : 'No new transactions found in your registered accounts.',
          ),
          backgroundColor: AppColors.primary,
          action: count > 0
              ? SnackBarAction(
                  label: 'Review',
                  textColor: Colors.white,
                  onPressed: () => context.push('/bank-sms-sync/review'),
                )
              : null,
        ),
      );
    }
  }

  void _showBankDetailSheet(BuildContext context, EthiopianBankData bank) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _BankEmblemCircle(bank: bank, bankCode: bank.code, size: 48),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bank.fullName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'SMS Parsing Supported',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF16A34A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Sender Names / Codes',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      Text(
                        bank.shortCodes,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Supported Currencies',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      Text(
                        'ETB, USD',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.document_scanner_rounded, size: 18),
                    label: const Text('Scan Inbox for Bank'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      // Only scan if the user has registered this bank account
                      final syncState = ref.read(bankSmsSyncNotifierProvider);
                      final registered = syncState.registeredAccounts
                          .where((a) =>
                              a.bankCode.toUpperCase() ==
                              bank.code.toUpperCase())
                          .toList();
                      if (registered.isEmpty) {
                        // Show prompt: register first
                        showDialog(
                          context: context,
                          builder: (dctx) => AlertDialog(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            title: Row(children: [
                              Icon(Icons.account_balance_rounded,
                                  color: AppColors.primary),
                              const SizedBox(width: 8),
                              const Flexible(
                                  child: Text('Register Account First')),
                            ]),
                            content: Text(
                              'You haven\'t registered a ${bank.fullName} account yet.\n\n'
                              'HISABE only scans SMS for your registered bank accounts to protect your privacy. '
                              'Please register your ${bank.displayName} account first.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dctx),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    minimumSize: const Size(0, 40),
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                onPressed: () {
                                  Navigator.pop(dctx);
                                  context.push('/bank-sms-sync/accounts?addBank=${Uri.encodeComponent(bank.code)}');
                                },
                                child: const Text('Register Account',
                                    style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          ),
                        );
                      } else if (registered.length == 1) {
                        _scanSingleAccount(registered.first);
                      } else {
                        _showSelectAccountToScanSheet(registered);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 18, color: Colors.white),
                    label: const Text('Register Account', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push('/bank-sms-sync/accounts?addBank=${Uri.encodeComponent(bank.code)}');
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAllBanksSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'All Supported Ethiopian Banks',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'HISABE automatically detects & parses SMS from all 21 financial institutions below.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: kAllEthiopianBanks.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 56),
                  itemBuilder: (context, idx) {
                    final b = kAllEthiopianBanks[idx];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      leading: _BankEmblemCircle(bank: b, bankCode: b.code, size: 40),
                      title: Text(
                        b.fullName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Shortcode: ${b.shortCodes}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                      onTap: () {
                        Navigator.pop(ctx);
                        _showBankDetailSheet(context, b);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPrivacyDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Privacy Guarantee', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          '• HISABE operates offline-first.\n'
          '• We only read SMS from recognized bank senders.\n'
          '• Your raw messages are never uploaded to any remote server.\n'
          '• Personal chats, OTPs, and verification codes are completely ignored.',
          style: TextStyle(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bankSmsSyncNotifierProvider);
    final notifications = ref.watch(notificationsProvider).valueOrNull ?? [];
    final unreadCount = notifications.where((n) => !n.isRead).length;
    final hasRegisteredAccounts = state.registeredAccounts.isNotEmpty;
    final detectedCount = hasRegisteredAccounts ? state.detectedTransactions.length : 0;

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ── Brand Curved Top Header ───────────────────────────────────────
          _TopHeader(
            unreadCount: unreadCount,
            onBellTap: () => context.push('/notifications'),
          ),

          // ── Subheader Card: Bank SMS ──────────────────────────────────────
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Icon(
                          Icons.account_balance_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                        CircleAvatar(
                          radius: 6,
                          backgroundColor: Color(0xFF0D5C3A),
                          child: Icon(Icons.sms_rounded, size: 7, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bank SMS',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'Import your bank transactions from SMS messages',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Scrollable Body ───────────────────────────────────────────────
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => ref.invalidate(bankSmsSyncNotifierProvider),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  // ── Pending Review Alert (if any) ─────────────────────────
                  if (detectedCount > 0) ...[
                    GestureDetector(
                      onTap: () => context.push('/bank-sms-sync/review'),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Color(0xFFD97706),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$detectedCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Transactions Pending Review',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                  Text(
                                    'Tap here to review, edit, and confirm them',
                                    style: TextStyle(fontSize: 11, color: Color(0xFFB45309)),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: Color(0xFFB45309),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // ── Hero Card with Dashed Border (Photo 4) ────────────────
                  _HeroImportCard(
                    isLoading: state.isLoading,
                    onPaste: () => context.push('/bank-sms-sync/import'),
                    onMyBanks: () => context.push('/bank-sms-sync/accounts'),
                    onScan: _triggerInboxScan,
                  ),
                  const SizedBox(height: 20),

                  // ── Supported Banks Section ───────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Supported Banks',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _showAllBanksSheet(context),
                        child: const Text(
                          'View All (21) >',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SupportedBanksRow(
                    onBankTap: (bank) => _showBankDetailSheet(context, bank),
                  ),
                  const SizedBox(height: 18),

                  // ── Privacy & Security Card (Photo 4) ─────────────────────
                  _PrivacyCard(onLearnMore: _showPrivacyDialog),
                  const SizedBox(height: 20),

                  // ── Recent Imports Section ────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () async {
                          HapticFeedback.lightImpact();
                          await ref
                              .read(bankSmsSyncNotifierProvider.notifier)
                              .reloadRegisteredAccounts();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Recent imports refreshed'),
                                duration: Duration(seconds: 1),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.refresh_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Recent Imports',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => context.push('/bank-sms-sync/review'),
                        child: const Row(
                          children: [
                            Text(
                              'View All',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (!hasRegisteredAccounts)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.account_balance_rounded,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'No Bank Accounts Registered Yet',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Register your CBE, Telebirr, or other bank account so HISABE knows which notifications belong to you.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.add_rounded, size: 16, color: Colors.white),
                            label: const Text('Register Account', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                            onPressed: () => context.push('/bank-sms-sync/accounts'),
                          ),
                        ],
                      ),
                    )
                  else if (state.detectedTransactions.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.sms_rounded,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'No SMS Imports Yet',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Tap "Paste SMS" or "Scan Bank SMS" above to import messages for your registered accounts.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: state.detectedTransactions.take(8).map((tx) {
                        final isIncome = tx.isCredit;
                        final fmt = NumberFormat('#,##0.00');
                        final bankName = tx.bankCode.toUpperCase();
                        final dateStr = DateFormat('MMM d, yyyy • h:mm a').format(tx.timestamp);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: isIncome ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                                color: isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                                size: 18,
                              ),
                            ),
                            title: Text(
                              isIncome ? 'Money Received' : 'Money Sent',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              '$bankName • $dateStr',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isIncome ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${isIncome ? '+' : '-'} ETB ${fmt.format(tx.amount)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      color: isIncome ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                            onTap: () => context.push(
                              '/bank-sms-sync/review',
                              extra: tx.fingerprint,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top Header ────────────────────────────────────────────────────────────────

class _TopHeader extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onBellTap;

  const _TopHeader({
    required this.unreadCount,
    required this.onBellTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.deepGreen,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Center(
                  child: Icon(
                    Icons.eco_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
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
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              const Spacer(),

              // Bell icon
              GestureDetector(
                onTap: onBellTap,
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
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            unreadCount > 9 ? '9+' : '$unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Avatar
              const AppUserAvatar(size: 38),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Hero Import Card with 3 Actions (Photo 4) ─────────────────────────────────

class _HeroImportCard extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPaste;
  final VoidCallback onMyBanks;
  final VoidCallback onScan;

  const _HeroImportCard({
    required this.isLoading,
    required this.onPaste,
    required this.onMyBanks,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF86EFAC),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Centered Phone Graphic
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: const Color(0xFFD1FAE5),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFA7F3D0), width: 3),
            ),
            child: const Center(
              child: Icon(
                Icons.mark_chat_read_rounded,
                color: Color(0xFF0D5C3A),
                size: 30,
              ),
            ),
          ),
          const SizedBox(height: 12),

          const Text(
            'Smart Bank SMS Sync',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          const Text(
            'Paste a bank SMS or select your bank account to auto-scan transactions.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),

          // 3 Buttons Row
          Row(
            children: [
              // Paste SMS
              Expanded(
                child: _HeroActionButton(
                  label: 'Paste\nSMS',
                  icon: Icons.content_paste_rounded,
                  isPrimary: false,
                  onTap: onPaste,
                ),
              ),
              const SizedBox(width: 8),

              // My Banks (Featured Primary Green)
              Expanded(
                child: _HeroActionButton(
                  label: 'My\nBanks',
                  icon: Icons.account_balance_rounded,
                  isPrimary: true,
                  onTap: onMyBanks,
                ),
              ),
              const SizedBox(width: 8),

              // Scan Selected Bank SMS
              Expanded(
                child: _HeroActionButton(
                  label: isLoading ? 'Scanning...' : 'Scan\nBank SMS',
                  icon: isLoading ? Icons.hourglass_top_rounded : Icons.document_scanner_rounded,
                  isPrimary: false,
                  onTap: onScan,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const _HeroActionButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isPrimary ? AppColors.primary : const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(14),
          border: isPrimary ? null : Border.all(color: const Color(0xFFDCFCE7)),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 22,
              color: isPrimary ? Colors.white : AppColors.primary,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isPrimary ? Colors.white : AppColors.textPrimary,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Bank Model & Data ─────────────────────────────────────────────────────────

class EthiopianBankData {
  final String code;
  final String displayName;
  final String fullName;
  final String shortCodes;
  final Color primaryColor;
  final Color secondaryColor;
  final String emblem;
  final IconData? icon;
  /// Logo filename served from web app's /logos/ folder (e.g. 'cbe.svg')
  final String? logoFile;

  const EthiopianBankData({
    required this.code,
    required this.displayName,
    required this.fullName,
    required this.shortCodes,
    required this.primaryColor,
    required this.secondaryColor,
    required this.emblem,
    this.icon,
    this.logoFile,
  });
}

const List<EthiopianBankData> kAllEthiopianBanks = [
  EthiopianBankData(
    code: 'CBE',
    displayName: 'CBE',
    fullName: 'Commercial Bank of Ethiopia',
    shortCodes: 'CBE, 889, CBETXN',
    primaryColor: Color(0xFF7C3AED),
    secondaryColor: Color(0xFFD97706),
    emblem: 'CBE',
    logoFile: 'cbe.png',
  ),
  EthiopianBankData(
    code: 'TELEBIRR',
    displayName: 'Telebirr',
    fullName: 'Telebirr Mobile Money',
    shortCodes: 'Telebirr, 127',
    primaryColor: Color(0xFF0091DA),
    secondaryColor: Color(0xFF38BDF8),
    emblem: 'TB',
    icon: Icons.phone_android_rounded,
    logoFile: 'tele_birr.svg',
  ),
  EthiopianBankData(
    code: 'CBEBIRR',
    displayName: 'CBE Birr',
    fullName: 'Commercial Bank CBE Birr',
    shortCodes: 'CBEBirr, 889',
    primaryColor: Color(0xFF6D28D9),
    secondaryColor: Color(0xFFFBBF24),
    emblem: 'CB',
    icon: Icons.account_balance_wallet_rounded,
    logoFile: 'cbe_birr.png',
  ),
  EthiopianBankData(
    code: 'MPESA',
    displayName: 'M-PESA',
    fullName: 'M-PESA Safaricom',
    shortCodes: 'MPESA, Safaricom',
    primaryColor: Color(0xFF059669),
    secondaryColor: Color(0xFF10B981),
    emblem: 'MP',
    icon: Icons.phone_android_rounded,
    logoFile: 'mpesa.png',
  ),
  EthiopianBankData(
    code: 'BOA',
    displayName: 'Abyssinia',
    fullName: 'Bank of Abyssinia',
    shortCodes: 'BOA, Abyssinia, 8080',
    primaryColor: Color(0xFF1E40AF),
    secondaryColor: Color(0xFFFBBF24),
    emblem: 'BOA',
    logoFile: 'bank_of_abyssinia.svg',
  ),
  EthiopianBankData(
    code: 'AWASH',
    displayName: 'Awash Bank',
    fullName: 'Awash International Bank',
    shortCodes: 'Awash, AwashBank, 898',
    primaryColor: Color(0xFFEA580C),
    secondaryColor: Color(0xFF0369A1),
    emblem: 'AB',
    logoFile: 'awash_international_bank.svg',
  ),
  EthiopianBankData(
    code: 'DASHEN',
    displayName: 'Dashen Bank',
    fullName: 'Dashen Bank',
    shortCodes: 'Dashen, DashenBank',
    primaryColor: Color(0xFF1E3A8A),
    secondaryColor: Color(0xFFF97316),
    emblem: 'DB',
    logoFile: 'dashen_bank.svg',
  ),
  EthiopianBankData(
    code: 'HIBRET',
    displayName: 'Hibret Bank',
    fullName: 'Hibret Bank (United Bank)',
    shortCodes: 'HIBRET, UnitedBank',
    primaryColor: Color(0xFF059669),
    secondaryColor: Color(0xFF34D399),
    emblem: 'UB',
    logoFile: 'hibret_bank.svg',
  ),
  EthiopianBankData(
    code: 'COOP',
    displayName: 'Coop Bank',
    fullName: 'Cooperative Bank of Oromia',
    shortCodes: 'COOP, CoopBank',
    primaryColor: Color(0xFF15803D),
    secondaryColor: Color(0xFFEA580C),
    emblem: 'COOP',
    logoFile: 'cooperative_bank_of_oromia.svg',
  ),
  EthiopianBankData(
    code: 'WEGAGEN',
    displayName: 'Wegagen Bank',
    fullName: 'Wegagen Bank',
    shortCodes: 'WEGAGEN, WegagenBank',
    primaryColor: Color(0xFFC2410C),
    secondaryColor: Color(0xFFFDBA74),
    emblem: 'WB',
    logoFile: 'wegagen.png',
  ),
  EthiopianBankData(
    code: 'NIB',
    displayName: 'Nib Bank',
    fullName: 'Nib International Bank',
    shortCodes: 'NIB, NibBank',
    primaryColor: Color(0xFFD97706),
    secondaryColor: Color(0xFF1E40AF),
    emblem: 'NIB',
    logoFile: 'nib.png',
  ),
  EthiopianBankData(
    code: 'ZEMEN',
    displayName: 'Zemen Bank',
    fullName: 'Zemen Bank S.C.',
    shortCodes: 'ZEMEN, ZemenBank',
    primaryColor: Color(0xFF991B1B),
    secondaryColor: Color(0xFFF87171),
    emblem: 'ZB',
    logoFile: 'zemen_bank.svg',
  ),
  EthiopianBankData(
    code: 'ENAT',
    displayName: 'Enat Bank',
    fullName: 'Enat Bank S.C.',
    shortCodes: 'ENAT, EnatBank',
    primaryColor: Color(0xFFBE185D),
    secondaryColor: Color(0xFFF472B6),
    emblem: 'EB',
    logoFile: 'enat.png',
  ),
  EthiopianBankData(
    code: 'OROMIA',
    displayName: 'Oromia Bank',
    fullName: 'Oromia Bank (OB)',
    shortCodes: 'OROMIA, OB',
    primaryColor: Color(0xFF16A34A),
    secondaryColor: Color(0xFFEAB308),
    emblem: 'OB',
    logoFile: 'oromia.png',
  ),
  EthiopianBankData(
    code: 'BERHAN',
    displayName: 'Berhan Bank',
    fullName: 'Berhan International Bank',
    shortCodes: 'BERHAN, BerhanBank',
    primaryColor: Color(0xFFF59E0B),
    secondaryColor: Color(0xFFB45309),
    emblem: 'BB',
    logoFile: 'berhan.png',
  ),
  EthiopianBankData(
    code: 'BUNNA',
    displayName: 'Bunna Bank',
    fullName: 'Bunna International Bank',
    shortCodes: 'BUNNA, BunnaBank',
    primaryColor: Color(0xFF78350F),
    secondaryColor: Color(0xFFD97706),
    emblem: 'BN',
    logoFile: 'bunna.png',
  ),
  EthiopianBankData(
    code: 'HIJRA',
    displayName: 'Hijra Bank',
    fullName: 'Hijra Bank (Islamic Banking)',
    shortCodes: 'HIJRA, HijraBank',
    primaryColor: Color(0xFF0D9488),
    secondaryColor: Color(0xFF2DD4BF),
    emblem: 'HB',
    logoFile: 'hijra.png',
  ),
  EthiopianBankData(
    code: 'ZAMZAM',
    displayName: 'ZamZam Bank',
    fullName: 'ZamZam Bank (Interest-Free)',
    shortCodes: 'ZAMZAM, ZamZamBank',
    primaryColor: Color(0xFF065F46),
    secondaryColor: Color(0xFF34D399),
    emblem: 'ZZ',
    logoFile: 'zamzam.png',
  ),
  EthiopianBankData(
    code: 'AMHARA',
    displayName: 'Amhara Bank',
    fullName: 'Amhara Bank',
    shortCodes: 'AMHARA, AmharaBank',
    primaryColor: Color(0xFFCA8A04),
    secondaryColor: Color(0xFF1E3A8A),
    emblem: 'AB',
    logoFile: 'amhara_bank.svg',
  ),
  EthiopianBankData(
    code: 'SIINQEE',
    displayName: 'Siinqee Bank',
    fullName: 'Siinqee Bank S.C.',
    shortCodes: 'SIINQEE, SiinqeeBank',
    primaryColor: Color(0xFF10B981),
    secondaryColor: Color(0xFF065F46),
    emblem: 'SB',
    logoFile: 'siinqee.png',
  ),
  EthiopianBankData(
    code: 'TSEDEY',
    displayName: 'Tsedey Bank',
    fullName: 'Tsedey Bank',
    shortCodes: 'TSEDEY, TsedeyBank',
    primaryColor: Color(0xFF166534),
    secondaryColor: Color(0xFF86EFAC),
    emblem: 'TB',
    logoFile: 'tsedey.png',
  ),
  EthiopianBankData(
    code: 'GADAA',
    displayName: 'Gadaa Bank',
    fullName: 'Gadaa Bank',
    shortCodes: 'GADAA, GadaaBank',
    primaryColor: Color(0xFF047857),
    secondaryColor: Color(0xFFEF4444),
    emblem: 'GB',
    logoFile: 'gadaa.png',
  ),
  EthiopianBankData(
    code: 'SHABELLE',
    displayName: 'Shabelle Bank',
    fullName: 'Shabelle Bank',
    shortCodes: 'SHABELLE, ShabelleBank',
    primaryColor: Color(0xFF0284C7),
    secondaryColor: Color(0xFF38BDF8),
    emblem: 'SH',
    logoFile: 'shabelle.png',
  ),
  EthiopianBankData(
    code: 'RAMMIS',
    displayName: 'Rammis Bank',
    fullName: 'Rammis Bank',
    shortCodes: 'RAMMIS, RammisBank',
    primaryColor: Color(0xFF4338CA),
    secondaryColor: Color(0xFF818CF8),
    emblem: 'RB',
    logoFile: 'rammis.png',
  ),
  EthiopianBankData(
    code: 'AHADU',
    displayName: 'Ahadu Bank',
    fullName: 'Ahadu Bank',
    shortCodes: 'AHADU, AhaduBank',
    primaryColor: Color(0xFF0284C7),
    secondaryColor: Color(0xFFF59E0B),
    emblem: '1',
    logoFile: 'ahadu.png',
  ),
  EthiopianBankData(
    code: 'ABAY',
    displayName: 'Abay Bank',
    fullName: 'Abay Bank S.C.',
    shortCodes: 'ABAY, AbayBank',
    primaryColor: Color(0xFF004B87),
    secondaryColor: Color(0xFF02679A),
    emblem: 'AB',
    logoFile: 'abay.png',
  ),
  EthiopianBankData(
    code: 'ADDIS',
    displayName: 'Addis Bank',
    fullName: 'Addis International Bank',
    shortCodes: 'ADDIS, AddisBank',
    primaryColor: Color(0xFF0072CE),
    secondaryColor: Color(0xFF007DC5),
    emblem: 'AI',
    logoFile: 'addis.png',
  ),
  EthiopianBankData(
    code: 'GLOBAL',
    displayName: 'Global Bank',
    fullName: 'Global Bank Ethiopia',
    shortCodes: 'GLOBAL, GlobalBank',
    primaryColor: Color(0xFF005696),
    secondaryColor: Color(0xFF0066B2),
    emblem: 'GB',
    logoFile: 'global.png',
  ),
  EthiopianBankData(
    code: 'LION',
    displayName: 'Anbessa Bank',
    fullName: 'Lion International Bank (Anbessa)',
    shortCodes: 'LION, LIB, Anbessa',
    primaryColor: Color(0xFFD4AF37),
    secondaryColor: Color(0xFFB45309),
    emblem: 'LB',
    logoFile: 'anbessa.png',
  ),
  EthiopianBankData(
    code: 'TSEHAY',
    displayName: 'Tsehay Bank',
    fullName: 'Tsehay Bank S.C.',
    shortCodes: 'TSEHAY, TsehayBank',
    primaryColor: Color(0xFFFFB300),
    secondaryColor: Color(0xFFF57F17),
    emblem: 'TH',
    logoFile: 'tsehay.png',
  ),
  EthiopianBankData(
    code: 'SIDAMA',
    displayName: 'Sidama Bank',
    fullName: 'Sidama Bank S.C.',
    shortCodes: 'SIDAMA, SidamaBank',
    primaryColor: Color(0xFF00897B),
    secondaryColor: Color(0xFF004D40),
    emblem: 'SB',
    logoFile: 'sidama.png',
  ),
];

// ── Bank Emblem Badge ─────────────────────────────────────────────────────────

class _BankEmblemCircle extends StatelessWidget {
  final String? bankCode;
  final EthiopianBankData? bank;
  final double size;

  const _BankEmblemCircle({
    this.bankCode,
    this.bank,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedBank = bank ?? () {
      final cleanCode = (bankCode ?? '').toUpperCase().replaceAll(RegExp(r'\s+'), '');
      return kAllEthiopianBanks.firstWhere(
        (b) => b.code.toUpperCase() == cleanCode,
        orElse: () => kAllEthiopianBanks.firstWhere(
          (b) => cleanCode.contains(b.code.toUpperCase()) && b.code != 'CBE',
          orElse: () => EthiopianBankData(
            code: bankCode ?? '',
            displayName: bankCode ?? '',
            fullName: bankCode ?? '',
            shortCodes: bankCode ?? '',
            primaryColor: AppColors.primary,
            secondaryColor: AppColors.primary,
            emblem: (bankCode != null && bankCode!.length > 2) ? bankCode!.substring(0, 2) : (bankCode ?? ''),
          ),
        ),
      );
    }();

    return BankBrandLogo(
      name: resolvedBank.fullName,
      type: resolvedBank.displayName,
      logoFile: resolvedBank.logoFile,
      size: size,
      isCircle: true,
    );
  }
}

// ── Supported Banks Horizontal Row ───────────────────────────────────────────

class _SupportedBanksRow extends StatelessWidget {
  final ValueChanged<EthiopianBankData> onBankTap;

  const _SupportedBanksRow({required this.onBankTap});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: kAllEthiopianBanks.map((bank) {
          return GestureDetector(
            onTap: () => onBankTap(bank),
            child: Container(
              width: 104,
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BankEmblemCircle(bank: bank, bankCode: bank.code, size: 40),
                  const SizedBox(height: 8),
                  Text(
                    bank.displayName,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    bank.code,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Privacy & Security Card (Photo 4) ─────────────────────────────────────────

class _PrivacyCard extends StatelessWidget {
  final VoidCallback onLearnMore;

  const _PrivacyCard({required this.onLearnMore});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCFCE7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Privacy is Our Priority',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'We only read selected bank messages on your device. Your SMS is never sent to our servers.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: onLearnMore,
                  child: const Text(
                    'Learn More >',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
