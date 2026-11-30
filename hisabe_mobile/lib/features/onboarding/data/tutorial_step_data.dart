import 'package:flutter/material.dart';

class CorePrincipleItem {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String description;

  const CorePrincipleItem({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.description,
  });
}

class TutorialInstructionStep {
  final int stepNumber;
  final String title;
  final String description;
  final IconData? actionIcon;

  const TutorialInstructionStep({
    required this.stepNumber,
    required this.title,
    required this.description,
    this.actionIcon,
  });
}

class TutorialStep {
  final int number;
  final String badgeText;
  final IconData badgeIcon;
  final String title;
  final String subtitle;
  final List<TutorialInstructionStep> instructions;
  final String tip;
  final String tryActionLabel;
  final String tryActionRoute;

  const TutorialStep({
    required this.number,
    required this.badgeText,
    required this.badgeIcon,
    required this.title,
    required this.subtitle,
    required this.instructions,
    required this.tip,
    required this.tryActionLabel,
    required this.tryActionRoute,
  });
}

class TutorialData {
  static const List<CorePrincipleItem> corePrinciples = [
    CorePrincipleItem(
      icon: Icons.lock_outline_rounded,
      iconColor: Color(0xFF10B981),
      iconBgColor: Color(0xFFDCFCE7),
      title: 'Your Bank Password Stays Private',
      description: 'HISABE never asks for your bank password, PIN, or login credentials. Your money stays securely in your bank.',
    ),
    CorePrincipleItem(
      icon: Icons.edit_note_rounded,
      iconColor: Color(0xFF3B82F6),
      iconBgColor: Color(0xFFDBEAFE),
      title: 'Record Your Income and Expenses',
      description: 'Track money you receive and spend, including cash and digital payments. Recording entries updates your ledger, not bank funds.',
    ),
    CorePrincipleItem(
      icon: Icons.chat_bubble_outline_rounded,
      iconColor: Color(0xFF8B5CF6),
      iconBgColor: Color(0xFFF3E8FF),
      title: 'Track Bank Transactions with SMS',
      description: 'Optionally detect eligible bank notification SMS on your device and review every transaction before confirming.',
    ),
  ];

