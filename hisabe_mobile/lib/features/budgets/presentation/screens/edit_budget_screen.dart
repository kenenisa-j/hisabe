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
import '../../domain/models/budget.dart';
import '../providers/budget_provider.dart';

class EditBudgetScreen extends ConsumerStatefulWidget {
  final Budget budget;
  const EditBudgetScreen({super.key, required this.budget});

  @override
  ConsumerState<EditBudgetScreen> createState() => _EditBudgetScreenState();
}

class _EditBudgetScreenState extends ConsumerState<EditBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late String _selectedPeriod;
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime(DateTime.now().year, DateTime.now().month + 1, 0);

  bool _isLoading = false;
  bool _isDeleting = false;
  String? _errorMessage;

  // Category limits (editable)
  List<Map<String, dynamic>> _categoryItems = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.budget.category);
    _amountController = TextEditingController(
        text: widget.budget.limit.toStringAsFixed(0));
    _noteController = TextEditingController();
    _selectedPeriod = widget.budget.period[0].toUpperCase() +
        widget.budget.period.substring(1);
    _categoryItems = [
      {
        'name': widget.budget.category,
        'icon': Icons.category_rounded,
        'spent': widget.budget.spent,
        'limit': widget.budget.limit,
      }
    ];
  }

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
    if (picked != null) setState(() => isStart ? _startDate = picked : _endDate = picked);
  }

  Future<void> _handleSave() async {
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;

    final limit = double.tryParse(_amountController.text.trim()) ?? 0.0;
    if (limit <= 0) {
      setState(() => _errorMessage = 'Budget amount must be greater than zero.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repository = ref.read(budgetRepositoryProvider);
      await repository.updateBudget(
        budgetId: widget.budget.id,
        category: _nameController.text.trim(),
        limit: limit,
        period: _selectedPeriod.toLowerCase(),
      );
      ref.invalidate(budgetsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Budget updated successfully!'),
              backgroundColor: Color(0xFF107C41)),
        );
        context.pop();
      }
    } on Failure catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = 'Failed to update: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 24),
            SizedBox(width: 10),
            Text('Delete Budget', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Delete "${widget.budget.category}" budget? Your transaction history will be preserved.',
          style: const TextStyle(color: Color(0xFF4A5568), fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: Color(0xFF718096), fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isDeleting = true);
    try {
      final repository = ref.read(budgetRepositoryProvider);
      await repository.deleteBudget(widget.budget.id);
      ref.invalidate(budgetsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Budget deleted.'), backgroundColor: Colors.redAccent),
        );
        context.go('/budgets');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Failed to delete budget.'),
              backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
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
    final currFmt = NumberFormat('#,##0', 'en_US');

    return Scaffold(
      backgroundColor: const Color(0xFFF7FBF8),
      body: Column(
        children: [
          // ── HEADER ──────────────────────────────────────────────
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
                              borderRadius: BorderRadius.circular(8)),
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
                                    color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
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
                            color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
                        child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Text('Edit Budget',
                        style: TextStyle(
                            color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),

          // ── FORM BODY ──────────────────────────────────────────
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
                            border: Border.all(color: Colors.red.shade200)),
                        child: Text(_errorMessage!,
                            style: TextStyle(color: Colors.red.shade700, fontSize: 13)),
                      ),
                    ],

                    // Update Banner
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEBF7F0),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFD4EFE0)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.edit_rounded, color: Color(0xFF107C41), size: 28),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Update Your Budget',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F3E28))),
                                SizedBox(height: 2),
                                Text('Make changes to your existing budget.',
                                    style: TextStyle(
                                        fontSize: 12, color: Color(0xFF5B7E6D))),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Budget Name
                    _SLabel(icon: Icons.label_rounded, label: 'Budget Name'),
                    const SizedBox(height: 8),
                    _IBox(
                      child: TextFormField(
                        controller: _nameController,
                        style: _iStyle,
                        decoration: const InputDecoration(border: InputBorder.none),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Budget Amount
                    _SLabel(
                        icon: Icons.monetization_on_rounded,
                        label: 'Budget Amount (ETB)',
                        required: true),
                    const SizedBox(height: 8),
                    _IBox(
                      child: TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[\d,.]')),
                        ],
                        style: _iStyle,
                        decoration: const InputDecoration(border: InputBorder.none),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter budget amount';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Budget Period
                    _SLabel(icon: Icons.calendar_month_rounded, label: 'Budget Period'),
                    const SizedBox(height: 8),
                    Row(
                      children: ['Monthly', 'Weekly'].map((p) {
                        final selected = _selectedPeriod == p;
                        return Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedPeriod = p),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              decoration: BoxDecoration(
                                color: selected ? const Color(0xFF107C41) : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color: selected
                                        ? const Color(0xFF107C41)
                                        : const Color(0xFFD4E0D9)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.calendar_today_rounded,
                                      size: 16,
                                      color: selected ? Colors.white : const Color(0xFF64748B)),
                                  const SizedBox(width: 6),
                                  Text(p,
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: selected ? Colors.white : const Color(0xFF0F3E28))),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),

                    // Start Date
                    _SLabel(icon: Icons.play_arrow_rounded, label: 'Start Date'),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _pickDate(isStart: true),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFD4E0D9)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(dateFmt.format(_startDate),
                                  style: _iStyle),
                            ),
                            const Icon(Icons.calendar_today_rounded,
                                color: Color(0xFF107C41), size: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // End Date
                    _SLabel(icon: Icons.stop_rounded, label: 'End Date (Optional)'),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _pickDate(isStart: false),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFD4E0D9)),
                        ),
                        child: Row(
                          children: [
                            Expanded(child: Text(dateFmt.format(_endDate), style: _iStyle)),
                            const Icon(Icons.calendar_today_rounded,
                                color: Color(0xFF107C41), size: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Notes
                    _SLabel(icon: Icons.description_rounded, label: 'Notes (Optional)'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F4),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFD4E0D9)),
                      ),
                      child: TextFormField(
                        controller: _noteController,
                        maxLines: 2,
                        style: _iStyle,
                        decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Keep expenses under control this month.'),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Categories & Limits section
                    _SLabel(icon: Icons.grid_view_rounded, label: 'Categories & Limits'),
                    const SizedBox(height: 4),
                    const Text('Set category limits (optional).',
                        style: TextStyle(fontSize: 12, color: Color(0xFF5B7E6D))),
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
                            final spent = cat['spent'] as double;
                            final limit = cat['limit'] as double;
                            final catPct = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
                            final catPctInt = (catPct * 100).toInt();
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
                                            shape: BoxShape.circle),
                                        child: Icon(cat['icon'] as IconData,
                                            color: const Color(0xFF107C41), size: 18),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(cat['name'] as String,
                                                style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: Color(0xFF0F3E28))),
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: catPct,
                                                minHeight: 5,
                                                backgroundColor: const Color(0xFFE2E8F0),
                                                valueColor: const AlwaysStoppedAnimation<Color>(
                                                    Color(0xFF1E8A52)),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text('${currFmt.format(spent)} ETB',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0F3E28))),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                            color: const Color(0xFFD8F3DC),
                                            borderRadius: BorderRadius.circular(8)),
                                        child: Text('$catPctInt%',
                                            style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF1E7B4D))),
                                      ),
                                      const SizedBox(width: 6),
                                      GestureDetector(
                                        onTap: () => setState(() => _categoryItems.removeAt(i)),
                                        child: const Icon(Icons.delete_outline_rounded,
                                            color: Color(0xFFE53935), size: 20),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!isLast)
                                  const Divider(
                                      height: 1, indent: 60, color: Color(0xFFEDF2F0)),
                              ],
                            );
                          }),
                          InkWell(
                            onTap: () {},
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              child: Row(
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
                    const SizedBox(height: 24),

                    // Save Changes Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF107C41),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26)),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.check_rounded, size: 20),
                                  SizedBox(width: 8),
                                  Text('Save Changes',
                                      style: TextStyle(
                                          fontSize: 16, fontWeight: FontWeight.bold)),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Delete Budget Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: _isDeleting ? null : _handleDelete,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE53935),
                          side: const BorderSide(color: Color(0xFFE53935), width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26)),
                        ),
                        child: _isDeleting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    color: Color(0xFFE53935), strokeWidth: 2))
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.delete_outline_rounded, size: 20),
                                  SizedBox(width: 8),
                                  Text('Delete Budget',
                                      style: TextStyle(
                                          fontSize: 16, fontWeight: FontWeight.bold)),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Tip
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Tip:',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Color(0xFF0F3E28))),
                                SizedBox(height: 2),
                                Text(
                                  'Editing your budget will not erase your past spending history.',
                                  style: TextStyle(
                                      fontSize: 12, color: Color(0xFF386641), height: 1.3),
                                ),
                              ],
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

const TextStyle _iStyle =
    TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF0F3E28));

class _IBox extends StatelessWidget {
  final Widget child;
  const _IBox({required this.child});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD4E0D9)),
        ),
        child: child,
      );
}

class _SLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool required;
  const _SLabel({required this.icon, required this.label, this.required = false});
  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, color: const Color(0xFF107C41), size: 20),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F3E28))),
          if (required)
            const Text(' *',
                style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
        ],
      );
}
