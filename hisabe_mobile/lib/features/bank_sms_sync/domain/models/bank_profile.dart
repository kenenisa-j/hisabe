enum BankVerificationLevel {
  verified,
  experimental,
  unverified,
}

/// Configurable Bank Profile to support any Ethiopian financial provider,
/// mobile money service, or microfinance institution without rewriting core code.
class BankProfile {
  final String code;
  final String name;
  final String shortName;
  final List<String> supportedSenderIds;
  final String defaultCurrency;
  final BankVerificationLevel verificationLevel;
  final bool isSupported;
  final bool isEnabled;
  final String? website;
  final String? note;

  const BankProfile({
    required this.code,
    required this.name,
    required this.shortName,
    required this.supportedSenderIds,
    this.defaultCurrency = 'ETB',
    this.verificationLevel = BankVerificationLevel.unverified,
    this.isSupported = false,
    this.isEnabled = true,
    this.website,
    this.note,
  });

  BankProfile copyWith({
    String? code,
    String? name,
    String? shortName,
    List<String>? supportedSenderIds,
    String? defaultCurrency,
    BankVerificationLevel? verificationLevel,
    bool? isSupported,
    bool? isEnabled,
    String? website,
    String? note,
  }) {
    return BankProfile(
      code: code ?? this.code,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      supportedSenderIds: supportedSenderIds ?? this.supportedSenderIds,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      verificationLevel: verificationLevel ?? this.verificationLevel,
      isSupported: isSupported ?? this.isSupported,
      isEnabled: isEnabled ?? this.isEnabled,
      website: website ?? this.website,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'name': name,
      'shortName': shortName,
      'supportedSenderIds': supportedSenderIds,
      'defaultCurrency': defaultCurrency,
      'verificationLevel': verificationLevel.name,
      'isSupported': isSupported,
      'isEnabled': isEnabled,
      'website': website,
      'note': note,
    };
  }

  factory BankProfile.fromJson(Map<String, dynamic> json) {
    return BankProfile(
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      shortName: json['shortName'] ?? '',
      supportedSenderIds: List<String>.from(json['supportedSenderIds'] ?? []),
      defaultCurrency: json['defaultCurrency'] ?? 'ETB',
      verificationLevel: BankVerificationLevel.values.firstWhere(
        (e) => e.name == json['verificationLevel'],
        orElse: () => BankVerificationLevel.unverified,
      ),
      isSupported: json['isSupported'] == true,
      isEnabled: json['isEnabled'] ?? true,
      website: json['website'],
      note: json['note'],
    );
  }
}