  static const List<TutorialStep> steps = [
    // Step 1: Accounts
    TutorialStep(
      number: 1,
      badgeText: 'Step 1',
      badgeIcon: Icons.account_balance_wallet_rounded,
      title: 'Set Up Your Accounts',
      subtitle: 'Create your My Cash account and add your bank or mobile wallets.',
      instructions: [
        TutorialInstructionStep(
          stepNumber: 1,
          title: 'Open Accounts',
          description: 'Go to the Accounts section from the bottom navigation or More menu.',
          actionIcon: Icons.wallet_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 2,
          title: 'Tap Add Account',
          description: 'Choose your bank (CBE, Awash, Dashen, etc.) or mobile wallet (Telebirr, CBE Birr, M-Pesa).',
          actionIcon: Icons.add_circle_outline_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 3,
          title: 'Save Opening Balance',
          description: 'Set your starting balance and your account is ready to track.',
          actionIcon: Icons.check_circle_outline_rounded,
        ),
      ],
      tip: 'HISABE does not move money between accounts. It only helps you record and track them accurately.',
      tryActionLabel: 'Go to Accounts',
      tryActionRoute: '/accounts',
    ),

    // Step 2: Income & Expenses
    TutorialStep(
      number: 2,
      badgeText: 'Step 2',
      badgeIcon: Icons.swap_vert_rounded,
      title: 'Record Income & Expenses',
      subtitle: 'Log earnings, purchases, bills, and cash spending in seconds.',
      instructions: [
        TutorialInstructionStep(
          stepNumber: 1,
          title: 'Tap the + button',
          description: 'On the navigation bar or dashboard to open the transaction form.',
          actionIcon: Icons.add_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 2,
          title: 'Choose Income or Expense',
          description: 'Select Income for salary/gifts, or Expense for purchases and bills.',
          actionIcon: Icons.swap_horiz_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 3,
          title: 'Enter Amount & Account',
          description: 'Type the amount and select which account was used (e.g. My Cash, CBE).',
          actionIcon: Icons.keyboard_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 4,
          title: 'Pick a Category & Save',
          description: 'Choose Food, Transport, Salary, or tap "+ Add Custom" for your own categories.',
          actionIcon: Icons.check_rounded,
        ),
      ],
      tip: 'Recording income in HISABE does not deposit money into your bank account. It only updates your personal ledger.',
      tryActionLabel: 'Add Transaction',
      tryActionRoute: '/transactions/add',
    ),

    // Step 3: Bank SMS
    TutorialStep(
      number: 3,
      badgeText: 'Step 3',
      badgeIcon: Icons.sms_outlined,
      title: 'Connect Bank SMS (Optional)',
      subtitle: 'Detect bank transaction messages and review them before saving.',
      instructions: [
        TutorialInstructionStep(
          stepNumber: 1,
          title: 'Open Bank SMS Sync',
          description: 'Find Bank SMS in the bottom bar or More menu.',
          actionIcon: Icons.apps_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 2,
          title: 'Turn on SMS Scanning',
          description: 'Grant SMS read permission securely on your device.',
          actionIcon: Icons.toggle_on_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 3,
          title: 'Choose Your Supported Banks',
          description: 'Select CBE, Telebirr, Awash, Dashen, Coopbank, or 25+ Ethiopian banks.',
          actionIcon: Icons.account_balance_outlined,
        ),
        TutorialInstructionStep(
          stepNumber: 4,
          title: 'Review & Confirm',
          description: 'Review detected transactions and tap confirm to save into your accounts.',
          actionIcon: Icons.rule_folder_rounded,
        ),
      ],
      tip: 'HISABE only scans transaction messages for the banks you select. Your private messages are never uploaded.',
      tryActionLabel: 'Open Bank SMS Sync',
      tryActionRoute: '/bank-sms-sync',
    ),

    // Step 4: Budgets & Savings Goals
    TutorialStep(
      number: 4,
      badgeText: 'Step 4',
      badgeIcon: Icons.pie_chart_rounded,
      title: 'Set Budgets & Savings Goals',
      subtitle: 'Control category spending and grow your savings towards your targets.',
      instructions: [
        TutorialInstructionStep(
          stepNumber: 1,
          title: 'Create Monthly Budgets',
          description: 'Set a monthly spending limit for Food, Transport, or Entertainment.',
          actionIcon: Icons.pie_chart_outline_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 2,
          title: 'Monitor Spending Limits',
          description: 'See live progress bars that warn you when you reach 80% or 100% of your limit.',
          actionIcon: Icons.speed_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 3,
          title: 'Create Savings Goals',
          description: 'Set target amounts for an Emergency Fund, new car, vacation, or equipment.',
          actionIcon: Icons.savings_outlined,
        ),
        TutorialInstructionStep(
          stepNumber: 4,
          title: 'Record Deposits',
          description: 'Add money towards your goal anytime and watch your progress grow.',
          actionIcon: Icons.add_task_rounded,
        ),
      ],
      tip: 'Setting category budgets helps prevent overspending, while goals keep you motivated to save.',
      tryActionLabel: 'Manage Budgets',
      tryActionRoute: '/budgets',
    ),

    // Step 5: Debts & Loans
    TutorialStep(
      number: 5,
      badgeText: 'Step 5',
      badgeIcon: Icons.handshake_outlined,
      title: 'Track Debts & Loans',
      subtitle: 'Never forget money you owe to others or money others owe you.',
      instructions: [
        TutorialInstructionStep(
          stepNumber: 1,
          title: 'Open Debts & Loans',
          description: 'Navigate to Debts from the More menu.',
          actionIcon: Icons.handshake_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 2,
          title: 'Record "I Owe" (Debt)',
          description: 'Log money borrowed from friends, family, or lenders along with the repayment due date.',
          actionIcon: Icons.arrow_outward_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 3,
          title: 'Record "Owed to Me" (Loan)',
          description: 'Track money you lent to others so you never lose track of expected repayments.',
          actionIcon: Icons.arrow_downward_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 4,
          title: 'Set Due Reminders & Settle',
          description: 'Automatic reminders alert you when payments are due. Mark as settled when paid.',
          actionIcon: Icons.check_circle_outline_rounded,
        ),
      ],
      tip: 'Linked reminders notify you on the due date so you can settle debts and collect loans on time.',
      tryActionLabel: 'View Debts & Loans',
      tryActionRoute: '/debts',
    ),

    // Step 6: Overview & Reports
    TutorialStep(
      number: 6,
      badgeText: 'Step 6',
      badgeIcon: Icons.bar_chart_rounded,
      title: 'Financial Overview & Reports',
      subtitle: 'Analyze your net worth, cash flow trends, and export detailed reports.',
      instructions: [
        TutorialInstructionStep(
          stepNumber: 1,
          title: 'Check Your Total Balance',
          description: 'View your consolidated balance across all your bank, cash, and mobile accounts.',
          actionIcon: Icons.account_balance_wallet_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 2,
          title: 'Review Monthly Cash Flow',
          description: 'See total money in vs. money out and track where your money goes.',
          actionIcon: Icons.receipt_long_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 3,
          title: 'Explore Financial Insights',
          description: 'Get automated AI analysis and actionable financial health recommendations.',
          actionIcon: Icons.lightbulb_rounded,
        ),
        TutorialInstructionStep(
          stepNumber: 4,
          title: 'Export Reports',
          description: 'Export detailed financial reports to CSV or print for accounting.',
          actionIcon: Icons.download_rounded,
        ),
      ],
      tip: 'Regularly checking your overview helps you make informed financial decisions and stay debt-free.',
      tryActionLabel: 'Explore Dashboard',
      tryActionRoute: '/home',
    ),
  ];
}
