import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/data/notifications_repository.dart';

class BudgetAlertsScreen extends ConsumerStatefulWidget {
  const BudgetAlertsScreen({super.key});

  @override
  ConsumerState<BudgetAlertsScreen> createState() => _BudgetAlertsScreenState();
}

class _BudgetAlertsScreenState extends ConsumerState<BudgetAlertsScreen> {
  // Alert Setting toggles
  bool _deadlineAlerts = true;
  bool _lowSavingsAlerts = true;
  bool _progressMilestones = true;
  bool _behindSchedule = true;
  bool _goalCompletion = true;

  // Reminder Settings
  String _reminderFreq = 'Weekly';
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);
  String _quietHoursStart = '10:00 PM';
  String _quietHoursEnd = '7:00 AM';

  // Notification Preferences
  bool _emailNotifications = true;
  bool _pushNotifications = true;
  bool _inAppNotifications = true;

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
              primary: AppColors.deepGreen, onPrimary: Colors.white),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _reminderTime = picked);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final initials = user?.name.isNotEmpty == true
        ? user!.name.trim().split(' ').map((p) => p.isNotEmpty ? p[0] : '').take(2).join().toUpperCase()
        : 'N';
    final unreadCount =
        ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 2;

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
                    const Text('Budget Alerts & Notifications',
                        style: TextStyle(
                            color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),

          // ── SCROLLABLE BODY ──────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── 1. Hero Smart Alerts Banner ──────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBF7F0),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFD4EFE0)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.notifications_active_rounded,
                            color: Color(0xFF107C41), size: 34),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Smart Alerts',
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F3E28))),
                              SizedBox(height: 2),
                              Text(
                                  'Stay on track with smart budget notifications.',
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

                  // ── 2. Alert Settings Section ────────────────────
                  _SectionTitle('Alert Settings'),
                  const SizedBox(height: 10),
                  _WhiteCard(
                    children: [
                      _AlertSwitchTile(
                        icon: Icons.calendar_month_rounded,
                        title: 'Budget Deadline Alerts',
                        subtitle: 'Get notified before your budget ends.',
                        value: _deadlineAlerts,
                        onChanged: (v) => setState(() => _deadlineAlerts = v),
                      ),
                      _divider,
                      _AlertSwitchTile(
                        icon: Icons.warning_amber_rounded,
                        title: 'Low Savings Alerts',
                        subtitle: 'Alert when your savings are low.',
                        value: _lowSavingsAlerts,
                        onChanged: (v) => setState(() => _lowSavingsAlerts = v),
                      ),
                      _divider,
                      _AlertSwitchTile(
                        icon: Icons.emoji_events_rounded,
                        title: 'Progress Milestones',
                        subtitle: 'Celebrate 25%, 50%, 75% progress.',
                        value: _progressMilestones,
                        onChanged: (v) => setState(() => _progressMilestones = v),
                      ),
                      _divider,
                      _AlertSwitchTile(
                        icon: Icons.trending_up_rounded,
                        title: 'Behind Schedule Alerts',
                        subtitle: "Know when you're spending too fast.",
                        value: _behindSchedule,
                        onChanged: (v) => setState(() => _behindSchedule = v),
                      ),
                      _divider,
                      _AlertSwitchTile(
                        icon: Icons.check_circle_rounded,
                        title: 'Goal Completion Notifications',
                        subtitle: 'Get notified when you reach your goal.',
                        value: _goalCompletion,
                        onChanged: (v) => setState(() => _goalCompletion = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── 3. Reminder Settings Section ─────────────────
                  _SectionTitle('Reminder Settings'),
                  const SizedBox(height: 10),
                  _WhiteCard(
                    children: [
                      // Reminder Frequency
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            _IconBox(icon: Icons.access_time_rounded),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Reminder Frequency',
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0F3E28))),
                                  Text('How often to remind you',
                                      style: TextStyle(
                                          fontSize: 11, color: Color(0xFF5B7E6D))),
                                ],
                              ),
                            ),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _reminderFreq,
                                isDense: true,
                                icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                    color: Color(0xFF0F3E28), size: 18),
                                items: ['Daily', 'Weekly', 'Monthly'].map((f) {
                                  return DropdownMenuItem(
                                      value: f,
                                      child: Text(f,
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0F3E28))));
                                }).toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _reminderFreq = v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      _divider,
                      // Reminder Time
                      InkWell(
                        onTap: _pickReminderTime,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              _IconBox(icon: Icons.wb_sunny_outlined),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Reminder Time',
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F3E28))),
                                    Text('When to send reminders',
                                        style: TextStyle(
                                            fontSize: 11, color: Color(0xFF5B7E6D))),
                                  ],
                                ),
                              ),
                              Text(_reminderTime.format(context),
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F3E28))),
                              const SizedBox(width: 4),
                              const Icon(Icons.keyboard_arrow_down_rounded,
                                  color: Color(0xFF64748B), size: 18),
                            ],
                          ),
                        ),
                      ),
                      _divider,
                      // Quiet Hours
                      InkWell(
                        onTap: () {},
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              _IconBox(icon: Icons.bedtime_outlined),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Quiet Hours',
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F3E28))),
                                    Text("Don't send notifications during this time",
                                        style: TextStyle(
                                            fontSize: 11, color: Color(0xFF5B7E6D))),
                                  ],
                                ),
                              ),
                              Text('$_quietHoursStart – $_quietHoursEnd',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F3E28))),
                              const SizedBox(width: 4),
                              const Icon(Icons.keyboard_arrow_down_rounded,
                                  color: Color(0xFF64748B), size: 18),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── 4. Notification Preferences ──────────────────
                  _SectionTitle('Notification Preferences'),
                  const SizedBox(height: 10),
                  _WhiteCard(
                    children: [
                      _AlertSwitchTile(
                        icon: Icons.email_outlined,
                        title: 'Email Notifications',
                        subtitle: 'Get alerts via email',
                        value: _emailNotifications,
                        onChanged: (v) => setState(() => _emailNotifications = v),
                      ),
                      _divider,
                      _AlertSwitchTile(
                        icon: Icons.notifications_rounded,
                        title: 'Push Notifications',
                        subtitle: 'Receive alerts on your device',
                        value: _pushNotifications,
                        onChanged: (v) => setState(() => _pushNotifications = v),
                      ),
                      _divider,
                      _AlertSwitchTile(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'In-App Notifications',
                        subtitle: 'See alerts in the app',
                        value: _inAppNotifications,
                        onChanged: (v) => setState(() => _inAppNotifications = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── 5. Recent Alerts ─────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _SectionTitle('Recent Alerts'),
                      TextButton(
                        onPressed: () => context.push('/notifications'),
                        child: const Text('See All >',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF107C41))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _RecentAlertTile(
                    icon: Icons.check_circle_rounded,
                    iconColor: const Color(0xFF107C41),
                    iconBg: const Color(0xFFD8F3DC),
                    title: 'Goal Milestone: 50% reached!',
                    subtitle: 'Your Food Savings Goal is 50% complete.',
                    timeLabel: '2h ago',
                    timeColor: const Color(0xFF1E7B4D),
                    timeBg: const Color(0xFFD8F3DC),
                  ),
                  const SizedBox(height: 10),
                  _RecentAlertTile(
                    icon: Icons.warning_amber_rounded,
                    iconColor: const Color(0xFFD97706),
                    iconBg: const Color(0xFFFEF3C7),
                    title: 'Low Savings Alert',
                    subtitle: 'Your Transport Goal is below 20%.',
                    timeLabel: '1 day ago',
                    timeColor: const Color(0xFFD97706),
                    timeBg: const Color(0xFFFEF3C7),
                  ),
                  const SizedBox(height: 10),
                  _RecentAlertTile(
                    icon: Icons.calendar_month_rounded,
                    iconColor: const Color(0xFF1E5BB0),
                    iconBg: const Color(0xFFE3F0FF),
                    title: 'Upcoming Deadline',
                    subtitle: 'Your Monthly Expenses budget ends in 3 days.',
                    timeLabel: '2 days ago',
                    timeColor: const Color(0xFF1E5BB0),
                    timeBg: const Color(0xFFE3F0FF),
                  ),
                  const SizedBox(height: 18),

                  // ── 6. Tip Card ──────────────────────────────────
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
                                'Turn on the alerts you need to stay on track and reach your financial goals.',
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
        ],
      ),
    );
  }
}

