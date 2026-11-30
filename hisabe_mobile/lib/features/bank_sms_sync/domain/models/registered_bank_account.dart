/// Domain model representing a user's explicitly registered bank account for SMS detection.
///
/// Rule: Before enabling SMS detection, the user must manually register and select
/// the specific bank account they want HISABE to monitor.
/// Protect full account numbers: store only the minimum necessary account suffix.
class RegisteredBankAccount {
  final String id;
  final String bankCode;
  final String bankName;
  final String accountDisplayName;
  final String accountSuffix;
  final String maskedAccountNumber;
  final String currency;
  final String hisabeAccountId;
  final String hisabeAccountName;
  final bool isMonitoringEnabled;
  final DateTime createdAt;

  const RegisteredBankAccount({
    required this.id,
    required this.bankCode,
    required this.bankName,
    required this.accountDisplayName,
    required this.accountSuffix,
    required this.maskedAccountNumber,
    this.currency = 'ETB',
    required this.hisabeAccountId,
    required this.hisabeAccountName,
    this.isMonitoringEnabled = true,
    required this.createdAt,
  });

  /// Factory to construct a safely masked registered account
  factory RegisteredBankAccount.create({
    required String id,
    required String bankCode,
    required String bankName,
    required String accountDisplayName,
    required String rawAccountInput,
    String currency = 'ETB',
    required String hisabeAccountId,
    required String hisabeAccountName,
    bool isMonitoringEnabled = true,
  }) {
    final cleanInput = rawAccountInput.replaceAll(RegExp(r'\s+'), '');
    final suffix = cleanInput.length > 4
        ? cleanInput.substring(cleanInput.length - 4)
        : cleanInput;
    final masked = '****$suffix';

    return RegisteredBankAccount(
      id: id,
      bankCode: bankCode.toUpperCase().trim(),
      bankName: bankName.trim(),
      accountDisplayName: accountDisplayName.trim(),
      accountSuffix: suffix,
      maskedAccountNumber: masked,
      currency: currency.toUpperCase().trim(),
      hisabeAccountId: hisabeAccountId,
      hisabeAccountName: hisabeAccountName,
      isMonitoringEnabled: isMonitoringEnabled,
      createdAt: DateTime.now(),
    );
  }

  RegisteredBankAccount copyWith({
    String? accountDisplayName,
    String? currency,
    String? hisabeAccountId,
    String? hisabeAccountName,
    bool? isMonitoringEnabled,
  }) {
    return RegisteredBankAccount(
      id: id,
      bankCode: bankCode,
      bankName: bankName,
      accountDisplayName: accountDisplayName ?? this.accountDisplayName,
      accountSuffix: accountSuffix,
      maskedAccountNumber: maskedAccountNumber,
      currency: currency ?? this.currency,
      hisabeAccountId: hisabeAccountId ?? this.hisabeAccountId,
      hisabeAccountName: hisabeAccountName ?? this.hisabeAccountName,
      isMonitoringEnabled: isMonitoringEnabled ?? this.isMonitoringEnabled,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bankCode': bankCode,
      'bankName': bankName,
      'accountDisplayName': accountDisplayName,
      'accountSuffix': accountSuffix,
      'maskedAccountNumber': maskedAccountNumber,
      'currency': currency,
      'hisabeAccountId': hisabeAccountId,
      'hisabeAccountName': hisabeAccountName,
      'isMonitoringEnabled': isMonitoringEnabled,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory RegisteredBankAccount.fromJson(Map<String, dynamic> json) {
    return RegisteredBankAccount(
      id: json['id'] as String,
      bankCode: json['bankCode'] as String,
      bankName: json['bankName'] as String,
      accountDisplayName: json['accountDisplayName'] as String,
      accountSuffix: json['accountSuffix'] as String,
      maskedAccountNumber: json['maskedAccountNumber'] as String,
      currency: json['currency'] as String? ?? 'ETB',
      hisabeAccountId: json['hisabeAccountId'] as String,
      hisabeAccountName: json['hisabeAccountName'] as String? ?? 'HISABE Account',
      isMonitoringEnabled: json['isMonitoringEnabled'] as bool? ?? true,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
