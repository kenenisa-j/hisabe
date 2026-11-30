import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hisabe_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:hisabe_mobile/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:hisabe_mobile/features/auth/presentation/screens/splash_screen.dart';
import 'package:hisabe_mobile/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:hisabe_mobile/features/more/presentation/screens/more_screen.dart';
import 'package:hisabe_mobile/features/transactions/presentation/screens/transactions_screen.dart';

import 'package:hisabe_mobile/shared/widgets/app_navigation_shell.dart';
import 'package:hisabe_mobile/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:hisabe_mobile/features/transactions/presentation/screens/add_transaction_screen.dart';
import 'package:hisabe_mobile/features/transactions/presentation/screens/add_income_screen.dart';
import 'package:hisabe_mobile/features/transactions/presentation/screens/add_expense_screen.dart';
import 'package:hisabe_mobile/features/transactions/presentation/screens/transfer_money_screen.dart';
import 'package:hisabe_mobile/features/transactions/presentation/screens/transfer_confirmation_screen.dart';
import 'package:hisabe_mobile/features/transactions/presentation/screens/move_money_choice_screen.dart';
import 'package:hisabe_mobile/features/transactions/domain/models/transaction.dart';
import 'package:hisabe_mobile/features/transactions/presentation/screens/transaction_detail_screen.dart';
import 'package:hisabe_mobile/features/accounts/presentation/screens/accounts_screen.dart';
import 'package:hisabe_mobile/features/accounts/presentation/screens/add_account_screen.dart';
import 'package:hisabe_mobile/features/accounts/presentation/screens/account_detail_screen.dart';
import 'package:hisabe_mobile/features/budgets/domain/models/budget.dart';
import 'package:hisabe_mobile/features/budgets/presentation/providers/budget_provider.dart';
import 'package:hisabe_mobile/features/budgets/presentation/screens/budget_overview_screen.dart';
import 'package:hisabe_mobile/features/budgets/presentation/screens/add_budget_screen.dart';
import 'package:hisabe_mobile/features/budgets/presentation/screens/edit_budget_screen.dart';
import 'package:hisabe_mobile/features/budgets/presentation/screens/budget_detail_screen.dart';
import 'package:hisabe_mobile/features/budgets/presentation/screens/budget_history_screen.dart';
import 'package:hisabe_mobile/features/budgets/presentation/screens/budget_alerts_screen.dart';
import 'package:hisabe_mobile/features/reports/presentation/screens/spending_analysis_screen.dart';
import 'package:hisabe_mobile/features/reports/presentation/screens/income_analysis_screen.dart';
import 'package:hisabe_mobile/features/reports/presentation/screens/financial_overview_screen.dart';
import 'package:hisabe_mobile/features/transactions/presentation/screens/transactions_overview_screen.dart';
import 'package:hisabe_mobile/features/transactions/presentation/screens/all_transactions_screen.dart';
import 'package:hisabe_mobile/features/goals/presentation/screens/savings_goals_screen.dart';
import 'package:hisabe_mobile/features/goals/presentation/screens/add_savings_goal_screen.dart';
import 'package:hisabe_mobile/features/goals/presentation/screens/edit_savings_goal_screen.dart';
import 'package:hisabe_mobile/features/goals/presentation/screens/savings_goal_detail_screen.dart';
import 'package:hisabe_mobile/features/goals/presentation/screens/deposit_savings_screen.dart';
import 'package:hisabe_mobile/features/goals/presentation/screens/savings_history_screen.dart';
import 'package:hisabe_mobile/features/goals/presentation/screens/smart_savings_alerts_screen.dart';
import 'package:hisabe_mobile/features/goals/domain/models/savings_goal.dart';
import 'package:hisabe_mobile/features/debts/domain/models/debt.dart';
import 'package:hisabe_mobile/features/debts/presentation/screens/debts_screen.dart';
import 'package:hisabe_mobile/features/debts/presentation/screens/add_debt_screen.dart';
import 'package:hisabe_mobile/features/debts/presentation/screens/debt_detail_screen.dart';
import 'package:hisabe_mobile/features/debts/presentation/screens/repay_debt_screen.dart';
import 'package:hisabe_mobile/features/reports/presentation/screens/reports_screen.dart';
import 'package:hisabe_mobile/features/reports/presentation/screens/security_settings_screen.dart';
import 'package:hisabe_mobile/features/reports/presentation/screens/data_management_screen.dart';
import 'package:hisabe_mobile/features/settings/presentation/screens/settings_screen.dart';
import 'package:hisabe_mobile/features/settings/presentation/screens/regional_settings_screen.dart';
import 'package:hisabe_mobile/features/settings/presentation/screens/profile_edit_screen.dart';
import 'package:hisabe_mobile/features/settings/presentation/screens/appearance_settings_screen.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/presentation/screens/bank_sms_sync_screen.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/presentation/screens/detected_transactions_screen.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/presentation/screens/manual_sms_import_screen.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/presentation/screens/registered_bank_accounts_screen.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/presentation/screens/account_sms_scan_screen.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/registered_bank_account.dart';
import 'package:hisabe_mobile/features/reminders/presentation/screens/reminders_screen.dart';
import 'package:hisabe_mobile/features/reminders/presentation/screens/add_reminder_screen.dart';
import 'package:hisabe_mobile/features/reminders/domain/models/reminder.dart';
import 'package:hisabe_mobile/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:hisabe_mobile/features/onboarding/presentation/screens/how_it_works_screen.dart';
import 'package:hisabe_mobile/features/feedback/presentation/screens/feedback_screen.dart';

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen<AuthState>(authNotifierProvider, (_, _) => notifyListeners());
  }

  String? redirect(BuildContext context, GoRouterState state) {
    final authState = _ref.read(authNotifierProvider);
    final isAuth = authState.status == AuthStatus.authenticated;
    final isLoggingIn = state.matchedLocation == '/sign-in';
    final isSplashing = state.matchedLocation == '/splash';
    final isSigningUp = state.matchedLocation == '/sign-up';
    final isHowItWorks = state.matchedLocation == '/how-it-works';

    if (!isAuth) {
      if (isSplashing || isLoggingIn || isSigningUp || isHowItWorks) {
        return null;
      }
      return '/splash';
    }

    if (isAuth && (isLoggingIn || isSplashing || isSigningUp)) {
      return '/home';
    }

    return null;
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/how-it-works',
        builder: (context, state) {
          final stepParam = state.uri.queryParameters['step'];
          final initialStep = stepParam != null ? int.tryParse(stepParam) : null;
          return HowItWorksScreen(initialStep: initialStep);
        },
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/reminders',
        builder: (context, state) => const RemindersScreen(),
      ),
      GoRoute(
        path: '/reminders/add',
        builder: (context, state) {
          final typeStr = state.uri.queryParameters['type'];
          final initialType = typeStr != null ? ReminderType.fromString(typeStr) : null;
          final initialTitle = state.uri.queryParameters['title'];
          final entityId = state.uri.queryParameters['entityId'];
          return AddReminderScreen(
            initialType: initialType,
            initialTitle: initialTitle,
            linkedEntityId: entityId,
          );
        },
      ),
      GoRoute(
        path: '/budgets',
        builder: (context, state) => const BudgetOverviewScreen(),
      ),
      GoRoute(
        path: '/budgets/add',
        builder: (context, state) => const AddBudgetScreen(),
      ),
      GoRoute(
        path: '/budgets/history',
        builder: (context, state) => const BudgetHistoryScreen(),
      ),
      GoRoute(
        path: '/budgets/alerts',
        builder: (context, state) => const BudgetAlertsScreen(),
      ),
      GoRoute(
        path: '/savings',
        builder: (context, state) => const SavingsGoalsScreen(),
      ),
      GoRoute(
        path: '/savings/add',
        builder: (context, state) => const AddSavingsGoalScreen(),
      ),
      GoRoute(
        path: '/savings/history',
        builder: (context, state) => const SavingsHistoryScreen(),
      ),
      GoRoute(
        path: '/savings/alerts',
        builder: (context, state) => const SmartSavingsAlertsScreen(),
      ),
      GoRoute(
        path: '/savings/:id',
        builder: (context, state) {
          final goal = state.extra as SavingsGoal;
          return SavingsGoalDetailScreen(goal: goal);
        },
      ),
      GoRoute(
        path: '/savings/:id/deposit',
        builder: (context, state) {
          final goal = state.extra as SavingsGoal;
          return DepositSavingsScreen(goal: goal);
        },
      ),
      GoRoute(
        path: '/savings/:id/edit',
        builder: (context, state) {
          final goal = state.extra as SavingsGoal;
          return EditSavingsGoalScreen(goal: goal);
        },
      ),
      GoRoute(
        path: '/budgets/:id',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is Budget) {
            return BudgetDetailScreen(budget: extra);
          }
          final budgetId = state.pathParameters['id'] ?? '';
          return Consumer(
            builder: (context, ref, _) {
              final budgetsAsync = ref.watch(budgetsProvider);
              return budgetsAsync.when(
                loading: () => const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => const BudgetOverviewScreen(),
                data: (budgets) {
                  final match = budgets.cast<Budget?>().firstWhere(
                        (b) => b?.id == budgetId,
                        orElse: () => null,
                      );
                  if (match != null) {
                    return BudgetDetailScreen(budget: match);
                  }
                  return const BudgetOverviewScreen();
                },
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/budgets/:id/edit',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is Budget) {
            return EditBudgetScreen(budget: extra);
          }
          final budgetId = state.pathParameters['id'] ?? '';
          return Consumer(
            builder: (context, ref, _) {
              final budgetsAsync = ref.watch(budgetsProvider);
              return budgetsAsync.when(
                loading: () => const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => const BudgetOverviewScreen(),
                data: (budgets) {
                  final match = budgets.cast<Budget?>().firstWhere(
                        (b) => b?.id == budgetId,
                        orElse: () => null,
                      );
                  if (match != null) {
                    return EditBudgetScreen(budget: match);
                  }
                  return const BudgetOverviewScreen();
                },
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/more',
        builder: (context, state) => const MoreScreen(),
      ),
      GoRoute(
        path: '/transactions',
        builder: (context, state) => const TransactionsScreen(),
      ),
      GoRoute(
        path: '/transactions/overview',
        builder: (context, state) => const TransactionsOverviewScreen(),
      ),
      GoRoute(
        path: '/transactions/all',
        builder: (context, state) => const AllTransactionsScreen(),
      ),
      GoRoute(
        path: '/transactions/add',
        builder: (context, state) {
          final type = state.uri.queryParameters['type'] ?? 'expense';
          return AddTransactionScreen(initialType: type);
        },
      ),
      GoRoute(
        path: '/transactions/add-income',
        builder: (context, state) => const AddIncomeScreen(),
      ),
      GoRoute(
        path: '/transactions/add-expense',
        builder: (context, state) => const AddExpenseScreen(),
      ),
      GoRoute(
        path: '/transactions/transfer',
        builder: (context, state) => const TransferMoneyScreen(),
      ),
      GoRoute(
        path: '/transactions/transfer/confirm',
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>?;
          return TransferConfirmationScreen(transferData: data);
        },
      ),
      GoRoute(
        path: '/move-money',
        builder: (context, state) => const AddTransactionScreen(),
      ),
      GoRoute(
        path: '/accounts',
        builder: (context, state) => const AccountsScreen(),
      ),
      GoRoute(
        path: '/accounts/add',
        builder: (context, state) => const AddAccountScreen(),
      ),
      GoRoute(
        path: '/accounts/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return AccountDetailScreen(accountId: id);
        },
      ),
      GoRoute(
        path: '/transactions/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final transaction = state.extra as TransactionModel?;
          return TransactionDetailScreen(
            transactionId: id,
            initialTransaction: transaction,
          );
        },
      ),
      GoRoute(path: '/debts', builder: (context, state) => const DebtsScreen()),
      GoRoute(
        path: '/settings/regional',
        builder: (context, state) => const RegionalSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/security',
        builder: (context, state) => const SecuritySettingsScreen(),
      ),
      GoRoute(
        path: '/settings/data',
        builder: (context, state) => const DataManagementScreen(),
      ),
      GoRoute(
        path: '/settings/profile',
        builder: (context, state) => const ProfileEditScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileEditScreen(),
      ),
      GoRoute(
        path: '/settings/appearance',
        builder: (context, state) => const AppearanceSettingsScreen(),
      ),
      GoRoute(
        path: '/debts/add',
        builder: (context, state) => AddDebtScreen(
          initialType: state.uri.queryParameters['type'],
        ),
      ),
      GoRoute(
        path: '/debts/:id',
        builder: (context, state) {
          final debt = state.extra as Debt;
          return DebtDetailScreen(debt: debt);
        },
      ),
      GoRoute(
        path: '/debts/:id/repay',
        builder: (context, state) {
          final debt = state.extra as Debt;
          return RepayDebtScreen(debt: debt);
        },
      ),
      GoRoute(
        path: '/reports',
        builder: (context, state) => const ReportsScreen(),
      ),
      GoRoute(
        path: '/reports/spending',
        builder: (context, state) => const SpendingAnalysisScreen(),
      ),
      GoRoute(
        path: '/reports/income',
        builder: (context, state) => const IncomeAnalysisScreen(),
      ),
      GoRoute(
        path: '/reports/overview',
        builder: (context, state) => const FinancialOverviewScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/feedback',
        builder: (context, state) => const FeedbackScreen(),
      ),
      GoRoute(
        path: '/bank-sms-sync',
        builder: (context, state) => const BankSmsSyncScreen(),
      ),
      GoRoute(
        path: '/bank-sms-sync/review',
        builder: (context, state) {
          final fingerprint = state.extra as String?;
          return DetectedTransactionsScreen(focusFingerprint: fingerprint);
        },
      ),
      GoRoute(
        path: '/bank-sms-sync/accounts',
        builder: (context, state) {
          final addBank = state.uri.queryParameters['addBank'];
          return RegisteredBankAccountsScreen(initialBankCodeToAdd: addBank);
        },
      ),
      GoRoute(
        path: '/bank-sms-sync/import',
        builder: (context, state) => const ManualSmsImportScreen(),
      ),
      GoRoute(
        path: '/bank-sms-sync/scan-account',
        builder: (context, state) {
          final account = state.extra as RegisteredBankAccount;
          return AccountSmsScanScreen(account: account);
        },
      ),
      GoRoute(
        path: '/bank-sms-sync/link-and-scan',
        builder: (context, state) => const RegisteredBankAccountsScreen(),
      ),
      GoRoute(
        path: '/transactions/:id/edit',
        builder: (context, state) {
          final transaction = state.extra as TransactionModel?;
          return AddTransactionScreen(
            transactionToEdit: transaction,
            initialType: transaction?.type.value ?? 'expense',
          );
        },
      ),
      GoRoute(
        path: '/sign-up',
        builder: (context, state) => const SignUpScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppNavigationShell(navigationShell: navigationShell);
        },
        branches: [
          // 0 - Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          // 1 - Transactions
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions-tab',
                builder: (context, state) => const TransactionsScreen(),
              ),
            ],
          ),
          // 2 - Bank SMS
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/bank-sms-tab',
                builder: (context, state) => const BankSmsSyncScreen(),
              ),
            ],
          ),
          // 3 - Financial Insights
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/insights-tab',
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          // 4 - More
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more-tab',
                builder: (context, state) => const MoreScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
