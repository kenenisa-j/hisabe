import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  LocalAccounts,
  LocalTransactions,
  LocalCategories,
  LocalBudgets,
  LocalSavingsGoals,
  LocalSavingsContributions,
  LocalDebts,
  LocalSyncQueue,
  LocalReminders,
  LocalSavingsGoalMilestones,
  LocalSavingsGoalAlertSettings,
  LocalBudgetAlerts,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            try {
              await m.addColumn(localSyncQueue, localSyncQueue.status);
            } catch (_) {}
          }
          if (from < 3) {
            try {
              await m.createTable(localReminders);
            } catch (_) {}
          }
          if (from < 4) {
            try {
              await m.addColumn(localSavingsGoals, localSavingsGoals.startDate);
              await m.addColumn(localSavingsGoals, localSavingsGoals.accountId);
              await m.addColumn(localSavingsGoals, localSavingsGoals.contributionFrequency);
              await m.addColumn(localSavingsGoals, localSavingsGoals.plannedContribution);
              await m.addColumn(localSavingsGoals, localSavingsGoals.status);
            } catch (_) {}
            try {
              await m.createTable(localSavingsGoalMilestones);
              await m.createTable(localSavingsGoalAlertSettings);
            } catch (_) {}
          }
          if (from < 5) {
            try {
              await m.createTable(localBudgetAlerts);
            } catch (_) {}
          }
        },
      );

  /// Clears all local cached tables when switching accounts or signing out
  Future<void> clearAllData() async {
    await transaction(() async {
      for (final table in allTables) {
        await delete(table).go();
      }
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'hisabe_offline.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
