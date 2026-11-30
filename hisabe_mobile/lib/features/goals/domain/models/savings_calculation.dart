import 'package:intl/intl.dart';

enum SavingsPaceStatus {
  completed('completed', 'Completed'),
  aheadOfSchedule('ahead_of_schedule', 'Ahead of Schedule'),
  onTrack('on_track', 'On Track'),
  atRisk('at_risk', 'At Risk'),
  behindSchedule('behind_schedule', 'Behind Schedule');

  final String value;
  final String label;
  const SavingsPaceStatus(this.value, this.label);
}

class SavingsCalculation {
  final double targetAmount;
  final double currentAmount;
  final double remainingAmount;
  final double percentage;
  final int daysRemaining;
  final double requiredDaily;
  final double requiredWeekly;
  final double requiredMonthly;
  final double actualDailyPace;
  final DateTime? estimatedCompletionDate;
  final SavingsPaceStatus status;
  final String statusMessage;
  final List<String> recommendations;

  const SavingsCalculation({
    required this.targetAmount,
    required this.currentAmount,
    required this.remainingAmount,
    required this.percentage,
    required this.daysRemaining,
    required this.requiredDaily,
    required this.requiredWeekly,
    required this.requiredMonthly,
    required this.actualDailyPace,
    this.estimatedCompletionDate,
    required this.status,
    required this.statusMessage,
    required this.recommendations,
  });

  /// Factory computing accurate savings metrics from confirmed goals & contribution history
  factory SavingsCalculation.compute({
    required double targetAmount,
    required double currentAmount,
    required DateTime targetDate,
    DateTime? startDate,
    double plannedContribution = 0.0,
    String contributionFrequency = 'monthly',
    DateTime? now,
  }) {
    final currentNow = now ?? DateTime.now();
    final effectiveStart = startDate ?? currentNow.subtract(const Duration(days: 30));

    final remaining = (targetAmount - currentAmount).clamp(0.0, double.infinity);
    final pct = targetAmount > 0 ? (currentAmount / targetAmount).clamp(0.0, 1.0) : 0.0;
    final daysLeft = targetDate.difference(currentNow).inDays;
    final totalDays = targetDate.difference(effectiveStart).inDays.clamp(1, 36500);
    final elapsedDays = currentNow.difference(effectiveStart).inDays.clamp(0, totalDays);

    // Required rates (avoiding divide-by-zero or negative days)
    final safeDays = daysLeft > 0 ? daysLeft : 1;
    final reqDaily = daysLeft > 0 ? remaining / safeDays : remaining;
    final reqWeekly = daysLeft > 0 ? remaining / (safeDays / 7.0) : remaining;
    final reqMonthly = daysLeft > 0 ? remaining / (safeDays / 30.4375) : remaining;

    // Actual pace from confirmed records
    final dailyPace = elapsedDays > 0 ? (currentAmount / elapsedDays) : 0.0;

    // Estimated completion date
    DateTime? estCompletion;
    if (currentAmount >= targetAmount) {
      estCompletion = currentNow;
    } else if (dailyPace > 0) {
      final daysNeeded = (remaining / dailyPace).ceil();
      estCompletion = currentNow.add(Duration(days: daysNeeded));
    } else if (plannedContribution > 0) {
      // Fallback pace based on user's planned contribution
      double plannedDaily = 0.0;
      switch (contributionFrequency.toLowerCase()) {
        case 'daily':
          plannedDaily = plannedContribution;
          break;
        case 'weekly':
          plannedDaily = plannedContribution / 7.0;
          break;
        case 'biweekly':
          plannedDaily = plannedContribution / 14.0;
          break;
        case 'monthly':
        default:
          plannedDaily = plannedContribution / 30.4375;
          break;
      }
      if (plannedDaily > 0) {
        final daysNeeded = (remaining / plannedDaily).ceil();
        estCompletion = currentNow.add(Duration(days: daysNeeded));
      }
    }

    // Schedule status determination
    SavingsPaceStatus paceStatus;
    String statusDesc;

    if (currentAmount >= targetAmount) {
      paceStatus = SavingsPaceStatus.completed;
      statusDesc = 'Target achieved! Congratulations on completing your goal.';
    } else if (daysLeft <= 0) {
      paceStatus = SavingsPaceStatus.behindSchedule;
      statusDesc = 'Deadline passed. Consider extending the target date to continue.';
    } else {
      final expectedPct = elapsedDays / totalDays;
      if (pct >= expectedPct * 1.15) {
        paceStatus = SavingsPaceStatus.aheadOfSchedule;
        statusDesc = 'Progressing faster than expected. Keep up the great pace!';
      } else if (pct >= expectedPct * 0.90) {
        paceStatus = SavingsPaceStatus.onTrack;
        statusDesc = 'On track to meet your deadline.';
      } else if (pct >= expectedPct * 0.70 || (daysLeft <= 14 && remaining > targetAmount * 0.2)) {
        paceStatus = SavingsPaceStatus.atRisk;
        statusDesc = 'Savings pace is falling behind schedule.';
      } else {
        paceStatus = SavingsPaceStatus.behindSchedule;
        statusDesc = 'Significantly behind schedule to reach deadline.';
      }
    }

    // Actionable smart recommendations based strictly on calculated figures
    final List<String> recs = [];
    final currencyFmt = NumberFormat.currency(symbol: 'ETB ', decimalDigits: 2);
    final dateFmt = DateFormat.yMMMd();

    if (paceStatus == SavingsPaceStatus.completed) {
      recs.add('Goal fully funded. Allocate future contributions to a new goal or emergency fund.');
    } else if (paceStatus == SavingsPaceStatus.behindSchedule || paceStatus == SavingsPaceStatus.atRisk) {
      recs.add('Increase your weekly contribution to ${currencyFmt.format(reqWeekly)} to meet your deadline by ${dateFmt.format(targetDate)}.');
      if (estCompletion != null && estCompletion.isAfter(targetDate)) {
        final delayedDays = estCompletion.difference(targetDate).inDays;
        recs.add('At your current pace of ${currencyFmt.format(dailyPace * 7)}/week, you will reach this goal on ${dateFmt.format(estCompletion)} ($delayedDays days late).');
      }
      final extendedDate = targetDate.add(const Duration(days: 30));
      final extendedDays = extendedDate.difference(currentNow).inDays;
      final extendedWeekly = extendedDays > 0 ? remaining / (extendedDays / 7.0) : remaining;
      recs.add('Extending your target date to ${dateFmt.format(extendedDate)} reduces required weekly savings to ${currencyFmt.format(extendedWeekly)}.');
    } else {
      recs.add('Maintain weekly contributions of ${currencyFmt.format(reqWeekly)} to reach your target comfortably.');
      if (reqWeekly > 100) {
        final boostPace = dailyPace + (100.0 / 7.0);
        if (boostPace > 0) {
          final boostDays = (remaining / boostPace).ceil();
          final daysEarlier = (safeDays - boostDays).clamp(1, safeDays);
          recs.add('Adding an extra ETB 100/week will complete this goal $daysEarlier days earlier.');
        }
      }
    }

    return SavingsCalculation(
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      remainingAmount: remaining,
      percentage: pct,
      daysRemaining: daysLeft,
      requiredDaily: reqDaily,
      requiredWeekly: reqWeekly,
      requiredMonthly: reqMonthly,
      actualDailyPace: dailyPace,
      estimatedCompletionDate: estCompletion,
      status: paceStatus,
      statusMessage: statusDesc,
      recommendations: recs,
    );
  }
}
