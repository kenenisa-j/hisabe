import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hisabe_mobile/core/database/database_provider.dart';
import 'package:hisabe_mobile/features/transactions/data/transaction_repository.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/data/bank_sms_sync_repository.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/matching/account_matcher.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/registered_bank_account.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/services/automatic_sms_listener_service.dart';

class BankSmsSyncState {
  final bool isMasterEnabled;
  final Map<String, bool> enabledBanks;
  final Map<String, String> accountMappings;
  final List<RegisteredBankAccount> registeredAccounts;
  final List<ParsedBankTransaction> detectedTransactions;
  final bool isLoading;
  final String? errorMessage;
  final String? statusMessage;

  const BankSmsSyncState({
    this.isMasterEnabled = true,
    this.enabledBanks = const {},
    this.accountMappings = const {},
    this.registeredAccounts = const [],
    this.detectedTransactions = const [],
    this.isLoading = false,
    this.errorMessage,
    this.statusMessage,
  });

  BankSmsSyncState copyWith({
    bool? isMasterEnabled,
    Map<String, bool>? enabledBanks,
    Map<String, String>? accountMappings,
    List<RegisteredBankAccount>? registeredAccounts,
    List<ParsedBankTransaction>? detectedTransactions,
    bool? isLoading,
    String? errorMessage,
    String? statusMessage,
  }) {
    return BankSmsSyncState(
      isMasterEnabled: isMasterEnabled ?? this.isMasterEnabled,
      enabledBanks: enabledBanks ?? this.enabledBanks,
      accountMappings: accountMappings ?? this.accountMappings,
      registeredAccounts: registeredAccounts ?? this.registeredAccounts,
      detectedTransactions: detectedTransactions ?? this.detectedTransactions,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}

class BankSmsSyncNotifier extends StateNotifier<BankSmsSyncState> {
  final BankSmsSyncRepository _repository;

  BankSmsSyncNotifier(this._repository) : super(const BankSmsSyncState()) {
    _init();
  }

  Future<void> _init() async {
    state = state.copyWith(isLoading: true);
    try {
      final bankSettings = await _repository.getBankEnabledSettings();
      final mappings = await _repository.getAccountMappings();
      final accounts = await _repository.getRegisteredAccounts();
      final persistedReviews = await _repository.cleanReviewsMatchingRegisteredAccounts(accounts);
      state = state.copyWith(
        enabledBanks: bankSettings,
        accountMappings: mappings,
        registeredAccounts: accounts,
        detectedTransactions: persistedReviews,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load bank sync preferences: $e',
      );
    }
  }

  /// Reload persisted SMS reviews from disk storage, strictly filtered by registered accounts
  Future<void> reloadPersistedReviews() async {
    final persisted = await _repository.cleanReviewsMatchingRegisteredAccounts(state.registeredAccounts);
    state = state.copyWith(detectedTransactions: persisted);
  }

  /// Reload registered bank accounts from storage and clean reviews
  Future<void> reloadRegisteredAccounts() async {
    final accounts = await _repository.getRegisteredAccounts();
    final persisted = await _repository.cleanReviewsMatchingRegisteredAccounts(accounts);
    state = state.copyWith(
      registeredAccounts: accounts,
      detectedTransactions: persisted,
    );
  }

  /// Add a new registered bank account (optimistic update + persistent save)
  Future<void> addRegisteredAccount(RegisteredBankAccount account) async {
    final list = List<RegisteredBankAccount>.from(state.registeredAccounts);
    list.removeWhere((a) =>
        a.id == account.id ||
        (a.bankCode.toUpperCase() == account.bankCode.toUpperCase() &&
            a.accountSuffix == account.accountSuffix));
    list.add(account);
    state = state.copyWith(registeredAccounts: list);

    await _repository.saveRegisteredAccount(account);
    await reloadRegisteredAccounts();
  }

  /// Update an existing registered bank account
  Future<void> updateRegisteredAccount(RegisteredBankAccount account) async {
    final list = state.registeredAccounts.map((a) => a.id == account.id ? account : a).toList();
    state = state.copyWith(registeredAccounts: list);

    await _repository.updateRegisteredAccount(account);
    await reloadRegisteredAccounts();
  }

  /// Delete a registered bank account
  Future<void> deleteRegisteredAccount(String id) async {
    final list = state.registeredAccounts.where((a) => a.id != id).toList();
    state = state.copyWith(registeredAccounts: list);

    await _repository.deleteRegisteredAccount(id);
    await reloadRegisteredAccounts();
  }

  /// Toggle monitoring for an individual registered bank account (optimistic toggle)
  Future<void> toggleAccountMonitoring(String id, bool isEnabled) async {
    final list = state.registeredAccounts.map((a) {
      if (a.id == id) {
        return a.copyWith(isMonitoringEnabled: isEnabled);
      }
      return a;
    }).toList();
    state = state.copyWith(registeredAccounts: list);

    await _repository.toggleAccountMonitoring(id, isEnabled);
  }

  /// Toggle master enable/disable for bank SMS sync
  void setMasterEnabled(bool enabled) {
    state = state.copyWith(isMasterEnabled: enabled);
  }

  /// Toggle specific bank provider
  Future<void> toggleBank(String bankCode, bool enabled) async {
    final updated = Map<String, bool>.from(state.enabledBanks);
    updated[bankCode] = enabled;
    state = state.copyWith(enabledBanks: updated);
    await _repository.saveBankEnabledSettings(updated);
  }

  /// Map a bank account identifier to a HISABE account ID
  Future<void> setAccountMapping({
    required String bankCode,
    String? accountSuffix,
    required String hisabeAccountId,
  }) async {
    await _repository.saveAccountMapping(
      bankCode: bankCode,
      accountSuffix: accountSuffix,
      hisabeAccountId: hisabeAccountId,
    );
    final mappings = await _repository.getAccountMappings();
    state = state.copyWith(accountMappings: mappings);
  }

  /// Imports and parses a single SMS notification against user's registered bank accounts
  Future<ParsedBankTransaction?> importSms({
    required String senderId,
    required String message,
    DateTime? timestamp,
  }) async {
    // Only scan/import SMS if user has added at least one bank account
    if (state.registeredAccounts.isEmpty) {
      return null;
    }

    final parsed = _repository.parseRawSms(
      senderId: senderId,
      message: message,
      timestamp: timestamp,
      registeredAccounts: state.registeredAccounts,
    );

    // Process and persist valid transactions
    if (parsed.parsingStatus == ParsingStatus.parsed) {
      await _repository.persistReviewItem(parsed);
      await reloadPersistedReviews();
      state = state.copyWith(
        statusMessage: 'Detected transaction from ${parsed.bankName}',
      );
    }

    return parsed;
  }

  /// Scans entire device SMS inbox for all bank and mobile money messages.
  /// Guarantees that no real bank message is missed.
  Future<int> scanAllInboxMessages({
    int daysRange = 0,
    required AutomaticSmsListenerService smsService,
  }) async {
    // HISABE only monitors SMS for registered bank accounts.
    if (state.registeredAccounts.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        statusMessage: 'Please register a bank account first before scanning SMS.',
      );
      return 0;
    }

    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final cutoffDate = daysRange > 0
          ? DateTime.now().subtract(Duration(days: daysRange))
          : null;

      final rawMessages = await smsService.scanInbox(
        senderFilter: 'ALL',
        startTime: cutoffDate,
      );

      final List<ParsedBankTransaction> newlyDetected = [];

      for (final raw in rawMessages) {
        final sender = raw['sender']?.toString() ?? '';
        final message = raw['message']?.toString() ?? '';
        final rawTimestamp = raw['timestamp'];
        DateTime? dt;
        if (rawTimestamp is int) {
          dt = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
        }

        final parsed = _repository.parseRawSms(
          senderId: sender,
          message: message,
          timestamp: dt,
          registeredAccounts: state.registeredAccounts,
        );

        if (parsed.parsingStatus == ParsingStatus.parsed) {
          newlyDetected.add(parsed);
        }
      }

      // Persist newly detected items durably to disk
      await _repository.persistReviewItems(newlyDetected);
      await reloadPersistedReviews();

      state = state.copyWith(
        isLoading: false,
        statusMessage: 'Scanned ${rawMessages.length} SMS messages, found ${newlyDetected.length} bank transactions.',
      );

      return newlyDetected.length;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to scan SMS inbox: $e',
      );
      return 0;
    }
  }

  /// Scans device SMS inbox strictly filtered to a specific registered bank account
  /// within the requested time range [daysRange].
  Future<List<ParsedBankTransaction>> scanAccountTransactions({
    required RegisteredBankAccount account,
    required int daysRange,
    required AutomaticSmsListenerService smsService,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final cutoffDate = daysRange > 0
          ? DateTime.now().subtract(Duration(days: daysRange))
          : null;

      final rawMessages = await smsService.scanInbox(
        senderFilter: account.bankCode,
        startTime: cutoffDate,
      );

      final List<ParsedBankTransaction> matchedTransactions = [];

      for (final raw in rawMessages) {
        final sender = raw['sender']?.toString() ?? account.bankCode;
        final message = raw['message']?.toString() ?? '';
        final rawTimestamp = raw['timestamp'];
        DateTime? dt;
        if (rawTimestamp is int) {
          dt = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
        }

        // 1. Strict parser: ignores non-transaction / OTP messages
        final parsed = _repository.parserRegistry.parseSms(
          senderId: sender,
          message: message,
          timestamp: dt,
        );

        if (parsed.parsingStatus != ParsingStatus.parsed) {
          continue; // Strictly skip non-transaction SMS
        }

        // Cross-bank isolation: parsed bank MUST strictly match the registered account's bank!
        if (parsed.bankCode.toUpperCase() != account.bankCode.toUpperCase()) {
          continue;
        }

        // Currency isolation: transaction currency MUST match registered account currency!
        if (parsed.currency.toUpperCase() != account.currency.toUpperCase()) {
          continue;
        }

        // 2. Strict account matcher: ONLY matches against THIS account
        final matchResult = AccountMatcher.match(
          transaction: parsed,
          registeredAccounts: [account],
        );

        if (!matchResult.isMatched) {
          continue; // Strictly skip messages from other accounts
        }

        final withMatch = parsed.copyWith(
          accountMatchStatus: AccountMatchStatus.matched,
          matchedAccountId: account.id,
          matchedAccountName: account.accountDisplayName,
          matchedAccountMasked: account.maskedAccountNumber,
          reviewStatus: SmsReviewStatus.needsReview,
        );

        // Check duplicate candidate
        final dup = _repository.duplicateDetector.checkDuplicate(withMatch);
        if (dup.isDuplicate) {
          matchedTransactions.add(withMatch.copyWith(
            isDuplicateCandidate: true,
            duplicateMatchId: dup.matchedReference ?? dup.matchedFingerprint,
            failureReason: dup.reason,
            reviewStatus: SmsReviewStatus.possibleDuplicate,
          ));
        } else {
          matchedTransactions.add(withMatch);
        }
      }

      // Persist matched transactions durably to disk
      await _repository.persistReviewItems(matchedTransactions);
      await reloadPersistedReviews();

      state = state.copyWith(
        isLoading: false,
        statusMessage:
            'Scanned ${matchedTransactions.length} transactions for ${account.accountDisplayName}',
      );

      return matchedTransactions;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to scan messages: $e',
      );
      return [];
    }
  }

  /// Scans inbox messages strictly for all the user's registered bank accounts.
  /// Never reads personal SMS or messages from unknown non-bank senders.
  Future<int> scanRegisteredAccountsOnly({
    int daysRange = 0,
    required AutomaticSmsListenerService smsService,
  }) async {
    if (state.registeredAccounts.isEmpty) return 0;
    state = state.copyWith(isLoading: true, errorMessage: null);

    int totalFound = 0;
    try {
      for (final account in state.registeredAccounts) {
        if (!account.isMonitoringEnabled) continue;
        final list = await scanAccountTransactions(
          account: account,
          daysRange: daysRange,
          smsService: smsService,
        );
        totalFound += list.length;
      }
      state = state.copyWith(
        isLoading: false,
        statusMessage: 'Scan complete: Found $totalFound new transactions across registered accounts.',
      );
      return totalFound;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to scan registered bank accounts: $e',
      );
      return totalFound;
    }
  }

  /// Confirms and commits a detected transaction to the backend
  Future<bool> confirmTransaction({
    required ParsedBankTransaction tx,
    required String targetAccountId,
    required String category,
    String? customNote,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _repository.confirmTransaction(
        detectedTx: tx,
        targetAccountId: targetAccountId,
        category: category,
        customNote: customNote,
      );

      await reloadPersistedReviews();

      state = state.copyWith(
        isLoading: false,
        statusMessage: 'Transaction successfully saved to account!',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to record transaction: $e',
      );
      return false;
    }
  }

  /// Rejects / discards a detected transaction
  Future<void> rejectTransaction(ParsedBankTransaction tx) async {
    await _repository.rejectTransaction(tx);
    await reloadPersistedReviews();
    state = state.copyWith(
      statusMessage: 'Transaction rejected and discarded.',
    );
  }

  /// Links a possible duplicate SMS review item to an existing transaction without creating a new one
  Future<void> linkToExistingTransaction(
    ParsedBankTransaction tx, {
    String? targetAccountId,
  }) async {
    await _repository.linkExistingTransaction(
      detectedTx: tx,
      targetAccountId: targetAccountId,
    );
    await reloadPersistedReviews();
    state = state.copyWith(
      statusMessage: 'Linked to your existing transaction.',
    );
  }

  /// Batch confirms multiple detected transactions in one single backend request
  Future<int> confirmBatch({
    required List<ParsedBankTransaction> transactions,
    required String targetAccountId,
    String defaultCategory = 'General',
    Map<String, String>? categoryOverrides,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final saved = await _repository.confirmBatchTransactions(
        detectedTxs: transactions,
        targetAccountId: targetAccountId,
        defaultCategory: defaultCategory,
        categoryOverrides: categoryOverrides,
      );

      final savedFingerprints = transactions.map((t) => t.fingerprint).toSet();
      final remaining = state.detectedTransactions
          .where((t) => !savedFingerprints.contains(t.fingerprint))
          .toList();

      state = state.copyWith(
        detectedTransactions: remaining,
        isLoading: false,
        statusMessage:
            '${saved.length} transactions synchronized successfully!',
      );
      return saved.length;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to batch sync transactions: $e',
      );
      return 0;
    }
  }

  /// Clears all detected transactions
  void clearAll() {
    state = state.copyWith(detectedTransactions: const []);
  }
}

final bankSmsSyncRepositoryProvider = Provider<BankSmsSyncRepository>((ref) {
  final txRepo = ref.watch(transactionRepositoryProvider);
  final userId = ref.watch(currentUserIdProvider);
  return BankSmsSyncRepository(transactionRepository: txRepo, userId: userId);
});

final bankSmsSyncNotifierProvider =
    StateNotifierProvider<BankSmsSyncNotifier, BankSmsSyncState>((ref) {
      final repo = ref.watch(bankSmsSyncRepositoryProvider);
      return BankSmsSyncNotifier(repo);
    });
