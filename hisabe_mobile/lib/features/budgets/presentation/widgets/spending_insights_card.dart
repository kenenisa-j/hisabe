import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/budget_intelligence.dart';

class SpendingInsightsCard extends StatelessWidget {
  final List<SpendingInsight> insights;

  const SpendingInsightsCard({super.key, required this.insights});

  @override
  Widget build(BuildContext context) {
    if (insights.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          const Row(
            children: [
              Icon(
                Icons.insights_rounded,
                size: 20,
                color: Color(0xFF0284C7),
              ),
              SizedBox(width: 8),
              Text(
                'Spending Insights',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // List of insights
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: insights.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final insight = insights[index];
              return _InsightTile(insight: insight);
            },
          ),
        ],
      ),
    );
  }
}

class _InsightTile extends StatelessWidget {
  final SpendingInsight insight;

  const _InsightTile({required this.insight});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color iconColor;
    Color bgColor;

    switch (insight.type) {
      case InsightType.increase:
        icon = Icons.trending_up_rounded;
        iconColor = AppColors.expense;
        bgColor = const Color(0xFFFEF2F2);
        break;
      case InsightType.decrease:
        icon = Icons.trending_down_rounded;
        iconColor = AppColors.income;
        bgColor = const Color(0xFFECFDF5);
        break;
      case InsightType.topCategory:
        icon = Icons.pie_chart_outline_rounded;
        iconColor = const Color(0xFFF97316);
        bgColor = const Color(0xFFFFEDD5);
        break;
      case InsightType.avgSpending:
        icon = Icons.calendar_today_outlined;
        iconColor = const Color(0xFF0284C7);
        bgColor = const Color(0xFFE0F2FE);
        break;
      case InsightType.savingsRate:
        icon = Icons.savings_outlined;
        iconColor = AppColors.primaryLight;
        bgColor = const Color(0xFFDCFCE7);
        break;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  insight.description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
