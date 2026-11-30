class SavingsContribution {
  final String id;
  final String goalId;
  final String accountId;
  final String? accountName;
  final double amount;
  final String? note;
  final DateTime contributionDate;

  const SavingsContribution({
    required this.id,
    required this.goalId,
    required this.accountId,
    this.accountName,
    required this.amount,
    this.note,
    required this.contributionDate,
  });

  factory SavingsContribution.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate = DateTime.now();
    final rawDate = json['contributionDate'] ?? json['contribution_date'] ?? json['createdAt'];
    if (rawDate != null) {
      try {
        parsedDate = DateTime.parse(rawDate.toString());
      } catch (_) {}
    }

    return SavingsContribution(
      id: json['id']?.toString() ?? '',
      goalId: json['goalId']?.toString() ?? json['goal_id']?.toString() ?? '',
      accountId: json['accountId']?.toString() ?? json['account_id']?.toString() ?? '',
      accountName: json['accountName']?.toString() ?? json['account_name']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      note: json['note']?.toString(),
      contributionDate: parsedDate,
    );
  }
}
