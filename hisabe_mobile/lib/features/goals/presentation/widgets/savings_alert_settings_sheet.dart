import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/savings_repository.dart';
import '../../domain/models/savings_alert_settings.dart';

class SavingsAlertSettingsSheet extends ConsumerStatefulWidget {
  final String goalId;
  final SavingsGoalAlertSettingsModel initialSettings;

  const SavingsAlertSettingsSheet({
    super.key,
    required this.goalId,
    required this.initialSettings,
  });

  static Future<void> show(
    BuildContext context, {
    required String goalId,
    required SavingsGoalAlertSettingsModel initialSettings,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SavingsAlertSettingsSheet(
        goalId: goalId,
        initialSettings: initialSettings,
      ),
    );
  }

  @override
  ConsumerState<SavingsAlertSettingsSheet> createState() =>
      _SavingsAlertSettingsSheetState();
}

class _SavingsAlertSettingsSheetState extends ConsumerState<SavingsAlertSettingsSheet> {
  late bool _milestones;
  late bool _reminders;
  late bool _behindSchedule;
  late bool _deadlines;
  late TimeOfDay _reminderTime;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _milestones = widget.initialSettings.milestoneAlertsEnabled;
    _reminders = widget.initialSettings.contributionRemindersEnabled;
    _behindSchedule = widget.initialSettings.behindScheduleAlertsEnabled;
    _deadlines = widget.initialSettings.deadlineWarningsEnabled;
    _reminderTime = TimeOfDay(
      hour: widget.initialSettings.reminderHour,
      minute: widget.initialSettings.reminderMinute,
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (picked != null) {
      setState(() => _reminderTime = picked);
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    final updated = widget.initialSettings.copyWith(
      milestoneAlertsEnabled: _milestones,
      contributionRemindersEnabled: _reminders,
      behindScheduleAlertsEnabled: _behindSchedule,
      deadlineWarningsEnabled: _deadlines,
      reminderHour: _reminderTime.hour,
      reminderMinute: _reminderTime.minute,
    );

    await ref.read(savingsRepositoryProvider).updateGoalAlertSettings(updated);
    ref.invalidate(goalAlertSettingsProvider(widget.goalId));

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alert preferences updated'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                Icon(Icons.notifications_active_outlined, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'Savings Alerts & Reminders',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Milestone Alerts Toggle
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Milestone Alerts (25%, 50%, 75%, 100%)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: const Text('Notify when your savings cross progress thresholds',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              value: _milestones,
              activeColor: AppColors.primary,
              onChanged: (val) => setState(() => _milestones = val),
            ),
            const Divider(),

            // Contribution Reminders Toggle
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Contribution Reminders',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: const Text('Alert when your scheduled contribution is due',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              value: _reminders,
              activeColor: AppColors.primary,
              onChanged: (val) => setState(() => _reminders = val),
            ),
            const Divider(),

            // Behind Schedule Alerts Toggle
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Behind-Schedule Warnings',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: const Text('Receive catch-up suggestions when falling behind',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              value: _behindSchedule,
              activeColor: AppColors.primary,
              onChanged: (val) => setState(() => _behindSchedule = val),
            ),
            const Divider(),

            // Deadline Warning Toggle
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Upcoming Deadline Alerts',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: const Text('Warn when deadline is 7 days away and target is pending',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              value: _deadlines,
              activeColor: AppColors.primary,
              onChanged: (val) => setState(() => _deadlines = val),
            ),
            const Divider(),

            // Reminder Time Picker
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Preferred Alert Time',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: const Text('Notifications will sound around this hour (respects quiet hours)',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              trailing: ActionChip(
                label: Text(_reminderTime.format(context),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                onPressed: _pickTime,
              ),
            ),
            const SizedBox(height: 20),

            // Save Button
            ElevatedButton(
              onPressed: _isSaving ? null : _saveSettings,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Save Alert Preferences',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
