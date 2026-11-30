import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../data/budget_repository.dart';
import '../providers/budget_provider.dart';

class AddBudgetScreen extends ConsumerStatefulWidget {
  const AddBudgetScreen({super.key});

  @override
  ConsumerState<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends ConsumerState<AddBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  String _selectedPeriod = 'Monthly';
  bool _isLoading = false;
  String? _errorMessage;

  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime(DateTime.now().year, DateTime.now().month + 1, 0);

  // Category sub-budgets
  final List<Map<String, dynamic>> _categoryItems = [
    {'name': 'Food & Drinks', 'icon': Icons.restaurant_rounded, 'amount': 0.0, 'enabled': true},
    {'name': 'Transport', 'icon': Icons.directions_car_rounded, 'amount': 0.0, 'enabled': true},
    {'name': 'Shopping', 'icon': Icons.shopping_bag_rounded, 'amount': 0.0, 'enabled': true},
    {'name': 'Entertainment', 'icon': Icons.sports_esports_rounded, 'amount': 0.0, 'enabled': false},
  ];

  final List<Map<String, dynamic>> _availableCategories = const [
    {'name': 'Food & Drinks', 'icon': Icons.restaurant_rounded},
    {'name': 'Transport', 'icon': Icons.directions_car_rounded},
    {'name': 'Shopping', 'icon': Icons.shopping_bag_rounded},
    {'name': 'Entertainment', 'icon': Icons.sports_esports_rounded},
    {'name': 'Education', 'icon': Icons.school_rounded},
    {'name': 'Health', 'icon': Icons.medical_services_rounded},
    {'name': 'Bills & Utilities', 'icon': Icons.bolt_rounded},
    {'name': 'Other', 'icon': Icons.more_horiz_rounded},
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.deepGreen),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  void _addCategory() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add Category',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F3E28)),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _availableCategories.map((cat) {
                final alreadyAdded = _categoryItems.any((c) => c['name'] == cat['name']);
                return GestureDetector(
                  onTap: alreadyAdded
                      ? null
                      : () {
                          setState(() {
                            _categoryItems.add({
                              'name': cat['name'],
                              'icon': cat['icon'],
                              'amount': 0.0,
                              'enabled': true,
                            });
                          });
                          Navigator.pop(ctx);
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: alreadyAdded ? const Color(0xFFE2E8F0) : const Color(0xFFD8F3DC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(cat['icon'] as IconData,
                            size: 18,
                            color: alreadyAdded ? const Color(0xFF64748B) : const Color(0xFF107C41)),
                        const SizedBox(width: 6),
                        Text(
                          cat['name'] as String,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: alreadyAdded ? const Color(0xFF64748B) : const Color(0xFF0F3E28),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _handleCreate() async {
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;

    final rawAmount = _amountController.text.trim().replaceAll(',', '');
    final limit = double.tryParse(rawAmount) ?? 0.0;
    if (limit <= 0) {
      setState(() => _errorMessage = 'Budget amount must be greater than zero.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repository = ref.read(budgetRepositoryProvider);
      final enabledCategories = _categoryItems
          .where((c) => c['enabled'] == true)
          .map((c) => c['name'] as String)
          .toList();
      final enteredName = _nameController.text.trim();
      final resolvedCategory = enteredName.isNotEmpty
          ? enteredName
          : (enabledCategories.length == 1
              ? enabledCategories.first
              : 'Monthly Expenses');

      await repository.createBudget(
        category: resolvedCategory,
        limit: limit,
        period: _selectedPeriod.toLowerCase(),
        currency: 'ETB',
      );
      ref.invalidate(budgetsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Budget created successfully!'),
            backgroundColor: Color(0xFF107C41),
          ),
        );
        context.pop();
      }
    } on Failure catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = 'Failed to create budget: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final initials = user?.name.isNotEmpty == true
        ? user!.name.trim().split(' ').map((p) => p.isNotEmpty ? p[0] : '').take(2).join().toUpperCase()
        : 'N';
    final unreadCount =
        ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 2;
    final dateFmt = DateFormat('MMM d, yyyy');

    return Scaffold(
      backgroundColor: const Color(0xFFF7FBF8),
      body: Column(
        children: [
          // ── HEADER ────────────────────────────────────────────────
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              left: 20,
              right: 20,
              bottom: 22,
            ),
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
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.eco_rounded, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 10),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('HISABE',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1)),
                            Text('Manage Money Easily',
                                style: TextStyle(color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.notifications_none_rounded,
                                  color: Colors.white, size: 24),
                              onPressed: () => context.push('/notifications'),
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                right: 6,
                                top: 6,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                      color: Color(0xFFEF4444), shape: BoxShape.circle),
                                  constraints:
                                      const BoxConstraints(minWidth: 16, minHeight: 16),
                                  child: Text('$unreadCount',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold),
                                      textAlign: TextAlign.center),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => context.push('/profile'),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            child: Text(initials,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    InkWell(
                      onTap: () => context.pop(),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Text('Create New Budget',
                        style: TextStyle(
                            color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),

          // ── FORM BODY ──────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(_errorMessage!,
                            style: TextStyle(color: Colors.red.shade700, fontSize: 13)),
                      ),
                    ],

                    // ── Plan Your Spending Banner ──────────────────
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEBF7F0),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFD4EFE0)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.track_changes_rounded,
                              color: Color(0xFF107C41), size: 32),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Plan Your Spending',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F3E28))),
                                SizedBox(height: 2),
                                Text('Set a budget to stay in control of your money.',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF5B7E6D),
                                        fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Budget Name ────────────────────────────────
                    _SectionLabel(icon: Icons.label_rounded, label: 'Budget Name'),
                    const SizedBox(height: 8),
                    _InputBox(
                      child: TextFormField(
                        controller: _nameController,
                        style: _inputStyle,
                        decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: 'e.g. Monthly Expenses'),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ── Budget Amount ──────────────────────────────
                    _SectionLabel(
                        icon: Icons.monetization_on_rounded,
                        label: 'Budget Amount (ETB)',
                        required: true),
                    const SizedBox(height: 8),
                    _InputBox(
                      child: TextFormField(
                        controller: _amountController,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[\d,.]')),
                        ],
                        style: _inputStyle,
                        decoration: const InputDecoration(
                            border: InputBorder.none, hintText: '0'),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Enter a budget amount';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ── Budget Period ──────────────────────────────
                    _SectionLabel(
                        icon: Icons.calendar_month_rounded, label: 'Budget Period'),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['Monthly', 'Weekly', 'Bi-weekly', 'Yearly', 'Custom'].map((p) {
                          final selected = _selectedPeriod == p;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedPeriod = p;
                                  final now = DateTime.now();
                                  if (p == 'Weekly') {
                                    _startDate = now;
                                    _endDate = now.add(const Duration(days: 7));
                                  } else if (p == 'Bi-weekly') {
                                    _startDate = now;
                                    _endDate = now.add(const Duration(days: 14));
                                  } else if (p == 'Yearly') {
                                    _startDate = DateTime(now.year, 1, 1);
                                    _endDate = DateTime(now.year, 12, 31);
                                  } else if (p == 'Monthly') {
                                    _startDate = DateTime(now.year, now.month, 1);
                                    _endDate = DateTime(now.year, now.month + 1, 0);
                                  }
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFF107C41)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: selected
                                          ? const Color(0xFF107C41)
                                          : const Color(0xFFD4E0D9)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.calendar_today_rounded,
                                        size: 14,
                                        color: selected
                                            ? Colors.white
                                            : const Color(0xFF64748B)),
                                    const SizedBox(width: 6),
                                    Text(p,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: selected
                                              ? Colors.white
                                              : const Color(0xFF0F3E28),
                                        )),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ── Categories Section ─────────────────────────
                    _SectionLabel(
                        icon: Icons.grid_view_rounded, label: 'Categories (Optional)'),
                    const SizedBox(height: 4),
                    const Text(
                      'Select categories or set a limit for specific categories.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF5B7E6D)),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFD4E0D9)),
                      ),
                      child: Column(
                        children: [
                          ..._categoryItems.asMap().entries.map((entry) {
                            final i = entry.key;
                            final cat = entry.value;
                            final isLast = i == _categoryItems.length - 1;
                            return Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE8F5E9),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(cat['icon'] as IconData,
                                            color: const Color(0xFF107C41), size: 18),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          cat['name'] as String,
                                          style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0F3E28)),
                                        ),
                                      ),
                                      Text(
                                        '${NumberFormat('#,##0').format(cat['amount'])} ETB',
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F3E28)),
                                      ),
                                      const SizedBox(width: 10),
                                      Switch(
                                        value: cat['enabled'] as bool,
                                        activeColor: Colors.white,
                                        activeTrackColor: const Color(0xFF107C41),
                                        inactiveThumbColor: Colors.white,
                                        inactiveTrackColor: const Color(0xFFCBD5E1),
                                        onChanged: (v) {
                                          setState(() {
                                            _categoryItems[i]['enabled'] = v;
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                if (!isLast)
                                  const Divider(height: 1, indent: 60, color: Color(0xFFEDF2F0)),
                              ],
                            );
                          }),
                          // Add Category button
                          InkWell(
                            onTap: _addCategory,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              child: const Row(
                                children: [
                                  Icon(Icons.add_circle_outline_rounded,
                                      color: Color(0xFF107C41), size: 22),
                                  SizedBox(width: 10),
                                  Text('Add Category',
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF107C41))),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ── Budget Duration ────────────────────────────
                    _SectionLabel(
                        icon: Icons.access_time_rounded, label: 'Budget Duration'),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _pickDate(isStart: true),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFD4E0D9)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded,
                                color: Color(0xFF107C41), size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${dateFmt.format(_startDate)} – ${dateFmt.format(_endDate)}',
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F3E28)),
                              ),
                            ),
                            const Icon(Icons.keyboard_arrow_down_rounded,
                                color: Color(0xFF64748B), size: 20),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ── Notes ──────────────────────────────────────
                    _SectionLabel(
                        icon: Icons.description_rounded, label: 'Notes (Optional)'),
                    const SizedBox(height: 8),
                    _InputBox(
                      child: TextFormField(
                        controller: _noteController,
                        maxLines: 2,
                        style: _inputStyle,
                        decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Keep expenses under control this month.'),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── Create Budget Button ────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleCreate,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF107C41),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26)),
                          elevation: 1,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.check_rounded, size: 20),
                                  SizedBox(width: 8),
                                  Text('Create Budget',
                                      style: TextStyle(
                                          fontSize: 16, fontWeight: FontWeight.bold)),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Tip ────────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF8EE),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFCEEFD8)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.lightbulb_outline_rounded,
                              color: Color(0xFF1E8A52), size: 22),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'A well-planned budget helps you save more and avoid overspending.',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF386641),
                                  height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const TextStyle _inputStyle = TextStyle(
    fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF0F3E28));

class _InputBox extends StatelessWidget {
  final Widget child;
  const _InputBox({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD4E0D9)),
      ),
      child: child,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool required;
  const _SectionLabel(
      {required this.icon, required this.label, this.required = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF107C41), size: 20),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28)),
        ),
        if (required)
          const Text(' *',
              style: TextStyle(
                  color: Colors.redAccent, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