Widget get _divider =>
    const Divider(height: 1, indent: 60, color: Color(0xFFEDF2F0));

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) => Text(title,
      style: const TextStyle(
          fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F3E28)));
}

class _WhiteCard extends StatelessWidget {
  final List<Widget> children;
  const _WhiteCard({required this.children});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFD4E0D9)),
        ),
        child: Column(children: children),
      );
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  const _IconBox({required this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: const Color(0xFF1E8A52), size: 20),
      );
}

class _AlertSwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _AlertSwitchTile(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: const Color(0xFF1E8A52), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F3E28))),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF5B7E6D), height: 1.25)),
                ],
              ),
            ),
            Switch(
              value: value,
              activeColor: Colors.white,
              activeTrackColor: const Color(0xFF107C41),
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: const Color(0xFFCBD5E1),
              onChanged: onChanged,
            ),
          ],
        ),
      );
}

class _RecentAlertTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String timeLabel;
  final Color timeColor;
  final Color timeBg;
  const _RecentAlertTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.timeColor,
    required this.timeBg,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5ECE8)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F3E28))),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF5B7E6D))),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration:
                  BoxDecoration(color: timeBg, borderRadius: BorderRadius.circular(8)),
              child: Text(timeLabel,
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.bold, color: timeColor)),
            ),
          ],
        ),
      );
}
