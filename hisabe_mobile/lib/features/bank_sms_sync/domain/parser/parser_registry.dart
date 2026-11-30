import '../models/bank_profile.dart';
import '../models/parsed_bank_transaction.dart';
import 'bank_sms_parser.dart';
import 'parsers/awash_parser.dart';
import 'parsers/boa_parser.dart';
import 'parsers/cbe_parser.dart';
import 'parsers/dashen_parser.dart';
import 'parsers/oromia_parser.dart';
import 'parsers/standard_bank_parser.dart';
import 'parsers/telebirr_parser.dart';

/// Extensible, Provider-Independent Registry of Financial Institution Parsers.
///
/// Manages registered bank parsers, dynamically maps incoming SMS notifications
/// by sender ID, and routes unsupported messages to an unsupported review pipeline.
class BankSmsParserRegistry {
  final Map<String, BankSmsParser> _parsersByCode = {};
  final Map<String, BankProfile> _profiles = {};

  BankSmsParserRegistry() {
    _registerDefaultParsers();
  }

  void _registerDefaultParsers() {
    registerParser(CbeParser());
    registerParser(StandardBankParser(
      bankCode: 'CBEBIRR',
      bankName: 'CBE Birr',
      supportedSenderIds: ['CBEBIRR', 'CBE_BIRR', 'CBEBirr', '128', 'cbebirr'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'MPESA',
      bankName: 'M-PESA Safaricom',
      supportedSenderIds: ['MPESA', 'M-PESA', 'SAFARICOM', 'Safaricom', 'mpesa'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'RAMMIS',
      bankName: 'Rammis Bank (Remiss)',
      supportedSenderIds: ['RAMMIS', 'RammisBank', 'REMIS', 'RAMIS', 'Remiss'],
    ));
    registerParser(BoaParser());
    registerParser(DashenParser());
    registerParser(AwashParser());
    registerParser(OromiaParser());
    registerParser(TelebirrParser());

    // Additional Ethiopian Banks (All support multi-currency, forex, counterparty, & destination bank)
    registerParser(StandardBankParser(
      bankCode: 'WEGAGEN',
      bankName: 'Wegagen Bank',
      supportedSenderIds: ['WEGAGEN', 'WegagenBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'HIBRET',
      bankName: 'Hibret Bank',
      supportedSenderIds: ['HIBRET', 'HibretBank', 'UNITEDBANK'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'NIB',
      bankName: 'Nib International Bank',
      supportedSenderIds: ['NIB', 'NibBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'ZEMEN',
      bankName: 'Zemen Bank',
      supportedSenderIds: ['ZEMEN', 'ZemenBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'BERHAN',
      bankName: 'Berhan Bank',
      supportedSenderIds: ['BERHAN', 'BerhanBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'SIINQEE',
      bankName: 'Siinqee Bank',
      supportedSenderIds: ['SIINQEE', 'SiinqeeBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'ENAT',
      bankName: 'Enat Bank',
      supportedSenderIds: ['ENAT', 'EnatBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'BUNNA',
      bankName: 'Bunna Bank',
      supportedSenderIds: ['BUNNA', 'BunnaBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'TSEDAY',
      bankName: 'Tseday Bank',
      supportedSenderIds: ['TSEDAY', 'TsedayBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'HIJRA',
      bankName: 'Hijra Bank',
      supportedSenderIds: ['HIJRA', 'HijraBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'ZAMZAM',
      bankName: 'Zamzam Bank',
      supportedSenderIds: ['ZAMZAM', 'ZamzamBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'GADA',
      bankName: 'Gadaa Bank',
      supportedSenderIds: ['GADA', 'GadaBank', 'GadaaBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'AMHARA',
      bankName: 'Amhara Bank',
      supportedSenderIds: ['AMHARA', 'AmharaBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'GLOBAL',
      bankName: 'Global Bank Ethiopia',
      supportedSenderIds: ['GLOBAL', 'GlobalBank'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'LION',
      bankName: 'Lion International Bank',
      supportedSenderIds: ['LION', 'LionBank', 'LIB'],
    ));
    registerParser(StandardBankParser(
      bankCode: 'ANBESSA',
      bankName: 'Anbessa Bank',
      supportedSenderIds: ['ANBESSA', 'AnbessaBank'],
    ));
  }

  /// Register or override a bank parser dynamically (supports future banks/wallets)
  void registerParser(BankSmsParser parser) {
    _parsersByCode[parser.bankCode.toUpperCase()] = parser;
    _profiles[parser.bankCode.toUpperCase()] = parser.profile;
  }

  /// Register a bank profile (even before a parser is fully implemented or while unverified)
  void registerProfile(BankProfile profile) {
    _profiles[profile.code.toUpperCase()] = profile;
  }

  /// Returns list of all registered bank profiles
  List<BankProfile> getAllProfiles() {
    return _profiles.values.toList();
  }

  /// Returns list of all actively supported bank parsers
  List<BankSmsParser> getAllParsers() {
    return _parsersByCode.values.toList();
  }

  /// Finds the matching parser for an incoming SMS by matching sender ID or message content
  BankSmsParser? findParser(String senderId, String message) {
    final cleanSender = senderId.trim();

    // 1. Direct match by supported sender IDs
    for (final parser in _parsersByCode.values) {
      if (parser.canParse(cleanSender, message)) {
        return parser;
      }
    }

    // 2. Fallback check: Verified bank signatures in message body
    // (Only if sender ID was an unmapped generic shortcode or gateway)
    final lowerMsg = message.toLowerCase();

    // Check distinctive bank brand markers (avoid false positives on interbank transfer targets)
    if (cleanSender.toUpperCase() == '8R8' ||
        cleanSender.toUpperCase() == '889' ||
        lowerMsg.contains('commercial bank of ethiopia') ||
        lowerMsg.contains('cbetxn') ||
        lowerMsg.contains('cbebirr') ||
        lowerMsg.contains('banking with cbe') ||
        lowerMsg.contains('mreciept.cbe.com.et') ||
        RegExp(r'\byour\s+account\s+1000\d{6,}').hasMatch(lowerMsg)) {
      return _parsersByCode['CBE'];
    }
    if (lowerMsg.contains('dashen bank') || lowerMsg.contains('dashn') || lowerMsg.contains('amole')) {
      return _parsersByCode['DASHEN'];
    }
    if (lowerMsg.contains('bank of abyssinia')) {
      return _parsersByCode['BOA'];
    }
    if (lowerMsg.contains('awash bank')) {
      return _parsersByCode['AWASH'];
    }
    if (lowerMsg.contains('telebirr') || lowerMsg.contains('ethio telecom')) {
      return _parsersByCode['TELEBIRR'];
    }
    if (lowerMsg.contains('oromia bank') ||
        lowerMsg.contains('cooperative bank of oromia') ||
        lowerMsg.contains('coopbank')) {
      return _parsersByCode['OROMIA'];
    }
    if (lowerMsg.contains('siinqee') || lowerMsg.contains('sinqe')) {
      return _parsersByCode['SIINQEE'];
    }
    if (lowerMsg.contains('wegagen')) {
      return _parsersByCode['WEGAGEN'];
    }
    if (lowerMsg.contains('hibret') || lowerMsg.contains('united bank')) {
      return _parsersByCode['HIBRET'];
    }
    if (lowerMsg.contains('nib bank') || lowerMsg.contains('nib international')) {
      return _parsersByCode['NIB'];
    }
    if (lowerMsg.contains('zemen')) {
      return _parsersByCode['ZEMEN'];
    }
    if (lowerMsg.contains('berhan')) {
      return _parsersByCode['BERHAN'];
    }
    if (lowerMsg.contains('enat bank')) {
      return _parsersByCode['ENAT'];
    }
    if (lowerMsg.contains('bunna')) {
      return _parsersByCode['BUNNA'];
    }
    if (lowerMsg.contains('tseday')) {
      return _parsersByCode['TSEDAY'];
    }
    if (lowerMsg.contains('hijra')) {
      return _parsersByCode['HIJRA'];
    }
    if (lowerMsg.contains('zamzam')) {
      return _parsersByCode['ZAMZAM'];
    }
    if (lowerMsg.contains('gadaa bank') || lowerMsg.contains('gada bank')) {
      return _parsersByCode['GADA'];
    }
    if (lowerMsg.contains('amhara bank')) {
      return _parsersByCode['AMHARA'];
    }
    if (lowerMsg.contains('global bank')) {
      return _parsersByCode['GLOBAL'];
    }
    if (lowerMsg.contains('lion bank') || lowerMsg.contains('anbessa')) {
      return _parsersByCode['LION'] ?? _parsersByCode['ANBESSA'];
    }

    return null;
  }

  /// Parses an incoming SMS message.
  ///
  /// If no parser matches, returns [ParsedBankTransaction.unsupported] rather than guessing.
  /// Rule: Never assume an unknown SMS is a valid transaction.
  ParsedBankTransaction parseSms({
    required String senderId,
    required String message,
    DateTime? timestamp,
  }) {
    final parser = findParser(senderId, message);

    if (parser == null) {
      return ParsedBankTransaction.unsupported(
        bankCode: 'UNKNOWN',
        bankName: 'Unrecognized Provider ($senderId)',
        reason: 'Sender ID "$senderId" does not match any registered financial provider.',
        rawMessage: message,
        timestamp: timestamp,
      );
    }

    return parser.parse(
      senderId: senderId,
      message: message,
      smsTimestamp: timestamp,
    );
  }
}
