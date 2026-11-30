import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

enum AccountType {
  cash('cash', 'Cash', Icons.payments_outlined, AppColors.income),
  bank(
    'bank',
    'Bank Account',
    Icons.account_balance_rounded,
    AppColors.primary,
  ),
  mobileMoney(
    'mobile_money',
    'Mobile Money',
    Icons.phone_android_rounded,
    AppColors.accentYellow,
  ),
  savings('savings', 'Savings Account', Icons.savings_outlined, Colors.purple);

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const AccountType(this.value, this.label, this.icon, this.color);

  static AccountType fromString(String typeStr) {
    switch (typeStr.toLowerCase()) {
      case 'cash':
        return AccountType.cash;
      case 'bank':
      case 'bank_account':
        return AccountType.bank;
      case 'mobile_money':
      case 'telebirr':
      case 'cbe_birr':
        return AccountType.mobileMoney;
      case 'savings':
      case 'savings_account':
        return AccountType.savings;
      default:
        return AccountType.bank;
    }
  }
}
