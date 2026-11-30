import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/period_filter.dart';

class SummaryHeroCard extends StatefulWidget {
  final FinancialSummary summary;

  const SummaryHeroCard({super.key, required this.summary});

  @override
  State<SummaryHeroCard> createState() => _SummaryHeroCardState();
}

class _SummaryHeroCardState extends State<SummaryHeroCard> {
  bool _balanceVisible = false;

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
      symbol: 'ETB ',
      decimalDigits: 2,
    );

    final displayBalance = widget.summary.totalBalance;
    final changePercent = widget.summary.incomeChangePercent;
    final isPositive = (changePercent ?? 0) >= 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0A4F30),
            Color(0xFF0D5C3A),
            Color(0xFF0F6E45),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A4F30).withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Wallet badge + "Your Money Left" + Eye toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Your Money Left',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      _balanceVisible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: Colors.white.withValues(alpha: 0.85),
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _balanceVisible = !_balanceVisible),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    Icons.bar_chart_rounded,
                    color: Colors.white.withValues(alpha: 0.65),
                    size: 20,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Main Balance text
          Text(
            _balanceVisible
                ? currencyFormatter.format(displayBalance)
                : 'ETB ••••••',
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.8,
            ),
          ),

          const SizedBox(height: 10),

          // Trend Row / Subtitle
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive
                          ? Icons.arrow_outward_rounded
                          : Icons.south_east_rounded,
                      color: const Color(0xFF6EE7B7),
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      changePercent != null && changePercent != 0
                          ? 'This Month: ${isPositive ? "+" : ""}${changePercent.toStringAsFixed(0)}%'
                          : 'This Month: ${widget.summary.totalIncome >= widget.summary.totalExpense ? "+" : "-"}ETB ${NumberFormat("#,##0").format((widget.summary.totalIncome - widget.summary.totalExpense).abs())}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6EE7B7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
