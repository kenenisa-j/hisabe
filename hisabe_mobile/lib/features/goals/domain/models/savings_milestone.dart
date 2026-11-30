enum MilestoneLevel {
  milestone25(25, 0.25, '25% Reached'),
  milestone50(50, 0.50, '50% Reached — Halfway there!'),
  milestone75(75, 0.75, '75% Reached — Almost there!'),
  milestone100(100, 1.00, '100% Reached — Target Achieved!');

  final int percentage;
  final double threshold;
  final String label;
  const MilestoneLevel(this.percentage, this.threshold, this.label);

  static MilestoneLevel? fromPercentage(int pct) {
    for (final m in MilestoneLevel.values) {
      if (m.percentage == pct) return m;
    }
    return null;
  }
}

class SavingsMilestoneStatus {
  final int percentage;
  final bool isReached;
  final DateTime? reachedAt;
  final bool isNotified;
  final DateTime? notifiedAt;

  const SavingsMilestoneStatus({
    required this.percentage,
    required this.isReached,
    this.reachedAt,
    this.isNotified = false,
    this.notifiedAt,
  });

  /// Evaluates the 4 standardized milestones (25, 50, 75, 100) against current completion percentage
  static List<SavingsMilestoneStatus> evaluateAll({
    required double currentPercentage,
    required Map<int, DateTime?> existingReached,
    required Map<int, DateTime?> existingNotified,
  }) {
    return [25, 50, 75, 100].map((pct) {
      final isReached = currentPercentage >= (pct / 100.0) || existingReached.containsKey(pct);
      final reachedDate = existingReached[pct] ?? (isReached ? DateTime.now() : null);
      final notifiedDate = existingNotified[pct];
      final isNotified = notifiedDate != null;

      return SavingsMilestoneStatus(
        percentage: pct,
        isReached: isReached,
        reachedAt: reachedDate,
        isNotified: isNotified,
        notifiedAt: notifiedDate,
      );
    }).toList();
  }
}
