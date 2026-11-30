import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/debt_repository.dart';
import '../../domain/models/debt.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  bool _showAllMyDebts = false;
  bool _showAllOwedToMe = false;

  @override
  Widget build(BuildContext context) {
    final debtsAsync = ref.watch(debtsProvider);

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
          // ── Curved Top Header (Photo 2) ───────────────────────────────────
          Container(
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Debts & Loans',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Scrollable Body ───────────────────────────────────────────────
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => ref.invalidate(debtsProvider),
              child: debtsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (err, _) => const Center(
                  child: Text('Failed to load debts.'),
                ),
                data: (debts) {
                  final myDebts = debts.where((d) => d.type == DebtType.iOwe).toList();
                  final owedToMe = debts.where((d) => d.type == DebtType.owedToMe).toList();

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
                    children: [
                      // ── Hero Banner (Photo 2) ─────────────────────────────
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFC8E6C9)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.savings_rounded,
                                  color: Color(0xFF0D5C3A),
                                  size: 28,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Track Your Debts & Loans',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'Keep record of money you owe or money others owe you.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── 2 Action Cards in Row (Photo 2) ───────────────────
                      Row(
                        children: [
                          // Money I Owe
                          Expanded(
                            child: GestureDetector(
                              onTap: () => context.push('/debts/add?type=i_owe'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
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
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.payments_rounded,
                                        color: Color(0xFF0D5C3A),
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Money I Owe',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Add a debt',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Money Someone Owes Me
                          Expanded(
                            child: GestureDetector(
                              onTap: () => context.push('/debts/add?type=owed_to_me'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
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
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.group_rounded,
                                        color: Color(0xFF0D5C3A),
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Money Someone Owes Me',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Add a receivable',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // ── Section 1: My Debts (Photo 2) ─────────────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.format_list_bulleted_rounded, size: 20, color: Color(0xFF16A34A)),
                              SizedBox(width: 6),
                              Text(
                                'My Debts',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _showAllMyDebts = !_showAllMyDebts),
                            child: Row(
                              children: [
                                Text(
                                  _showAllMyDebts ? 'Show Less' : 'See All',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Icon(
                                  _showAllMyDebts ? Icons.keyboard_arrow_up_rounded : Icons.chevron_right_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      if (myDebts.isEmpty)
                        _EmptyDebtPlaceholder(text: 'No debts you owe recorded.')
                      else
                        Column(
                          children: (_showAllMyDebts ? myDebts : myDebts.take(5)).map((d) {
                            return _DebtListItem(
                              debt: d,
                              isIOwe: true,
                              onTap: () => context.push('/debts/${d.id}', extra: d),
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 20),

                      // ── Section 2: Money Owed to Me (Photo 2) ─────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.group_rounded, size: 20, color: Color(0xFF16A34A)),
                              SizedBox(width: 6),
                              Text(
                                'Money Owed to Me',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _showAllOwedToMe = !_showAllOwedToMe),
                            child: Row(
                              children: [
                                Text(
                                  _showAllOwedToMe ? 'Show Less' : 'See All',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Icon(
                                  _showAllOwedToMe ? Icons.keyboard_arrow_up_rounded : Icons.chevron_right_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      if (owedToMe.isEmpty)
                        _EmptyDebtPlaceholder(text: 'No money someone owes you recorded.')
                      else
                        Column(
                          children: (_showAllOwedToMe ? owedToMe : owedToMe.take(5)).map((d) {
                            return _DebtListItem(
                              debt: d,
                              isIOwe: false,
                              onTap: () => context.push('/debts/${d.id}', extra: d),
                            );
                          }).toList(),
                        ),
                        Column(
                          children: owedToMe.take(5).map((d) {
                            return _DebtListItem(
                              debt: d,
                              isIOwe: false,
                              onTap: () => context.push('/debts/${d.id}', extra: d),
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 20),

                      // ── Tips Card (Photo 2) ───────────────────────────────
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFDCFCE7)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.lightbulb_rounded, size: 18, color: AppColors.primary),
                                SizedBox(width: 8),
                                Text(
                                  'Tips',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _TipBullet('Keep track of your debts and receivables.'),
                            _TipBullet('Set reminders for due dates.'),
                            _TipBullet('Clear debts on time and collect what is yours.'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Add Record Button (Photo 2) ───────────────────────
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () => context.push('/debts/add'),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_rounded, color: Colors.white, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Add Record',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _TipBullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4, left: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: Color(0xFF166534), fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 11, color: Color(0xFF166534), height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

class _DebtListItem extends StatelessWidget {
  final Debt debt;
  final bool isIOwe;
  final VoidCallback onTap;

  const _DebtListItem({
    required this.debt,
    required this.isIOwe,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');
    final dueDateStr = debt.dueDate != null
        ? 'Due: ${DateFormat('MMM d, yyyy').format(debt.dueDate!)}'
        : 'No due date';

    final title = debt.note?.isNotEmpty == true ? debt.note! : (isIOwe ? 'Money Borrowed' : 'Money Lent');
    final party = isIOwe ? 'To: ${debt.personName}' : 'From: ${debt.personName}';

    // Status pill
    final isDueSoon = debt.dueDate != null &&
        debt.dueDate!.isBefore(DateTime.now().add(const Duration(days: 7))) &&
        !debt.isSettled;

    final badgeLabel = debt.isSettled ? 'Paid' : isDueSoon ? 'Due Soon' : 'Pending';
    final badgeBg = debt.isSettled
        ? const Color(0xFFDCFCE7)
        : isDueSoon
            ? const Color(0xFFFEE2E2)
            : const Color(0xFFDCFCE7);
    final badgeColor = debt.isSettled
        ? const Color(0xFF15803D)
        : isDueSoon
            ? const Color(0xFFDC2626)
            : const Color(0xFF15803D);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: isIOwe ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isIOwe ? Icons.credit_card_rounded : Icons.group_rounded,
            color: isIOwe ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
            size: 20,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              party,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.calendar_today_rounded, size: 10, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  dueDateStr,
                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${debt.currency} ${fmt.format(debt.remainingAmount)}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: isIOwe ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                badgeLabel,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: badgeColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDebtPlaceholder extends StatelessWidget {
  final String text;

  const _EmptyDebtPlaceholder({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
