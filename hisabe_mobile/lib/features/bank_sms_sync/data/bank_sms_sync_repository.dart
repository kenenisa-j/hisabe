import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:hisabe_mobile/features/transactions/data/transaction_repository.dart';
import 'package:hisabe_mobile/features/transactions/domain/models/transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/duplicate/duplicate_detector.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/matching/account_matcher.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/registered_bank_account.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/parser/parser_registry.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/validation/sms_transaction_validator.dart';

/// Repository managing Bank SMS Sync state, bank account mappings,
/// manual SMS message imports, and persisting confirmed transactions.
class BankSmsSyncRepository {
  final TransactionRepository _transactionRepository;
  final FlutterSecureStorage _storage;
  final BankSmsParserRegistry _parserRegistry;
  final DuplicateDetector _duplicateDetector;
  final String _userId;

  String get _keyBankPreferences => 'bank_sms_sync_preferences_$_userId';
  String get _keyAccountMappings => 'bank_sms_sync_account_mappings_$_userId';
  String get _keyRegisteredAccounts =>
      'bank_sms_sync_registered_accounts_$_userId';
  String get _reviewFileName => 'hisabe_bank_sms_reviews_$_userId.json';

  static const String _legacyReviewItemsFileName = 'hisabe_bank_sms_reviews.json';

  final List<RegisteredBankAccount> _inMemoryRegisteredAccounts = [];
  static final List<ParsedBankTransaction> _persistedReviews = [];
  static String? _loadedUserId;
  static bool _reviewsLoaded = false;

  /// Preload persisted SMS reviews from disk before runApp or on user switch.
  /// Automatically preserves and migrates reviews between local_user and authenticated user.
  static Future<void> preload({String userId = 'local_user'}) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final targetFile = File('${dir.path}/hisabe_bank_sms_reviews_$userId.json');
      final localUserFile = File('${dir.path}/hisabe_bank_sms_reviews_local_user.json');
      final legacyFile = File('${dir.path}/$_legacyReviewItemsFileName');

      final List<ParsedBankTransaction> loaded = [];

      // 1. Try reading the user-specific reviews file
      if (await targetFile.exists()) {
        final content = await targetFile.readAsString();
        if (content.trim().isNotEmpty) {
          try {
            final decoded = jsonDecode(content) as List<dynamic>;
            loaded.addAll(
              decoded.map((d) => ParsedBankTransaction.fromJson(d as Map<String, dynamic>)),
            );
          } catch (_) {}
        }
      }

      // 2. If target is empty or missing, check local_user file and migrate
      if (loaded.isEmpty && userId != 'local_user' && await localUserFile.exists()) {
        final content = await localUserFile.readAsString();
        if (content.trim().isNotEmpty) {
          try {
            final decoded = jsonDecode(content) as List<dynamic>;
            final localItems = decoded
                .map((d) => ParsedBankTransaction.fromJson(d as Map<String, dynamic>))
                .toList();
            loaded.addAll(localItems);
            // Save to the authenticated user's file so they persist seamlessly
            await targetFile.writeAsString(jsonEncode(localItems.map((t) => t.toJson()).toList()), flush: true);
          } catch (_) {}
        }
      }

      // 3. If still empty, check legacy un-suffixed file
      if (loaded.isEmpty && await legacyFile.exists()) {
        final content = await legacyFile.readAsString();
        if (content.trim().isNotEmpty) {
          try {
            final decoded = jsonDecode(content) as List<dynamic>;
            final legacyItems = decoded
                .map((d) => ParsedBankTransaction.fromJson(d as Map<String, dynamic>))
                .toList();
            loaded.addAll(legacyItems);
            await targetFile.writeAsString(jsonEncode(legacyItems.map((t) => t.toJson()).toList()), flush: true);
          } catch (_) {}
        }
      }

      // 4. Update the in-memory persisted list atomically for this user
      _persistedReviews
        ..clear()
        ..addAll(loaded);

