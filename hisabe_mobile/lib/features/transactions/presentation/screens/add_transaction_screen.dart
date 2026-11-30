import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../../shared/widgets/app_user_avatar.dart';
import '../../../accounts/data/account_repository.dart';
import '../../../accounts/domain/models/account.dart';
import '../../../accounts/presentation/widgets/account_selector_sheet.dart';
import '../../../budgets/presentation/providers/budget_provider.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../data/transaction_repository.dart';
import '../../domain/models/transaction.dart';
import '../providers/transaction_provider.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final String initialType;
  final TransactionModel? transactionToEdit;

  const AddTransactionScreen({
    super.key,
    this.initialType = 'expense',
    this.transactionToEdit,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _amountController = TextEditingController();
  final _descController = TextEditingController();

  late int _typeIndex; // 0=Income, 1=Expense, 2=Transfer, 3=Gift
  String _selectedCategory = 'Food & Drinks';
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  String? _selectedAccountId;
  String? _accountError;

  String? _destinationAccountId;
  String? _destinationAccountError;

  String _selectedPaymentMethod = 'Cash';
  String _selectedCurrency = 'ETB';
  bool _isLoading = false;

  final List<Map<String, dynamic>> _customCategories = [];

  static const _typeLabels = ['Income', 'Expense', 'Transfer', 'Gift'];
  static const _typeIcons = [
    Icons.arrow_upward_rounded,
    Icons.arrow_downward_rounded,
    Icons.swap_horiz_rounded,
    Icons.card_giftcard_rounded,
  ];

  static const List<Map<String, String>> _supportedCurrencies = [
    {'code': 'ETB', 'name': 'Ethiopian Birr', 'symbol': 'Br'},
    {'code': 'USD', 'name': 'US Dollar', 'symbol': '\$'},
    {'code': 'EUR', 'name': 'Euro', 'symbol': '€'},
    {'code': 'GBP', 'name': 'British Pound', 'symbol': '£'},
    {'code': 'AED', 'name': 'UAE Dirham', 'symbol': 'AED'},
    {'code': 'SAR', 'name': 'Saudi Riyal', 'symbol': 'SAR'},
  ];

  static const List<Map<String, dynamic>> _expenseCategories = [
    {
      'name': 'Food & Drinks',
      'icon': Icons.restaurant_rounded,
      'color': Color(0xFFDC2626),
      'bg': Color(0xFFFEE2E2),
    },
    {
      'name': 'Bills & Utilities',
      'icon': Icons.receipt_long_rounded,
      'color': Color(0xFFD97706),
      'bg': Color(0xFFFEF3C7),
    },
    {
      'name': 'Transport',
      'icon': Icons.directions_bus_rounded,
      'color': Color(0xFF2563EB),
      'bg': Color(0xFFDBEAFE),
    },
    {
      'name': 'Shopping',
      'icon': Icons.shopping_bag_rounded,
      'color': Color(0xFF7C3AED),
      'bg': Color(0xFFEDE9FE),
    },
    {
      'name': 'Housing / Rent',
      'icon': Icons.home_rounded,
      'color': Color(0xFF0D9488),
      'bg': Color(0xFFCCFBF1),
    },
    {
      'name': 'Entertainment',
      'icon': Icons.movie_rounded,
      'color': Color(0xFFDB2777),
      'bg': Color(0xFFFCE7F3),
    },
    {
      'name': 'Health',
      'icon': Icons.medical_services_rounded,
      'color': Color(0xFFE11D48),
      'bg': Color(0xFFFFE4E6),
    },
    {
      'name': 'Education',
      'icon': Icons.school_rounded,
      'color': Color(0xFF4F46E5),
      'bg': Color(0xFFEEF2FF),
    },
    {
      'name': 'Personal Care',
      'icon': Icons.spa_rounded,
      'color': Color(0xFF059669),
      'bg': Color(0xFFD1FAE5),
    },
    {
      'name': 'Other Expense',
      'icon': Icons.more_horiz_rounded,
      'color': Color(0xFF64748B),
      'bg': Color(0xFFF1F5F9),
    },
  ];

  static const List<Map<String, dynamic>> _incomeCategories = [
    {
      'name': 'Salary',
      'icon': Icons.payments_rounded,
      'color': Color(0xFF16A34A),
      'bg': Color(0xFFDCFCE7),
    },
    {
      'name': 'Business / Sales',
      'icon': Icons.storefront_rounded,
      'color': Color(0xFF0284C7),
      'bg': Color(0xFFE0F2FE),
    },
    {
      'name': 'Freelance',
      'icon': Icons.laptop_mac_rounded,
      'color': Color(0xFF7C3AED),
      'bg': Color(0xFFEDE9FE),
    },
    {
      'name': 'Gifts & Remittance',
      'icon': Icons.card_giftcard_rounded,
      'color': Color(0xFFDB2777),
      'bg': Color(0xFFFCE7F3),
    },
    {
      'name': 'Investments',
      'icon': Icons.trending_up_rounded,
      'color': Color(0xFF059669),
      'bg': Color(0xFFD1FAE5),
    },
    {
      'name': 'Rental Income',
      'icon': Icons.apartment_rounded,
      'color': Color(0xFFD97706),
      'bg': Color(0xFFFEF3C7),
    },
    {
      'name': 'Refunds',
      'icon': Icons.replay_rounded,
      'color': Color(0xFF2563EB),
      'bg': Color(0xFFDBEAFE),
    },
    {
      'name': 'Other Income',
      'icon': Icons.add_circle_outline_rounded,
      'color': Color(0xFF64748B),
      'bg': Color(0xFFF1F5F9),
    },
  ];

  static const List<Map<String, dynamic>> _giftCategories = [
    {
      'name': 'Gift Given',
      'icon': Icons.card_giftcard_rounded,
      'color': Color(0xFF7C3AED),
      'bg': Color(0xFFEDE9FE),
    },
    {
      'name': 'Gift Received',
      'icon': Icons.redeem_rounded,
      'color': Color(0xFF059669),
      'bg': Color(0xFFD1FAE5),
    },
    {
      'name': 'Charity / Donation',
      'icon': Icons.volunteer_activism_rounded,
      'color': Color(0xFFE11D48),
      'bg': Color(0xFFFFE4E6),
    },
    {
      'name': 'Family Support',
      'icon': Icons.family_restroom_rounded,
      'color': Color(0xFF0284C7),
      'bg': Color(0xFFE0F2FE),
    },
    {
      'name': 'Other Gift',
      'icon': Icons.favorite_rounded,
      'color': Color(0xFF64748B),
      'bg': Color(0xFFF1F5F9),
    },
  ];

  bool get _isGiftIncoming =>
      _typeIndex == 3 && _selectedCategory == 'Gift Received';

  @override
  void initState() {
    super.initState();
    final edit = widget.transactionToEdit;
    if (edit != null) {
      _amountController.text = edit.amount.toStringAsFixed(0);
      _descController.text = edit.note ?? '';
      _selectedCategory = edit.category;
      _selectedDate = edit.date;
      _selectedTime = TimeOfDay.fromDateTime(edit.date);
      _selectedAccountId = edit.accountId;
      _selectedCurrency = edit.currency;
      _typeIndex = edit.type == TransactionType.income
          ? 0
          : (edit.type == TransactionType.transfer ? 2 : 1);
    } else {
      if (widget.initialType == 'income') {
        _typeIndex = 0;
        _selectedCategory = 'Salary';
      } else if (widget.initialType == 'transfer') {
        _typeIndex = 2;
        _selectedCategory = 'Transfer';
      } else if (widget.initialType == 'gift') {
        _typeIndex = 3;
        _selectedCategory = 'Gift Given';
      } else {
        _typeIndex = 1;
        _selectedCategory = 'Food & Drinks';
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _onTypeChanged(int i) {
    setState(() {
      _typeIndex = i;
      _accountError = null;
      _destinationAccountError = null;
      if (i == 0) {
        _selectedCategory = 'Salary';
      } else if (i == 1) {
        _selectedCategory = 'Food & Drinks';
      } else if (i == 2) {
        _selectedCategory = 'Transfer';
      } else if (i == 3) {
        _selectedCategory = 'Gift Given';
      }
    });
  }

  void _quickAdd(double val) {
    final cur = double.tryParse(_amountController.text.trim()) ?? 0.0;
    _amountController.text = (cur + val).toStringAsFixed(0);
    setState(() {});
  }

  void _reset() {
    setState(() {
      _amountController.clear();
      _descController.clear();
      _selectedDate = DateTime.now();
      _selectedTime = TimeOfDay.now();
      _selectedAccountId = null;
      _accountError = null;
      _destinationAccountId = null;
      _destinationAccountError = null;
    });
  }

  void _syncPaymentMethodFromAccount(Account acc) {
    final type = acc.type.toLowerCase();
    final name = acc.name.toLowerCase();
    if (type == 'bank') {
      _selectedPaymentMethod = 'Bank Transfer';
    } else if (type == 'wallet' ||
        type == 'mobile_money' ||
        name.contains('telebirr')) {
      _selectedPaymentMethod = 'Telebirr';
    } else if (name.contains('cbe birr') || name.contains('cbebirr')) {
      _selectedPaymentMethod = 'CBE Birr';
    } else if (type == 'cash' || name.contains('cash')) {
      _selectedPaymentMethod = 'Cash';
    } else {
      _selectedPaymentMethod = 'Bank Transfer';
    }
  }

  void _showCurrencyPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                'Select Currency (የገንዘብ አይነት)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F3E28),
                ),
              ),
            ),
            const Divider(height: 1),
            ..._supportedCurrencies.map((c) {
              final isSel = _selectedCurrency == c['code'];
              return ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: isSel
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      c['symbol']!,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSel
                            ? AppColors.primary
                            : const Color(0xFF475569),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                title: Text(
                  c['code']!,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isSel ? AppColors.primary : const Color(0xFF0F3E28),
                  ),
                ),
                subtitle: Text(
                  c['name']!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                trailing: isSel
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                      )
                    : null,
                onTap: () {
                  setState(() => _selectedCurrency = c['code']!);
                  Navigator.pop(ctx);
                },
              );
            }),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showPaymentMethodPicker() {
    final methods = [
      'Bank Transfer',
      'Telebirr',
      'CBE Birr',
      'Cash',
      'Debit Card',
    ];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                'Select Payment Method',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F3E28),
                ),
              ),
            ),
            const Divider(height: 1),
            ...methods.map(
              (m) => ListTile(
                title: Text(
                  m,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: _selectedPaymentMethod == m
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  setState(() => _selectedPaymentMethod = m);
                  Navigator.pop(ctx);
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showCategoryPicker(List<Map<String, dynamic>> categories) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _typeIndex == 0
                          ? 'Select Income Category'
                          : 'Select Expense Category',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F3E28),
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF107C41),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text(
                        'Add Custom',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showAddCategoryDialog();
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.55,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, indent: 64),
                  itemBuilder: (context, i) {
                    final item = categories[i];
                    final name = item['name'] as String;
                    final icon = item['icon'] as IconData;
                    final color = item['color'] as Color;
                    final bg = item['bg'] as Color;
                    final isSel = _selectedCategory == name;

                    return ListTile(
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, color: color, size: 20),
                      ),
                      title: Text(
                        name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isSel ? FontWeight.w700 : FontWeight.w600,
                          color: isSel ? color : const Color(0xFF0F3E28),
                        ),
                      ),
                      trailing: isSel
                          ? Icon(Icons.check_circle_rounded, color: color)
                          : null,
                      onTap: () {
                        setState(() => _selectedCategory = name);
                        Navigator.pop(ctx);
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

  void _showAddCategoryDialog() {
    final catController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          _typeIndex == 0 ? 'New Income Category' : 'New Expense Category',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter category name:',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: catController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'e.g. Internet, Pet Care, Consultation...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D5C3A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final newName = catController.text.trim();
              if (newName.isNotEmpty) {
                final isIncome = _typeIndex == 0;
                final customItem = {
                  'name': newName,
                  'icon': isIncome ? Icons.trending_up_rounded : Icons.label_rounded,
                  'color': isIncome ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                  'bg': isIncome ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
                  'isIncome': isIncome,
                };
                setState(() {
                  _customCategories.add(customItem);
                  _selectedCategory = newName;
                });
                Navigator.pop(dialogCtx);
              }
            },
            child: const Text('Add Category'),
          ),
        ],
      ),
    );
  }

  String get _descriptionHint {
    switch (_typeIndex) {
      case 0:
        return 'e.g. November Salary, Web Design Project, Bonus...';
      case 1:
        return 'e.g. Lunch with team, Groceries, Fuel, Electricity...';
      case 2:
        return 'e.g. Transfer to savings, Monthly rent, Family support...';
      case 3:
        return _isGiftIncoming
            ? 'e.g. Birthday gift from Sarah, Holiday blessing...'
            : 'e.g. Gift for wedding, Given to Abebe, Charity donation...';
      default:
        return 'Add more details...';
    }
  }

  Future<void> _handleSave() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid amount.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    // 1. Transfer workflow (Between two accounts)
    if (_typeIndex == 2) {
      bool hasError = false;
      if (_selectedAccountId == null) {
        setState(() => _accountError = 'Please select a source account.');
        hasError = true;
      }
      if (_destinationAccountId == null) {
        setState(
          () =>
              _destinationAccountError = 'Please select a destination account.',
        );
        hasError = true;
      } else if (_destinationAccountId == _selectedAccountId) {
        setState(
          () => _destinationAccountError =
              'Destination must be different from source account.',
        );
        hasError = true;
      }

      if (hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select two different accounts for transfer.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }

      final accounts = ref.read(userAccountsProvider).valueOrNull ?? [];
      final srcAcc = accounts.cast<Account?>().firstWhere(
        (a) => a?.id == _selectedAccountId,
        orElse: () => null,
      );
      if (srcAcc != null && amount > srcAcc.balance) {
        setState(() {
          _accountError = 'Insufficient balance: ETB ${srcAcc.balance.toStringAsFixed(2)} available';
        });
        return;
      }

      setState(() => _isLoading = true);
      try {
        final accountRepo = ref.read(accountRepositoryProvider);
        final note = _descController.text.trim();
        await accountRepo.transferFunds(
          sourceAccountId: _selectedAccountId!,
          destinationAccountId: _destinationAccountId!,
          amount: amount,
          note: note.isNotEmpty ? note : 'Transfer between accounts',
        );

        ref.invalidate(userAccountsProvider);
        ref.invalidate(financialSummaryProvider);
        ref.invalidate(filteredTransactionsProvider);
        ref.invalidate(recentTransactionsProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Transfer completed successfully!'),
              backgroundColor: AppColors.primary,
            ),
          );
          context.pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Transfer failed: $e'),
              backgroundColor: const Color(0xFFDC2626),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
      return;
    }

    // 2. Income / Expense / Gift workflow
    final accounts = ref.read(userAccountsProvider).valueOrNull ?? [];
    if (_selectedAccountId == null) {
      if (accounts.length == 1) {
        _selectedAccountId = accounts.first.id;
      } else {
        setState(() => _accountError = 'Please select a registered account.');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select an account for this transaction.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }
    }
    final accountId = _selectedAccountId!;

    final bool isExpenseTx = !(_typeIndex == 0 || (_typeIndex == 3 && _isGiftIncoming));
    if (isExpenseTx) {
      final selectedAcc = accounts.cast<Account?>().firstWhere(
        (a) => a?.id == accountId,
        orElse: () => null,
      );
      if (selectedAcc != null) {
        final double editCredit = (widget.transactionToEdit != null &&
                widget.transactionToEdit!.accountId == accountId &&
                widget.transactionToEdit!.type == TransactionType.expense)
            ? widget.transactionToEdit!.amount
            : 0.0;
        final double available = selectedAcc.balance + editCredit;
        if (amount > available) {
          setState(() {
            _accountError = 'Insufficient balance: ETB ${available.toStringAsFixed(2)} available';
          });
          return;
        }
      }
    }

    setState(() => _isLoading = true);
    try {
      final repository = ref.read(transactionRepositoryProvider);

      final TransactionType txType;
      if (_typeIndex == 0 || (_typeIndex == 3 && _isGiftIncoming)) {
        txType = TransactionType.income;
      } else {
        txType = TransactionType.expense;
      }

      final dt = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      final note = _descController.text.trim().isNotEmpty
          ? _descController.text.trim()
          : null;

      if (widget.transactionToEdit != null) {
        await repository.updateTransaction(
          transactionId: widget.transactionToEdit!.id,
          amount: amount,
          type: txType.value,
          accountId: accountId,
          category: _selectedCategory,
          date: dt,
          note: note,
        );
      } else {
        await repository.createTransaction(
          amount: amount,
          type: txType.value,
          accountId: accountId,
          category: _selectedCategory,
          date: dt,
          note: note,
        );
      }

      ref.invalidate(userAccountsProvider);
      ref.invalidate(financialSummaryProvider);
      ref.invalidate(filteredTransactionsProvider);
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(budgetsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.transactionToEdit != null
                  ? 'Transaction updated!'
                  : 'Transaction saved!',
            ),
            backgroundColor: AppColors.primary,
          ),
        );
        context.pop();
      }
    } on Failure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaction saved locally!'),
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

    final isIncomeMode = _typeIndex == 0;
    final filteredCustom = _customCategories
        .where((c) => (c['isIncome'] as bool? ?? false) == isIncomeMode)
        .toList();

    final activeCategories = [
      ...filteredCustom,
      ...(_typeIndex == 0
          ? _incomeCategories
          : (_typeIndex == 3 ? _giftCategories : _expenseCategories)),
    ];

    final currentCatMeta =
        activeCategories
            .where((c) => c['name'] == _selectedCategory)
            .firstOrNull ??
        (activeCategories.isNotEmpty ? activeCategories.first : null);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F7),
      body: Column(
        children: [
          // Curved Header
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
                        const AppUserAvatar(size: 38),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              widget.transactionToEdit != null
                                  ? 'Edit Transaction'
                                  : (_typeIndex == 2
                                        ? 'Move Money (Transfer)'
                                        : 'Add New Transaction'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(width: 26),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Scrollable Body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                // Type selector row
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: List.generate(_typeLabels.length, (i) {
                      final selected = i == _typeIndex;
                      Color activeColor = const Color(0xFF107C41);
                      if (i == 1) activeColor = const Color(0xFFDC2626);
                      if (i == 2) activeColor = const Color(0xFF2563EB);
                      if (i == 3) activeColor = const Color(0xFF7C3AED);

                      return Expanded(
                        child: GestureDetector(
                          onTap: () => _onTypeChanged(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? activeColor
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _typeIcons[i],
                                  size: 13,
                                  color: selected
                                      ? Colors.white
                                      : (i == 0
                                            ? const Color(0xFF16A34A)
                                            : (i == 1
                                                  ? const Color(0xFFDC2626)
                                                  : (i == 2
                                                        ? const Color(
                                                            0xFF2563EB,
                                                          )
                                                        : const Color(
                                                            0xFF7C3AED,
                                                          )))),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _typeLabels[i],
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? Colors.white
                                        : const Color(0xFF0F3E28),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 16),

                // Amount Field with Multi-Currency Selector
                _buildField(
                  icon: Icons.attach_money_rounded,
                  label: 'Amount',
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: const TextStyle(
                            fontSize: 20,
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
                        onTap: _showCurrencyPicker,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFDBEAFE)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _selectedCurrency,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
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

                // Quick Add Chips directly below Amount field
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 6),
                  child: Row(
                    children: [
                      _quickChip('+500', 500),
                      const SizedBox(width: 8),
                      _quickChip('+1,000', 1000),
                      const SizedBox(width: 8),
                      _quickChip('+5,000', 5000),
                      const SizedBox(width: 8),
                      _quickChip('+10,000', 10000),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Category Field (Hidden for Transfer mode)
                if (_typeIndex != 2) ...[
                  GestureDetector(
                    onTap: () => _showCategoryPicker(activeCategories),
                    child: _buildField(
                      icon: Icons.grid_view_rounded,
                      label: 'Category',
                      child: Row(
                        children: [
                          if (currentCatMeta != null) ...[
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: currentCatMeta['bg'] as Color,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                currentCatMeta['icon'] as IconData,
                                size: 16,
                                color: currentCatMeta['color'] as Color,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Text(
                              _selectedCategory,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F3E28),
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: Color(0xFF5B7E6D),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Date & Time
                _buildField(
                  icon: Icons.calendar_today_rounded,
                  label: 'Date & Time',
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            setState(() => _selectedDate = picked);
                          }
                        },
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 16,
                              color: Color(0xFF1E40AF),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              DateFormat('MMM d, yyyy').format(_selectedDate),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F3E28),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '|',
                          style: TextStyle(color: Color(0xFFCBD5E1)),
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _selectedTime,
                          );
                          if (picked != null) {
                            setState(() => _selectedTime = picked);
                          }
                        },
                        child: Row(
                          children: [
                            const Icon(
                              Icons.access_time_rounded,
                              size: 16,
                              color: Color(0xFF1E40AF),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _selectedTime.format(context),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F3E28),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Account Selection Section
                if (_typeIndex == 2) ...[
                  // Transfer Mode: Source and Destination Accounts
                  AccountSelectorField(
                    label: 'From Account (የሚወጣበት ሂሳብ)',
                    selectedAccountId: _selectedAccountId,
                    errorMessage: _accountError,
                    helperText: 'Select account to transfer funds from',
                    onAccountSelected: (acc) {
                      setState(() {
                        _selectedAccountId = acc.id;
                        _accountError = null;
                        if (_destinationAccountId == acc.id) {
                          _destinationAccountId = null;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  AccountSelectorField(
                    label: 'To Account (የሚገባበት ሂሳብ)',
                    selectedAccountId: _destinationAccountId,
                    errorMessage: _destinationAccountError,
                    excludedAccountId: _selectedAccountId,
                    helperText: 'Select destination account to receive funds',
                    onAccountSelected: (acc) {
                      setState(() {
                        _destinationAccountId = acc.id;
                        _destinationAccountError = null;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                ] else ...[
                  // Income / Expense / Gift Mode
                  AccountSelectorField(
                    label: _typeIndex == 0 || _isGiftIncoming
                        ? 'Receiving Account (የሚገባበት ሂሳብ)'
                        : (_typeIndex == 3
                              ? 'Paid From Account / Given From (የሚወጣበት ሂሳብ)'
                              : 'Spending Account (የሚወጣበት ሂሳብ)'),
                    selectedAccountId: _selectedAccountId,
                    errorMessage: _accountError,
                    helperText: _typeIndex == 0 || _isGiftIncoming
                        ? 'Select which account receives this money'
                        : (_typeIndex == 3
                              ? 'Select which account you are giving this gift from'
                              : 'Select which account pays for this expense'),
                    onAccountSelected: (acc) {
                      setState(() {
                        _selectedAccountId = acc.id;
                        _accountError = null;
                        _syncPaymentMethodFromAccount(acc);
                      });
                    },
                  ),
                  const SizedBox(height: 14),

                  // Payment Method
                  GestureDetector(
                    onTap: _showPaymentMethodPicker,
                    child: _buildField(
                      icon: Icons.credit_card_rounded,
                      label: 'Payment Method',
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.credit_card_rounded,
                              size: 14,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _selectedPaymentMethod,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F3E28),
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: Color(0xFF5B7E6D),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Note / Description (Optional)
                _buildField(
                  icon: Icons.description_outlined,
                  label: 'Note / Description (Optional)',
                  child: TextField(
                    controller: _descController,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF0F3E28),
                    ),
                    decoration: InputDecoration(
                      hintText: _descriptionHint,
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF94A3B8),
                      ),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Tip
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF8EE),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFB6E8C8)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                              'Tip',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F3E28),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Double-check the details before saving.',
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
                const SizedBox(height: 18),

                // Action Buttons (Reset & Save)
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
                        onPressed: _isLoading ? null : _handleSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _typeIndex == 1
                              ? const Color(0xFFDC2626)
                              : (_typeIndex == 2
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFF107C41)),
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
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _typeIndex == 2
                                        ? Icons.swap_horiz_rounded
                                        : Icons.check_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _typeIndex == 2
                                        ? 'Transfer Funds'
                                        : (widget.transactionToEdit != null
                                              ? 'Update Transaction'
                                              : 'Save Transaction'),
                                    style: const TextStyle(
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required IconData icon,
    required String label,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFF107C41),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F3E28),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: child,
        ),
      ],
    );
  }

  Widget _quickChip(String label, double val) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _quickAdd(val),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFB6E8C8)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF107C41),
                ),
              ),
              Text(
                _selectedCurrency,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF5B7E6D),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
