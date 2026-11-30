import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../domain/models/reminder.dart';
import '../providers/reminder_provider.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  int _selectedTabIndex = 0; // 0: Upcoming, 1: Done

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final initials = user?.name.isNotEmpty == true
        ? user!.name
            .trim()
            .split(' ')
            .map((p) => p.isNotEmpty ? p[0] : '')
            .take(2)
            .join()
            .toUpperCase()
        : 'JD';
    final unreadCount =
        ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 0;
    final remindersAsync = ref.watch(remindersProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F5),
      body: Column(
        children: [
          // ── Curved Deep Green Header ───────────────────────────
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              left: 20,
              right: 20,
              bottom: 22,
            ),
            decoration: const BoxDecoration(
              color: AppColors.deepGreen,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                // Top row with HISABE brand & notifications / profile
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/icons/logo.png',
                          width: 28,
                          height: 28,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.eco,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'HISABE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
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
                      ],
                    ),
                    Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.notifications_none_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                              onPressed: () => context.push('/notifications'),
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                right: 6,
                                top: 6,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.redAccent,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    '$unreadCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => context.push('/profile'),
                          child: CircleAvatar(
                            radius: 17,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            child: Text(
                              initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Title & Action Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        InkWell(
                          onTap: () => context.pop(),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Text(
                          'Reminders',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () => context.push('/reminders/add'),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Body ───────────────────────────────────────────────
          Expanded(
            child: RefreshIndicator(
              color: AppColors.deepGreen,
              onRefresh: () async => ref.invalidate(remindersProvider),
              child: remindersAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.deepGreen),
                ),
                error: (err, _) => Center(
                  child: Text('Error loading reminders: $err'),
                ),
                data: (allReminders) {
                  final upcoming =
                      allReminders.where((r) => r.isUpcoming).toList();
                  final completed =
                      allReminders.where((r) => r.isCompleted).toList();

                  final currentList =
                      _selectedTabIndex == 0 ? upcoming : completed;

                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                    children: [
                      // Segmented Pills Row
                      Row(
                        children: [
                          Expanded(
                            child: _buildFilterChip(
                              'Upcoming (${upcoming.length})',
                              0,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildFilterChip(
                              'Done (${completed.length})',
                              1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Reminders List
                      if (currentList.isEmpty)
                        _EmptyRemindersView(isUpcomingTab: _selectedTabIndex == 0)
                      else
                        ...currentList.map(
                          (reminder) => _ReminderCard(reminder: reminder),
                        ),

                      const SizedBox(height: 12),

                      // Stay on Track Banner (Reference: image 1 column 6 bottom)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFC8E6C9),
                            width: 1,
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.verified_user_rounded,
                              color: AppColors.deepGreen,
                              size: 24,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Stay on track with your reminders!',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1B4332),
                                ),
                              ),
                            ),
                          ],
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

  Widget _buildFilterChip(String label, int index) {
    final isSelected = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTabIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFD8F3DC) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF74C69D)
                : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isSelected
                  ? const Color(0xFF1B4332)
                  : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReminderCard extends ConsumerWidget {
  final ReminderModel reminder;

  const _ReminderCard({required this.reminder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fmtDate = DateFormat('MMM d, h:mm a');
    final isOverdue = reminder.isOverdue;

    // Icon & color styling according to reminder type
    IconData typeIcon = Icons.notifications_rounded;
    Color iconBg = const Color(0xFFE0F2FE);
    Color iconColor = const Color(0xFF0284C7);

    if (reminder.type == ReminderType.bill) {
      typeIcon = Icons.calendar_today_rounded;
      iconBg = const Color(0xFFE0F2FE);
      iconColor = const Color(0xFF0284C7);
    } else if (reminder.type == ReminderType.income) {
      typeIcon = Icons.account_balance_wallet_rounded;
      iconBg = const Color(0xFFDCFCE7);
      iconColor = const Color(0xFF16A34A);
    } else if (reminder.type == ReminderType.loan || reminder.type == ReminderType.debt) {
      typeIcon = Icons.handshake_outlined;
      iconBg = const Color(0xFFFEE2E2);
      iconColor = const Color(0xFFDC2626);
    } else if (reminder.type == ReminderType.dailyExpense) {
      typeIcon = Icons.edit_calendar_rounded;
      iconBg = const Color(0xFFFEF3C7);
      iconColor = const Color(0xFFD97706);
    }

    return Dismissible(
      key: ValueKey(reminder.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) {
        ref.read(reminderControllerProvider.notifier).deleteReminder(reminder.id);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isOverdue
                ? const Color(0xFFFECDD3)
                : const Color(0xFFE2E8F0),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left colored box icon
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(typeIcon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),

            // Title & DateTime
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reminder.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: reminder.isCompleted
                          ? Colors.grey
                          : const Color(0xFF1E293B),
                      decoration: reminder.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        fmtDate.format(reminder.scheduledAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: isOverdue ? AppColors.expense : const Color(0xFF64748B),
                          fontWeight: isOverdue ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                      if (reminder.repeatFrequency != RepeatFrequency.none) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            reminder.repeatFrequency.label,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF475569),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Right Bell / Complete Action
            InkWell(
              onTap: () {
                ref
                    .read(reminderControllerProvider.notifier)
                    .toggleCompleted(reminder.id, !reminder.isCompleted);
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: reminder.isCompleted
                      ? const Color(0xFFD8F3DC)
                      : const Color(0xFFFFFBEB),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  reminder.isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.notifications_active_rounded,
                  color: reminder.isCompleted
                      ? AppColors.deepGreen
                      : const Color(0xFFF59E0B),
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyRemindersView extends StatelessWidget {
  final bool isUpcomingTab;

  const _EmptyRemindersView({required this.isUpcomingTab});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5E9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_off_outlined,
              size: 40,
              color: AppColors.deepGreen,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isUpcomingTab ? 'No upcoming reminders' : 'No completed reminders yet',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1B4332),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isUpcomingTab
                ? 'Tap the + button above to schedule your first reminder.'
                : 'Completed reminders will show up here.',
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
