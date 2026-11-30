import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../core/localization/app_strings.dart';
import '../../features/settings/presentation/providers/regional_provider.dart';

class AppNavigationShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const AppNavigationShell({super.key, required this.navigationShell});

  void _onTapTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = navigationShell.currentIndex;
    final lang = ref.watch(regionalSettingsProvider).language;
    final s = AppStrings.of(lang);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBg = isDark ? const Color(0xFF0E1D17) : Colors.white;
    final navBorder = isDark
        ? const Color(0xFF1F382D)
        : const Color(0xFFE2E8F0);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: navBg,
          border: Border(top: BorderSide(color: navBorder, width: 0.8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
              blurRadius: 16,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // 0. Home
                _buildNavItem(
                  context: context,
                  index: 0,
                  current: current,
                  icon: Icons.home_rounded,
                  outlinedIcon: Icons.home_outlined,
                  label: s.navHome,
                ),

                // 1. Transactions
                _buildNavItem(
                  context: context,
                  index: 1,
                  current: current,
                  icon: Icons.swap_horiz_rounded,
                  outlinedIcon: Icons.swap_horiz_rounded,
                  label: s.navTransactions,
                ),

                // 2. Bank SMS (Prominent Center Button)
                _buildCenterScannerItem(
                  context: context,
                  index: 2,
                  current: current,
                  label: s.navBankSms,
                ),

                // 3. Insights
                _buildNavItem(
                  context: context,
                  index: 3,
                  current: current,
                  icon: Icons.bar_chart_rounded,
                  outlinedIcon: Icons.bar_chart_outlined,
                  label: s.navInsights,
                ),

                // 4. More
                _buildNavItem(
                  context: context,
                  index: 4,
                  current: current,
                  icon: Icons.grid_view_rounded,
                  outlinedIcon: Icons.grid_view_outlined,
                  label: s.navMore,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required int index,
    required int current,
    required IconData icon,
    required IconData outlinedIcon,
    required String label,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = current == index;
    final color = isSelected
        ? AppColors.primary
        : (isDark ? const Color(0xFF94A89E) : AppColors.textSecondary);

    return Expanded(
      child: InkWell(
        onTap: () => _onTapTab(index),
        splashColor: AppColors.primary.withValues(alpha: 0.1),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isSelected ? icon : outlinedIcon, color: color, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterScannerItem({
    required BuildContext context,
    required int index,
    required int current,
    required String label,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = current == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => _onTapTab(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(
                      alpha: isDark ? 0.2 : 0.35,
                    ),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.document_scanner_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? AppColors.primary
                    : (isDark
                          ? const Color(0xFF94A89E)
                          : AppColors.textSecondary),
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
