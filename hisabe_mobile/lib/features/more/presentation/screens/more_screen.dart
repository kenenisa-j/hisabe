import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/data/notifications_repository.dart';

class MoreScreen extends ConsumerStatefulWidget {
  const MoreScreen({super.key});

  @override
  ConsumerState<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends ConsumerState<MoreScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Sign Out',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Are you sure you want to sign out of HISABE?',
          style: TextStyle(color: Color(0xFF64748B)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(authNotifierProvider.notifier).signOut();
      if (mounted) {
        context.go('/sign-in');
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider).valueOrNull ?? [];
    final unreadCount = notifications.where((n) => !n.isRead).length;

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF07110D) : AppColors.background;
    final textPrimary = isDark ? const Color(0xFFF1F5F3) : AppColors.textPrimary;
    final textSecondary = isDark ? const Color(0xFF94A89E) : AppColors.textSecondary;
    final searchBg = isDark ? const Color(0xFF13261E) : const Color(0xFFF1F5F9);
    final searchBorder = isDark ? const Color(0xFF1F382D) : const Color(0xFFE2E8F0);

    return Scaffold(
      backgroundColor: bgColor,
      body: Column(
        children: [
          // ── Curved Top Header (Photo 1) ───────────────────────────────────
          _TopHeader(
            unreadCount: unreadCount,
            onBellTap: () => context.push('/notifications'),
          ),

          // ── Subheader & Search Bar ────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'More Features',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'Find and use all HISABE features here',
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Search Features Pill
                Container(
                  width: 126,
                  height: 36,
                  decoration: BoxDecoration(
                    color: searchBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: searchBorder),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                    style: TextStyle(fontSize: 12, color: textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      hintStyle: TextStyle(fontSize: 11, color: textSecondary),
                      prefixIcon: Icon(Icons.search_rounded, size: 16, color: textSecondary),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Categorized Sections (Photo 1) ────────────────────────────────
          Expanded(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
              children: [
                // 1. Financial Management (3 items)
                _FeatureSection(
                  sectionTitle: 'Financial Management',
                  sectionSubtitle: 'Manage your money and accounts',
                  itemCountText: '3 items',
                  icon: Icons.account_balance_wallet_rounded,
                  searchQuery: _searchQuery,
                  items: [
                    _FeatureTileData(
                      title: 'Accounts',
                      subtitle: 'View and manage your accounts',
                      icon: Icons.account_balance_rounded,
                      onTap: () => context.push('/accounts'),
                    ),
                    _FeatureTileData(
                      title: 'Debts & Loans',
                      subtitle: 'Track what you owe or are owed',
                      icon: Icons.handshake_rounded,
                      onTap: () => context.push('/debts'),
                    ),
                    _FeatureTileData(
                      title: 'Savings Goals',
                      subtitle: 'Save for your goals',
                      icon: Icons.savings_rounded,
                      onTap: () => context.push('/savings'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 2. Planning (3 items)
                _FeatureSection(
                  sectionTitle: 'Planning',
                  sectionSubtitle: 'Plan your finances better',
                  itemCountText: '3 items',
                  icon: Icons.calendar_month_rounded,
                  searchQuery: _searchQuery,
                  items: [
                    _FeatureTileData(
                      title: 'Budgets',
                      subtitle: 'Set spending limits',
                      icon: Icons.pie_chart_rounded,
                      onTap: () => context.push('/budgets'),
                    ),
                    _FeatureTileData(
                      title: 'Reminders',
                      subtitle: 'Get notified on due dates',
                      icon: Icons.notifications_active_rounded,
                      onTap: () => context.push('/reminders'),
                    ),
                    _FeatureTileData(
                      title: 'Recurring\nTransactions',
                      subtitle: 'Automate payments',
                      icon: Icons.event_repeat_rounded,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Recurring Transactions feature is coming soon!'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 3. Automation (2 items)
                _FeatureSection(
                  sectionTitle: 'Automation',
                  sectionSubtitle: 'Save time with smart tools',
                  itemCountText: '2 items',
                  icon: Icons.settings_suggest_rounded,
                  searchQuery: _searchQuery,
                  items: [
                    _FeatureTileData(
                      title: 'Bank SMS',
                      subtitle: 'Import bank transactions from SMS',
                      icon: Icons.mark_email_read_rounded,
                      onTap: () => context.push('/bank-sms-tab'),
                    ),
                    _FeatureTileData(
                      title: 'Import Transactions',
                      subtitle: 'Add transactions from other sources',
                      icon: Icons.download_rounded,
                      onTap: () => context.push('/bank-sms-sync/import'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 4. Analysis (2 items)
                _FeatureSection(
                  sectionTitle: 'Analysis',
                  sectionSubtitle: 'Understand your money',
                  itemCountText: '2 items',
                  icon: Icons.bar_chart_rounded,
                  searchQuery: _searchQuery,
                  items: [
                    _FeatureTileData(
                      title: 'Reports',
                      subtitle: 'View detailed reports',
                      icon: Icons.description_rounded,
                      onTap: () => context.push('/reports/overview'),
                    ),
                    _FeatureTileData(
                      title: 'Financial Insights',
                      subtitle: 'Get useful tips and insights',
                      icon: Icons.lightbulb_rounded,
                      onTap: () => context.push('/insights-tab'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 5. Personal (3 items)
                _FeatureSection(
                  sectionTitle: 'Personal',
                  sectionSubtitle: 'Your account and preferences',
                  itemCountText: '3 items',
                  icon: Icons.person_rounded,
                  searchQuery: _searchQuery,
                  items: [
                    _FeatureTileData(
                      title: 'Profile',
                      subtitle: 'View and edit your profile',
                      icon: Icons.person_outline_rounded,
                      onTap: () => context.push('/settings/profile'),
                    ),
                    _FeatureTileData(
                      title: 'Settings',
                      subtitle: 'Customize your app',
                      icon: Icons.settings_outlined,
                      onTap: () => context.push('/settings'),
                    ),
                    _FeatureTileData(
                      title: 'Security',
                      subtitle: 'Keep your account safe',
                      icon: Icons.security_rounded,
                      onTap: () => context.push('/settings/security'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 6. Help & Support (2 items)
                _FeatureSection(
                  sectionTitle: 'Help & Guide',
                  sectionSubtitle: 'Guides, feedback and support',
                  itemCountText: '2 items',
                  icon: Icons.help_outline_rounded,
                  searchQuery: _searchQuery,
                  items: [
                    _FeatureTileData(
                      title: 'Feedback',
                      subtitle: 'Share your ideas & report issues',
                      icon: Icons.feedback_outlined,
                      onTap: () => context.push('/feedback'),
                    ),
                    _FeatureTileData(
                      title: 'How to Use HISABE',
                      subtitle: 'Interactive guide & principles',
                      icon: Icons.school_rounded,
                      onTap: () => context.push('/how-it-works'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Prominent Sign Out Button ────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                      side: const BorderSide(
                        color: Color(0xFFEF4444),
                        width: 1.2,
                      ),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 20),
                    label: const Text(
                      'Sign Out of HISABE',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () => _handleLogout(context),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top Header with Curved Brand Background ──────────────────────────────────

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

              // Bell Icon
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

// ── Feature Section Container (Photo 1) ──────────────────────────────────────

class _FeatureTileData {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  _FeatureTileData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
}

class _FeatureSection extends StatelessWidget {
  final String sectionTitle;
  final String sectionSubtitle;
  final String itemCountText;
  final IconData icon;
  final String searchQuery;
  final List<_FeatureTileData> items;

  const _FeatureSection({
    required this.sectionTitle,
    required this.sectionSubtitle,
    required this.itemCountText,
    required this.icon,
    required this.searchQuery,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = searchQuery.isEmpty
        ? items
        : items.where((it) {
            return it.title.toLowerCase().contains(searchQuery) ||
                it.subtitle.toLowerCase().contains(searchQuery);
          }).toList();

    if (filtered.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0E1D17) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF1F382D) : const Color(0xFFDCFCE7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primary, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sectionTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark ? const Color(0xFFF1F5F3) : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      sectionSubtitle,
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? const Color(0xFF94A89E) : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Text(
                    itemCountText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFF94A89E) : AppColors.textSecondary,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: isDark ? const Color(0xFF94A89E) : AppColors.textSecondary,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Cards Row (Photo 1)
          Row(
            children: filtered.map((item) {
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(
                    right: item == filtered.last ? 0 : 8,
                  ),
                  child: _FeatureCard(item: item),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final _FeatureTileData item;

  const _FeatureCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF13261E) : Colors.white;
    final titleColor = isDark ? const Color(0xFFF1F5F3) : AppColors.textPrimary;
    final subColor = isDark ? const Color(0xFF94A89E) : AppColors.textSecondary;
    final iconColor = isDark ? const Color(0xFF34D399) : AppColors.primary;
    final borderColor = isDark ? const Color(0xFF1F382D) : Colors.transparent;

    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 110),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.02),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, color: iconColor, size: 26),
            const SizedBox(height: 6),
            Text(
              item.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: titleColor,
                height: 1.15,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 3),
            Text(
              item.subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9,
                color: subColor,
                height: 1.15,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