      _loadedUserId = userId;
      _reviewsLoaded = true;
    } catch (_) {
      _reviewsLoaded = true;
    }
  }

  /// Loads all persisted bank SMS reviews from disk
  Future<List<ParsedBankTransaction>> getPersistedReviews() async {
    if (!_reviewsLoaded || _loadedUserId != _userId) {
      await preload(userId: _userId);
    }
    return List.unmodifiable(_persistedReviews);
  }

  /// Cleans persisted reviews to strictly keep only transactions matching currently registered bank accounts.
  /// If the user has 0 registered accounts, clears all persisted reviews from memory and disk.
  Future<List<ParsedBankTransaction>> cleanReviewsMatchingRegisteredAccounts(
    List<RegisteredBankAccount> accounts,
  ) async {
    if (!_reviewsLoaded || _loadedUserId != _userId) {
      await preload(userId: _userId);
    }

    if (accounts.isEmpty) {
      _persistedReviews.clear();
      await _saveReviewsToDisk();
      return const [];
    }

    final allowedBanks = accounts.map((a) => a.bankCode.toUpperCase()).toSet();
    _persistedReviews.retainWhere((tx) => allowedBanks.contains(tx.bankCode.toUpperCase()));
    await _saveReviewsToDisk();
    return List.unmodifiable(_persistedReviews);
  }

  /// Persists review items list to disk atomically
  Future<void> _saveReviewsToDisk() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_reviewFileName');
      final data = jsonEncode(_persistedReviews.map((t) => t.toJson()).toList());
      await file.writeAsString(data, flush: true);
    } catch (_) {}
  }

  /// Persists a single review item
  Future<void> persistReviewItem(ParsedBankTransaction tx) async {
    if (!_reviewsLoaded || _loadedUserId != _userId) {
      await preload(userId: _userId);
    }

    final idx = _persistedReviews.indexWhere((e) =>
        (tx.transactionReference != null && e.transactionReference == tx.transactionReference) ||
        e.fingerprint == tx.fingerprint);

    if (idx >= 0) {
      final existing = _persistedReviews[idx];
      // Keep confirmed/rejected status
      if (existing.reviewStatus == SmsReviewStatus.confirmed ||
          existing.reviewStatus == SmsReviewStatus.rejected) {
        return;
      }
      _persistedReviews[idx] = tx;
    } else {
      _persistedReviews.insert(0, tx);
    }

    _persistedReviews.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    await _saveReviewsToDisk();
  }

  /// Persists multiple review items
  Future<void> persistReviewItems(List<ParsedBankTransaction> txs) async {
    if (!_reviewsLoaded || _loadedUserId != _userId) {
      await preload(userId: _userId);
    }

    for (final tx in txs) {
      final idx = _persistedReviews.indexWhere((e) =>
          (tx.transactionReference != null && e.transactionReference == tx.transactionReference) ||
          e.fingerprint == tx.fingerprint);

      if (idx >= 0) {
        final existing = _persistedReviews[idx];
        if (existing.reviewStatus == SmsReviewStatus.confirmed ||
            existing.reviewStatus == SmsReviewStatus.rejected) {
          continue;
        }
        _persistedReviews[idx] = tx;
      } else {
        _persistedReviews.add(tx);
      }
    }

    _persistedReviews.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    await _saveReviewsToDisk();
  }

  /// Marks a review item as confirmed and saves to disk
  Future<void> markReviewConfirmed(String fingerprint, {String? targetAccountId}) async {
    if (!_reviewsLoaded || _loadedUserId != _userId) {
      await preload(userId: _userId);
    }
    final idx = _persistedReviews.indexWhere((e) => e.fingerprint == fingerprint);
    if (idx >= 0) {
      _persistedReviews[idx] = _persistedReviews[idx].copyWith(
        reviewStatus: SmsReviewStatus.confirmed,
        matchedAccountId: targetAccountId ?? _persistedReviews[idx].matchedAccountId,
      );
      await _saveReviewsToDisk();
    }
  }

  /// Marks a review item as rejected and saves to disk
  Future<void> markReviewRejected(String fingerprint) async {
    if (!_reviewsLoaded || _loadedUserId != _userId) {
      await preload(userId: _userId);
    }
    final idx = _persistedReviews.indexWhere((e) => e.fingerprint == fingerprint);
    if (idx >= 0) {
      _persistedReviews[idx] = _persistedReviews[idx].copyWith(
        reviewStatus: SmsReviewStatus.rejected,
      );
      await _saveReviewsToDisk();
    }
  }

  /// Rejects a detected transaction durably
  Future<void> rejectTransaction(ParsedBankTransaction tx) async {
    await markReviewRejected(tx.fingerprint);
  }

  BankSmsSyncRepository({
    required this._transactionRepository,
    String userId = 'local_user',
    FlutterSecureStorage? storage,
    BankSmsParserRegistry? parserRegistry,
    DuplicateDetector? duplicateDetector,
  }) : _userId = userId,
       _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(encryptedSharedPreferences: true),
           ),
       _parserRegistry = parserRegistry ?? BankSmsParserRegistry(),
       _duplicateDetector = duplicateDetector ?? DuplicateDetector();

  BankSmsParserRegistry get parserRegistry => _parserRegistry;
  DuplicateDetector get duplicateDetector => _duplicateDetector;

  // -------------------------------------------------------------
  // Registered Bank Accounts (Mandatory Monitoring Management)
  // -------------------------------------------------------------

  /// Loads all registered bank accounts from encrypted local storage
  Future<List<RegisteredBankAccount>> getRegisteredAccounts() async {
    try {
      final raw = await _storage.read(key: _keyRegisteredAccounts);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        final loaded = decoded
            .map(
              (item) =>
                  RegisteredBankAccount.fromJson(item as Map<String, dynamic>),
            )
            .toList();
        _inMemoryRegisteredAccounts
          ..clear()
          ..addAll(loaded);
        return loaded;
      }
    } catch (_) {}
    return List.unmodifiable(_inMemoryRegisteredAccounts);
  }

  /// Adds a new registered bank account
  Future<void> saveRegisteredAccount(RegisteredBankAccount account) async {
    // 1. Maintain in-memory cache
    _inMemoryRegisteredAccounts.removeWhere(
      (a) =>
          a.id == account.id ||
          (a.bankCode.toUpperCase() == account.bankCode.toUpperCase() &&
              a.accountSuffix == account.accountSuffix),
    );
    _inMemoryRegisteredAccounts.add(account);

    // 2. Persist safely to secure storage
    try {
      await _storage.write(
        key: _keyRegisteredAccounts,
        value: jsonEncode(
          _inMemoryRegisteredAccounts.map((a) => a.toJson()).toList(),
        ),
      );
    } catch (_) {}
  }

  /// Updates an existing registered bank account
  Future<void> updateRegisteredAccount(RegisteredBankAccount account) async {
    final index = _inMemoryRegisteredAccounts.indexWhere(
      (a) => a.id == account.id,
    );
    if (index >= 0) {
      _inMemoryRegisteredAccounts[index] = account;
    } else {
      _inMemoryRegisteredAccounts.add(account);
    }
    try {
      await _storage.write(
        key: _keyRegisteredAccounts,
        value: jsonEncode(
          _inMemoryRegisteredAccounts.map((a) => a.toJson()).toList(),
        ),
      );
    } catch (_) {}
  }

  /// Deletes a registered bank account
  Future<void> deleteRegisteredAccount(String id) async {
    _inMemoryRegisteredAccounts.removeWhere((a) => a.id == id);
    try {
      await _storage.write(
        key: _keyRegisteredAccounts,
        value: jsonEncode(
          _inMemoryRegisteredAccounts.map((a) => a.toJson()).toList(),
        ),
      );
    } catch (_) {}
  }

  /// Toggles monitoring status for a registered bank account
  Future<void> toggleAccountMonitoring(String id, bool isEnabled) async {
    final index = _inMemoryRegisteredAccounts.indexWhere((a) => a.id == id);
    if (index >= 0) {
      _inMemoryRegisteredAccounts[index] = _inMemoryRegisteredAccounts[index]
          .copyWith(isMonitoringEnabled: isEnabled);
    }
    try {
      await _storage.write(
        key: _keyRegisteredAccounts,
        value: jsonEncode(
          _inMemoryRegisteredAccounts.map((a) => a.toJson()).toList(),
        ),
      );
    } catch (_) {}
  }

  /// Loads user enabled/disabled bank settings
  Future<Map<String, bool>> getBankEnabledSettings() async {
    try {
      final raw = await _storage.read(key: _keyBankPreferences);
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        return decoded.map((k, v) => MapEntry(k, v == true));
      }
    } catch (_) {}

    // Default: all registered banks enabled
    return {
      for (final profile in _parserRegistry.getAllProfiles())
        profile.code: true,
    };
  }

  /// Saves user enabled/disabled bank settings
  Future<void> saveBankEnabledSettings(Map<String, bool> settings) async {
    await _storage.write(key: _keyBankPreferences, value: jsonEncode(settings));
  }

  /// Gets account mappings: Map of `"$bankCode:$accountSuffix"` -> `hisabeAccountId`
  Future<Map<String, String>> getAccountMappings() async {
    try {
      final raw = await _storage.read(key: _keyAccountMappings);
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        return decoded.map((k, v) => MapEntry(k, v.toString()));
      }
    } catch (_) {}
    return {};
  }

  /// Maps a bank account identifier to a HISABE Account
  Future<void> saveAccountMapping({
    required String bankCode,
    String? accountSuffix,
    required String hisabeAccountId,
  }) async {
    final current = await getAccountMappings();
    final key = '$bankCode:${accountSuffix ?? "DEFAULT"}';
    current[key] = hisabeAccountId;
    await _storage.write(key: _keyAccountMappings, value: jsonEncode(current));
  }

  /// Parses raw SMS input string and strictly matches to user's registered bank accounts
  ParsedBankTransaction parseRawSms({
    required String senderId,
    required String message,
    DateTime? timestamp,
    List<RegisteredBankAccount> registeredAccounts = const [],
  }) {
    final parsed = _parserRegistry.parseSms(
      senderId: senderId,
      message: message,
      timestamp: timestamp,
    );

    if (parsed.parsingStatus == ParsingStatus.parsed) {
      // HISABE core privacy & business logic rule:
      // Only monitor and process SMS matching explicitly registered accounts.
      // If no accounts are registered, do not process or save SMS messages.
      if (registeredAccounts.isEmpty) {
        return parsed.copyWith(
          parsingStatus: ParsingStatus.unsupported,
          failureReason: 'No registered bank account to match against.',
        );
      }

      // Check if user has registered an account for this specific bank
      final hasBankMatch = registeredAccounts.any(
        (a) => a.bankCode.toUpperCase() == parsed.bankCode.toUpperCase(),
      );
      if (!hasBankMatch) {
        return parsed.copyWith(
          parsingStatus: ParsingStatus.unsupported,
          failureReason: 'Unregistered bank sender: ${parsed.bankName}',
        );
      }

      // Check if already in persistent reviews (so confirmed/rejected state is preserved)
      final existingIdx = _persistedReviews.indexWhere((e) =>
          (parsed.transactionReference != null && e.transactionReference == parsed.transactionReference) ||
          e.fingerprint == parsed.fingerprint);
      if (existingIdx >= 0) {
        return _persistedReviews[existingIdx];
      }

      ParsedBankTransaction effectiveTx = parsed;

      // Match against user's registered bank accounts
      final matchResult = AccountMatcher.match(
        transaction: parsed,
        registeredAccounts: registeredAccounts,
      );

      if (matchResult.isMatched) {
        final matchedAcc = matchResult.matchedAccount!;
        effectiveTx = parsed.copyWith(
          accountMatchStatus: AccountMatchStatus.matched,
          matchedAccountId: matchedAcc.id,
          matchedAccountName: matchedAcc.accountDisplayName,
          matchedAccountMasked: matchedAcc.maskedAccountNumber,
          reviewStatus: SmsReviewStatus.needsReview,
        );
      } else {
        // Unmatched account requires user selection
        effectiveTx = parsed.copyWith(
          accountMatchStatus: AccountMatchStatus.unmatched,
          failureReason: matchResult.failureReason,
          reviewStatus: SmsReviewStatus.accountSelectionRequired,
        );
      }

      // Check for duplicates
      final dupCheck = _duplicateDetector.checkDuplicate(effectiveTx);
      if (dupCheck.isDuplicate) {
        return effectiveTx.copyWith(
          isDuplicateCandidate: true,
          duplicateMatchId:
              dupCheck.matchedReference ?? dupCheck.matchedFingerprint,
          failureReason: dupCheck.reason,
          reviewStatus: SmsReviewStatus.possibleDuplicate,
        );
      }

      return effectiveTx;
    }

    return parsed;
  }

  /// Confirms and commits a detected bank transaction into the existing HISABE transactions API
  Future<TransactionModel> confirmTransaction({
    required ParsedBankTransaction detectedTx,
    required String targetAccountId,
    required String category,
    String? customNote,
  }) async {
    // 1. Validate transaction integrity
    final validation = SmsTransactionValidator.validate(detectedTx);
    if (!validation.isValid) {
      throw ArgumentError(
        'Cannot confirm invalid transaction: ${validation.errors.join(", ")}',
      );
    }

    // 2. Prevent duplicate commit
    final dupCheck = _duplicateDetector.checkDuplicate(detectedTx);
    if (dupCheck.isExactMatch) {
      throw StateError(
        'Transaction ${detectedTx.transactionReference} has already been recorded.',
      );
    }

    final isIncome = detectedTx.direction == BankTransactionDirection.income;
    final txType = isIncome ? 'income' : 'expense';

    final baseNote = customNote != null && customNote.trim().isNotEmpty
        ? customNote.trim()
        : null;
    final note = baseNote != null ? '[Bank SMS] $baseNote' : null;

    // 4. Submit via existing authenticated HISABE transaction repository
    final saved = await _transactionRepository.createTransaction(
      amount: detectedTx.amount,
      type: txType,
      accountId: targetAccountId,
      category: category,
      date: detectedTx.transactionDate,
      note: note,
    );

    // 5. Mark review item confirmed in persistent storage
    await markReviewConfirmed(detectedTx.fingerprint, targetAccountId: targetAccountId);

    // 6. Register in duplicate detector
    _duplicateDetector.registerRecordedTransaction(
      bankCode: detectedTx.bankCode,
      accountSuffix: detectedTx.accountSuffix,
      reference: detectedTx.transactionReference,
      fingerprint: detectedTx.fingerprint,
    );

    return saved;
  }

  /// Batch confirms multiple detected transactions to backend in one single API call
  Future<List<TransactionModel>> confirmBatchTransactions({
    required List<ParsedBankTransaction> detectedTxs,
    required String targetAccountId,
    String defaultCategory = 'General',
    Map<String, String>? categoryOverrides,
  }) async {
    final validTxs = <ParsedBankTransaction>[];
    final items = <Map<String, dynamic>>[];

    for (final tx in detectedTxs) {
      final validation = SmsTransactionValidator.validate(tx);
      if (!validation.isValid) continue;

      final dup = _duplicateDetector.checkDuplicate(tx);
      if (dup.isExactMatch) continue;

      final chosenCategory =
          categoryOverrides?[tx.fingerprint] ??
          (tx.direction == BankTransactionDirection.income
              ? 'Salary & Income'
              : defaultCategory);

        final isIncome = tx.direction == BankTransactionDirection.income;
        final partyLabel = isIncome
            ? 'From: ${tx.senderName ?? tx.senderOrCounterparty ?? "Sender"}'
            : 'To: ${tx.receiverName ?? tx.senderOrCounterparty ?? "Receiver"}';

        validTxs.add(tx);
        items.add({
          'accountId': targetAccountId,
          'amount': tx.amount,
          'type': isIncome ? 'income' : 'expense',
          'category': chosenCategory,
          'date': tx.transactionDate.toIso8601String().split('T')[0],
          'reference': tx.transactionReference,
          'bankCode': tx.bankCode,
          'note': [
            '[Bank SMS] $partyLabel',
            if (tx.transactionReference != null)
              'Ref: ${tx.transactionReference}',
            'Bank: ${tx.bankName}',
          ].join(' | '),
        });
    }

    if (items.isEmpty) return [];

    final savedList = await _transactionRepository.syncBatchTransactions(items);

    // Register all in duplicate detector & mark persisted reviews confirmed
    for (final tx in validTxs) {
      _duplicateDetector.registerRecordedTransaction(
        bankCode: tx.bankCode,
        accountSuffix: tx.accountSuffix,
        reference: tx.transactionReference,
        fingerprint: tx.fingerprint,
      );
      await markReviewConfirmed(tx.fingerprint, targetAccountId: targetAccountId);
    }

    return savedList;
  }

  /// Links a possible duplicate SMS review item to an existing transaction without creating a duplicate.
  Future<void> linkExistingTransaction({
    required ParsedBankTransaction detectedTx,
    String? targetAccountId,
  }) async {
    _duplicateDetector.registerRecordedTransaction(
      bankCode: detectedTx.bankCode,
      accountSuffix: detectedTx.accountSuffix,
      reference: detectedTx.transactionReference,
      fingerprint: detectedTx.fingerprint,
    );
    await markReviewConfirmed(
      detectedTx.fingerprint,
      targetAccountId: targetAccountId ?? detectedTx.matchedAccountId,
    );
  }
}
