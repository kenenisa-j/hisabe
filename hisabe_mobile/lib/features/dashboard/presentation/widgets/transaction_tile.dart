import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/ethiopian_calendar.dart';
import '../../../settings/presentation/providers/regional_provider.dart';
import '../../../transactions/domain/models/transaction.dart';

class TransactionTile extends ConsumerWidget {
  final TransactionModel transaction;
  final bool showDivider;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.showDivider = true,
  });

  static _CategoryVisual _getVisual(String category, bool isIncome, bool isTransfer) {
    if (isTransfer) {
      return const _CategoryVisual(
        icon: Icons.swap_horiz_rounded,
        bg: Color(0xFFE0F2FE),
        fg: Color(0xFF2563EB),
      );
    }

    // Income transactions always render green, regardless of category name.
    if (isIncome) {
      final c = category.toLowerCase();
      if (c.contains('salary') || c.contains('wage')) {
        return const _CategoryVisual(
          icon: Icons.payments_rounded,
          bg: Color(0xFFDCFCE7),
          fg: Color(0xFF16A34A),
        );
      }
      if (c.contains('business') || c.contains('sales') || c.contains('freelance')) {
        return const _CategoryVisual(
          icon: Icons.storefront_rounded,
          bg: Color(0xFFDCFCE7),
          fg: Color(0xFF16A34A),
        );
      }
      if (c.contains('invest') || c.contains('dividend')) {
        return const _CategoryVisual(
          icon: Icons.trending_up_rounded,
          bg: Color(0xFFDCFCE7),
          fg: Color(0xFF059669),
        );
      }
      if (c.contains('gift') || c.contains('remit')) {
        return const _CategoryVisual(
          icon: Icons.card_giftcard_rounded,
          bg: Color(0xFFDCFCE7),
          fg: Color(0xFF16A34A),
        );
      }
      if (c.contains('rental') || c.contains('rent')) {
        return const _CategoryVisual(
          icon: Icons.apartment_rounded,
          bg: Color(0xFFDCFCE7),
          fg: Color(0xFF16A34A),
        );
      }
      if (c.contains('refund')) {
        return const _CategoryVisual(
          icon: Icons.replay_rounded,
          bg: Color(0xFFDCFCE7),
          fg: Color(0xFF16A34A),
        );
      }
      // Default income
      return const _CategoryVisual(
        icon: Icons.arrow_downward_rounded,
        bg: Color(0xFFDCFCE7),
        fg: Color(0xFF10B981),
      );
    }

    // Transfer
    final c = category.toLowerCase();
    if (c.contains('transfer')) {
      return const _CategoryVisual(
        icon: Icons.swap_horiz_rounded,
        bg: Color(0xFFE0F2FE),
        fg: Color(0xFF2563EB),
      );
    }

    // Expense categories
    if (c.contains('food') || c.contains('drink') || c.contains('dining') || c.contains('restaurant')) {
      return const _CategoryVisual(
        icon: Icons.restaurant_rounded,
        bg: Color(0xFFFFE4E4),
        fg: Color(0xFFEF4444),
      );
    }
    if (c.contains('transport') || c.contains('bus') || c.contains('fuel') || c.contains('car')) {
      return const _CategoryVisual(
        icon: Icons.directions_bus_rounded,
        bg: Color(0xFFE0F2FE),
        fg: Color(0xFF0284C7),
      );
    }
    if (c.contains('bill') || c.contains('util') || c.contains('electric') || c.contains('water')) {
      return const _CategoryVisual(
        icon: Icons.receipt_long_rounded,
        bg: Color(0xFFFEF3C7),
        fg: Color(0xFFD97706),
      );
    }
    if (c.contains('shopping') || c.contains('grocery') || c.contains('market') || c.contains('store')) {
      return const _CategoryVisual(
        icon: Icons.shopping_basket_rounded,
        bg: Color(0xFFF3E8FF),
        fg: Color(0xFFA855F7),
      );
    }
    if (c.contains('housing') || c.contains('rent')) {
      return const _CategoryVisual(
        icon: Icons.home_rounded,
        bg: Color(0xFFCCFBF1),
        fg: Color(0xFF0D9488),
      );
    }
    if (c.contains('health') || c.contains('medical') || c.contains('pharmacy')) {
      return const _CategoryVisual(
        icon: Icons.medical_services_rounded,
        bg: Color(0xFFFFE4E6),
        fg: Color(0xFFE11D48),
      );
    }
    if (c.contains('education') || c.contains('school') || c.contains('tuition')) {
      return const _CategoryVisual(
        icon: Icons.school_rounded,
        bg: Color(0xFFEEF2FF),
        fg: Color(0xFF4F46E5),
      );
    }
    if (c.contains('entertain') || c.contains('movie') || c.contains('sport')) {
      return const _CategoryVisual(
        icon: Icons.movie_rounded,
        bg: Color(0xFFFCE7F3),
        fg: Color(0xFFDB2777),
      );
    }
    if (c.contains('personal') || c.contains('care') || c.contains('beauty')) {
      return const _CategoryVisual(
        icon: Icons.spa_rounded,
        bg: Color(0xFFD1FAE5),
        fg: Color(0xFF059669),
      );
    }
    if (c.contains('gift')) {
      return const _CategoryVisual(
        icon: Icons.card_giftcard_rounded,
        bg: Color(0xFFEDE9FE),
        fg: Color(0xFF7C3AED),
      );
    }

    // Default expense
    return const _CategoryVisual(
      icon: Icons.arrow_upward_rounded,
      bg: Color(0xFFFFE4E4),
      fg: Color(0xFFEF4444),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tx = transaction;
    final currencyFormatter = NumberFormat('#,##0.00');
    final regional = ref.watch(regionalSettingsProvider);
    final s = AppStrings.of(regional.language);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDate = DateTime(tx.date.year, tx.date.month, tx.date.day);

    String dateLabel;
    if (txDate == today) {
      dateLabel = s.today;
    } else if (txDate == today.subtract(const Duration(days: 1))) {
      dateLabel = s.yesterday;
    } else {
      dateLabel = formatAppDate(tx.date, regional);
    }

    final accountName = tx.accountName ?? (tx.accountId.isNotEmpty ? tx.accountId : 'Cash');

    final isTransfer = tx.type == TransactionType.transfer;
    final isIncome = tx.isIncome && !isTransfer;
    final amountSign = isTransfer ? '' : (isIncome ? '+' : '-');
    final amountColor = isTransfer
        ? const Color(0xFF2563EB)
        : (isIncome ? const Color(0xFF10B981) : const Color(0xFFEF4444));
    final amountPrefix = isTransfer ? '⇄ ' : (isIncome ? '+ ' : '- ');
    final amountText = '$amountPrefix${tx.currency.isNotEmpty ? tx.currency : "ETB"} ${currencyFormatter.format(tx.amount.abs())}';

    final title = tx.displayPartyName;
    final hasCategory = tx.category.isNotEmpty && tx.category != 'General';

    final subtitle = hasCategory
        ? '$dateLabel • ${tx.category} • $accountName'
        : '$dateLabel • $accountName';

    final visual = _getVisual(tx.category, isIncome, isTransfer);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? const Color(0xFFF1F5F3) : const Color(0xFF111827);
    final subtitleColor = isDark ? const Color(0xFF94A89E) : const Color(0xFF6B7280);
    final dividerColor = isDark ? const Color(0xFF1F382D) : const Color(0xFFF1F5F9);
    final badgeBg = isDark ? visual.fg.withValues(alpha: 0.18) : visual.bg;

    return InkWell(
      onTap: () {
        context.push('/transactions/${tx.id}', extra: tx);
      },
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                // Category rounded badge
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(visual.icon, color: visual.fg, size: 23),
                ),
                const SizedBox(width: 14),

                // Title & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: subtitleColor,
                        ),
                      ),
                    ],
                  ),
                ),

                // Amount
                Text(
                  amountText,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: amountColor,
                  ),
                ),
              ],
            ),
          ),
          if (showDivider)
            Divider(height: 12, thickness: 0.7, color: dividerColor),
        ],
      ),
    );
  }
}

class _CategoryVisual {
  final IconData icon;
  final Color bg;
  final Color fg;

  const _CategoryVisual({
    required this.icon,
    required this.bg,
    required this.fg,
  });
}
