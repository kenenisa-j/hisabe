import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

class SummaryHeroCard extends StatelessWidget {
  final String title;
  final String amount;
  final String? subtitle;
  final Widget? trailingIcon;
  final Widget? bottomContent;

  const SummaryHeroCard({
    super.key,
    required this.title,
    required this.amount,
    this.subtitle,
    this.trailingIcon,
    this.bottomContent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              ?trailingIcon,
            ],
          ),
          const SizedBox(height: 8),
          Text(
            amount,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: const TextStyle(
                color: AppColors.income,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          if (bottomContent != null) ...[
            const SizedBox(height: 16),
            bottomContent!,
          ],
        ],
      ),
    );
  }
}
