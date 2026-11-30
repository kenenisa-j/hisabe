import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../../notifications/domain/models/app_notification.dart';
import '../../../settings/data/profile_repository.dart';
import '../../../settings/presentation/providers/regional_provider.dart';
import '../../../../shared/widgets/app_user_avatar.dart';

class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key});

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good morning,';
    if (hour >= 12 && hour < 17) return 'Good afternoon,';
    if (hour >= 17 && hour < 21) return 'Good evening,';
    return 'Good night,';
  }

  void _showNotificationsSheet(
    BuildContext context,
    WidgetRef ref,
    List<AppNotification> notifications,
  ) {
    // Auto-mark all as read when the user opens the notifications panel
    ref.read(notificationsProvider.notifier).markAllAsRead(
      notifications.map((n) => n.id),
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Consumer(
          builder: (context, ref, child) {
            final currentNotifications =
                ref.watch(notificationsProvider).valueOrNull ?? notifications;
            final unreadList = currentNotifications
                .where((n) => !n.isRead)
                .toList();

            return SafeArea(
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.75,
                ),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Notifications',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (unreadList.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0D7847)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${unreadList.length}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0D7847),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Row(
                          children: [
                            if (unreadList.isNotEmpty)
                              TextButton(
                                onPressed: () {
                                  ref
                                      .read(notificationsProvider.notifier)
                                      .markAllAsRead(
                                        currentNotifications.map((n) => n.id),
                                      );
                                },
                                child: const Text(
                                  'Mark all read',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0D7847),
                                  ),
                                ),
                              ),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                                context.push('/notifications');
                              },
                              child: const Text(
                                'View all',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0D7847),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (currentNotifications.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 36.0),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                Icons.notifications_none_rounded,
                                size: 44,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'No new notifications',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'You are all caught up!',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: currentNotifications.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final notif = currentNotifications[index];
                            final isWarning = notif.type == 'warning';
                            final isSuccess = notif.type == 'success';

                            final bgColor = notif.isRead
                                ? const Color(0xFFF1F5F9)
                                : (isWarning
                                      ? const Color(0xFFFEF9C3)
                                      : isSuccess
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFEFF6FF));

                            final iconColor = notif.isRead
                                ? const Color(0xFF94A3B8)
                                : (isWarning
                                      ? const Color(0xFFD97706)
                                      : isSuccess
                                      ? const Color(0xFF16A34A)
                                      : const Color(0xFF2563EB));

                            final iconData = isWarning
                                ? Icons.warning_amber_rounded
                                : isSuccess
                                ? Icons.check_circle_rounded
                                : Icons.info_outline_rounded;

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 0,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: bgColor,
                                child: Icon(iconData, color: iconColor),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      notif.title,
                                      style: TextStyle(
                                        fontWeight: notif.isRead
                                            ? FontWeight.normal
                                            : FontWeight.bold,
                                        color: notif.isRead
                                            ? const Color(0xFF64748B)
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  if (!notif.isRead)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      margin: const EdgeInsets.only(left: 6),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF16A34A),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Text(
                                notif.description,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: notif.isRead
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF475569),
                                ),
                              ),
                              trailing: Text(
                                DateFormat.MMMd().format(notif.timestamp),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                              onTap: () {
                                ref
                                    .read(notificationsProvider.notifier)
                                    .markAsRead(notif.id);
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final user = FirebaseAuth.instance.currentUser;
    final profileName = profileAsync.valueOrNull?.name;
    final fullName =
        (profileName != null &&
            profileName.trim().isNotEmpty &&
            profileName != 'User')
        ? profileName.trim()
        : (user?.displayName ?? user?.email?.split('@').first ?? 'User');
    final firstName = fullName.split(' ').first;

    final notificationsAsync = ref.watch(notificationsProvider);
    final notifications = notificationsAsync.valueOrNull ?? [];
    final unreadCount = notifications.where((n) => !n.isRead).length;
    final hasUnread = unreadCount > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Top Brand & Profile Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // HISABE Logo & Name
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.eco_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'HISABE',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),

            // Notification Bell + Avatar
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dynamic Notification bell with badge count
                GestureDetector(
                  onTap: () =>
                      _showNotificationsSheet(context, ref, notifications),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      if (hasUnread)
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
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              '${unreadCount > 9 ? "9+" : unreadCount}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Avatar (tappable to Profile)
                const AppUserAvatar(size: 40),
              ],
            ),
          ],
        ),

        const SizedBox(height: 16),

        // 2. Greeting & Subtitle
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.push('/settings/profile'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, $firstName!',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                AppStrings.of(ref.watch(regionalSettingsProvider).language).financialOverview,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
