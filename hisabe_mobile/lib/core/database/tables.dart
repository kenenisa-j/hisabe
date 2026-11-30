import 'package:drift/drift.dart';

/// Accounts Table: Local representation of financial accounts (bank, cash, wallet)
class LocalAccounts extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get type => text()(); // 'bank', 'cash', 'mobile_money'
  RealColumn get balance => real().withDefault(const Constant(0.0))();
  TextColumn get currency => text().withDefault(const Constant('ETB'))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  BoolColumn get allowOverdraft => boolean().withDefault(const Constant(false))();

  // Sync metadata
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))(); // 'synced', 'pending_create', 'pending_update', 'pending_delete'
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Transactions Table: Local financial transactions (income, expense, transfer)
class LocalTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get accountId => text()();
  TextColumn get destinationAccountId => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get categoryName => text().withDefault(const Constant('General'))();
  RealColumn get amount => real()();
  TextColumn get type => text()(); // 'income', 'expense', 'transfer'
  TextColumn get currency => text().withDefault(const Constant('ETB'))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get transactionDate => dateTime()();

  // Sync metadata
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [];
}

/// Categories Table: Categories for income and expense classification
class LocalCategories extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()(); // null for system categories
  TextColumn get name => text()();
  TextColumn get type => text()(); // 'income', 'expense'
  TextColumn get icon => text().nullable()();
  TextColumn get color => text().nullable()();

  // Sync metadata
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Budgets Table: Monthly spending budget limits per category
class LocalBudgets extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get categoryName => text().withDefault(const Constant('General'))();
  RealColumn get limitAmount => real()();
  RealColumn get spentAmount => real().withDefault(const Constant(0.0))();
  TextColumn get period => text().withDefault(const Constant('monthly'))();
  TextColumn get currency => text().withDefault(const Constant('ETB'))();
  IntColumn get month => integer()();
  IntColumn get year => integer()();

  // Sync metadata
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Savings Goals Table: User financial targets
class LocalSavingsGoals extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get title => text()();
  RealColumn get targetAmount => real()();
  RealColumn get currentAmount => real().withDefault(const Constant(0.0))();
  DateTimeColumn get startDate => dateTime().nullable()();
  DateTimeColumn get targetDate => dateTime()();
  TextColumn get accountId => text().nullable()();
  TextColumn get contributionFrequency => text().withDefault(const Constant('monthly'))(); // 'daily', 'weekly', 'biweekly', 'monthly', 'flexible'
  RealColumn get plannedContribution => real().withDefault(const Constant(0.0))();
  TextColumn get status => text().withDefault(const Constant('active'))(); // 'active', 'completed', 'paused', 'cancelled'
  TextColumn get currency => text().withDefault(const Constant('ETB'))();
  TextColumn get note => text().nullable()();

  // Sync metadata
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Savings Goal Milestones Table: Tracks 25%, 50%, 75%, 100% milestone notifications
class LocalSavingsGoalMilestones extends Table {
  TextColumn get id => text()();
  TextColumn get goalId => text()();
  TextColumn get userId => text()();
  IntColumn get milestonePercentage => integer()(); // 25, 50, 75, 100
  DateTimeColumn get reachedAt => dateTime()();
  DateTimeColumn get notifiedAt => dateTime().nullable()(); // null if not yet notified

  // Sync metadata
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Savings Goal Alert Settings Table: Per-goal notification preferences
class LocalSavingsGoalAlertSettings extends Table {
  TextColumn get id => text()();
  TextColumn get goalId => text()();
  TextColumn get userId => text()();
  BoolColumn get milestoneAlertsEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get contributionRemindersEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get behindScheduleAlertsEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get deadlineWarningsEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get aheadOfScheduleAlertsEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get reminderHour => integer().withDefault(const Constant(9))(); // 9 AM default
  IntColumn get reminderMinute => integer().withDefault(const Constant(0))();

  // Sync metadata
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Savings Contributions Table: Fund allocations to goals
class LocalSavingsContributions extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get goalId => text()();
  TextColumn get accountId => text()();
  RealColumn get amount => real()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get contributionDate => dateTime()();

  // Sync metadata
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Debts Table: Debt and loan tracking (I owe / Owed to me)
class LocalDebts extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get accountId => text().nullable()();
  TextColumn get personName => text()();
  TextColumn get type => text()(); // 'i_owe', 'owed_to_me'
  RealColumn get amount => real()();
  RealColumn get paidAmount => real().withDefault(const Constant(0.0))();
  TextColumn get currency => text().withDefault(const Constant('ETB'))();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get status => text().withDefault(const Constant('unsettled'))(); // 'settled', 'unsettled'
  TextColumn get note => text().nullable()();

  // Sync metadata
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Sync Queue Table: Outbox queue for Phase 2 synchronization
class LocalSyncQueue extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get entityType => text()(); // 'transaction', 'account', 'budget', 'savings_goal', 'debt', 'reminder'
  TextColumn get entityId => text()();
  TextColumn get action => text()(); // 'create', 'update', 'delete'
  TextColumn get payload => text()(); // JSON
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('pending'))(); // 'pending', 'syncing', 'failed', 'completed'
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Reminders Table: Phase 3 reminders and scheduled alerts
class LocalReminders extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get type => text().withDefault(const Constant('custom'))(); // 'custom', 'daily_expense', 'bill', 'loan', 'debt', 'income'
  TextColumn get linkedEntityId => text().nullable()(); // Linked debt, bill or savings goal ID
  DateTimeColumn get scheduledAt => dateTime()();
  TextColumn get repeatFrequency => text().withDefault(const Constant('none'))(); // 'none', 'daily', 'weekly', 'monthly'
  TextColumn get timeOfDay => text().nullable()(); // 'HH:mm' for recurring triggers
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get soundEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get vibrationEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get notificationId => integer()(); // Integer ID for Android NotificationManager
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();

  // Sync metadata
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Budget Alert Fired State: tracks which thresholds have been notified per budget+period
/// Prevents duplicate alerts across app restarts and after sync.
class LocalBudgetAlerts extends Table {
  TextColumn get id => text()();                          // UUID
  TextColumn get userId => text()();
  TextColumn get budgetId => text()();                   // References LocalBudgets.id
  IntColumn get month => integer()();                    // Budget period month (1-12)
  IntColumn get year => integer()();                     // Budget period year
  IntColumn get thresholdPct => integer()();             // 50, 80, 90, 100, 110 (110 = exceeded)
  DateTimeColumn get firedAt => dateTime()();            // When this alert fired
  TextColumn get syncStatus => text().withDefault(const Constant('local'))();

  @override
  Set<Column> get primaryKey => {id};
}
