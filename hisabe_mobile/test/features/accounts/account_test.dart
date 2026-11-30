import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/core/network/api_client.dart';
import 'package:hisabe_mobile/core/storage/token_storage.dart';
import 'package:hisabe_mobile/features/accounts/data/account_repository.dart';
import 'package:hisabe_mobile/features/accounts/domain/models/account.dart';
import 'package:hisabe_mobile/features/accounts/domain/models/account_type.dart';
import 'package:hisabe_mobile/features/accounts/presentation/screens/accounts_screen.dart';
import 'package:hisabe_mobile/features/accounts/presentation/widgets/account_card_tile.dart';
import 'package:hisabe_mobile/features/dashboard/presentation/providers/dashboard_provider.dart';

class MockTokenStorage extends TokenStorage {
  @override
  Future<String?> getToken() async => 'mock_token';
  @override
  Future<void> deleteToken() async {}
}

void main() {
  group('Phase 8 — Step 8.1 & 8.2: Account Types & Balances', () {
    test('AccountType maps all required money source types correctly', () {
      expect(AccountType.fromString('cash'), equals(AccountType.cash));
      expect(AccountType.fromString('bank'), equals(AccountType.bank));
      expect(AccountType.fromString('bank_account'), equals(AccountType.bank));
      expect(AccountType.fromString('mobile_money'), equals(AccountType.mobileMoney));
      expect(AccountType.fromString('telebirr'), equals(AccountType.mobileMoney));
      expect(AccountType.fromString('cbe_birr'), equals(AccountType.mobileMoney));
      expect(AccountType.fromString('savings'), equals(AccountType.savings));
      expect(AccountType.fromString('savings_account'), equals(AccountType.savings));
      // Fallback
      expect(AccountType.fromString('unknown_type'), equals(AccountType.bank));
    });

    test('Account model correctly parses all properties and balance from JSON', () {
      final json = {
        'id': 'acc-101',
        'name': 'Commercial Bank of Ethiopia',
        'type': 'bank',
        'balance': 24500.50,
        'currency': 'ETB',
        'is_archived': false,
      };

      final account = Account.fromJson(json);
      expect(account.id, equals('acc-101'));
      expect(account.name, equals('Commercial Bank of Ethiopia'));
      expect(account.type, equals('bank'));
      expect(account.balance, equals(24500.50));
      expect(account.currency, equals('ETB'));
      expect(account.isArchived, isFalse);
    });

    test('Account.copyWith preserves and updates fields correctly', () {
      const account = Account(
        id: 'acc-1',
        name: 'Pocket Cash',
        type: 'cash',
        balance: 1500.0,
        currency: 'ETB',
        isArchived: false,
      );

      final updated = account.copyWith(
        name: 'Main Cash Wallet',
        balance: 2000.0,
        isArchived: true,
      );

      expect(updated.id, equals('acc-1'));
      expect(updated.name, equals('Main Cash Wallet'));
      expect(updated.type, equals('cash'));
      expect(updated.balance, equals(2000.0));
      expect(updated.isArchived, isTrue);
    });
  });

  group('Phase 8 — Step 8.3 to 8.6: AccountRepository Operations', () {
    test('createAccount issues validated POST request with initial balance', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.method, equals('POST'));
            expect(options.path, contains('/accounts'));
            expect(options.data['name'], equals('Telebirr Wallet'));
            expect(options.data['type'], equals('mobile_money'));
            expect(options.data['balance'], equals(5000.0));
            expect(options.data['currency'], equals('ETB'));

            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 201,
                data: {
                  'success': true,
                  'data': {
                    'id': 'acc-telebirr-1',
                    'name': 'Telebirr Wallet',
                    'type': 'mobile_money',
                    'balance': 5000.0,
                    'currency': 'ETB',
                    'is_archived': false,
                  },
                },
              ),
            );
          },
        ),
      );

      final apiClient = ApiClient(tokenStorage: MockTokenStorage(), dio: dio);
      final repository = AccountRepository(apiClient: apiClient);

      final created = await repository.createAccount(
        name: 'Telebirr Wallet',
        type: 'mobile_money',
        initialBalance: 5000.0,
        currency: 'ETB',
      );

      expect(created.id, equals('acc-telebirr-1'));
      expect(created.name, equals('Telebirr Wallet'));
      expect(created.balance, equals(5000.0));
    });

    test('updateAccount issues PUT request with permitted modified fields', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.method, equals('PUT'));
            expect(options.path, contains('/accounts/acc-101'));
            expect(options.data['name'], equals('CBE Main Checking'));
            expect(options.data['currency'], equals('USD'));

            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': {
                    'id': 'acc-101',
                    'name': 'CBE Main Checking',
                    'type': 'bank',
                    'balance': 1200.0,
                    'currency': 'USD',
                    'is_archived': false,
                  },
                },
              ),
            );
          },
        ),
      );

      final apiClient = ApiClient(tokenStorage: MockTokenStorage(), dio: dio);
      final repository = AccountRepository(apiClient: apiClient);

      final updated = await repository.updateAccount(
        id: 'acc-101',
        name: 'CBE Main Checking',
        currency: 'USD',
      );

      expect(updated.name, equals('CBE Main Checking'));
      expect(updated.currency, equals('USD'));
    });

    test('setAccountArchived updates deactivation status preserving history', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.method, equals('PUT'));
            expect(options.path, contains('/accounts/acc-101'));
            expect(options.data['isArchived'], isTrue);

            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': {
                    'id': 'acc-101',
                    'name': 'CBE Old',
                    'type': 'bank',
                    'balance': 0.0,
                    'currency': 'ETB',
                    'is_archived': true,
                  },
                },
              ),
            );
          },
        ),
      );

      final apiClient = ApiClient(tokenStorage: MockTokenStorage(), dio: dio);
      final repository = AccountRepository(apiClient: apiClient);

      final deactivated = await repository.setAccountArchived(
        id: 'acc-101',
        isArchived: true,
      );

      expect(deactivated.isArchived, isTrue);
    });

    test('transferFunds issues POST to /transfers with atomic payload', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.method, equals('POST'));
            expect(options.path, contains('/transfers'));
            expect(options.data['fromAccountId'], equals('acc-source-1'));
            expect(options.data['toAccountId'], equals('acc-dest-2'));
            expect(options.data['amount'], equals(1200.0));
            expect(options.data['description'], equals('Rent deposit'));

            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 201,
                data: {'success': true, 'message': 'Transfer completed'},
              ),
            );
          },
        ),
      );

      final apiClient = ApiClient(tokenStorage: MockTokenStorage(), dio: dio);
      final repository = AccountRepository(apiClient: apiClient);

      await expectLater(
        repository.transferFunds(
          sourceAccountId: 'acc-source-1',
          destinationAccountId: 'acc-dest-2',
          amount: 1200.0,
          note: 'Rent deposit',
        ),
        completes,
      );
    });
  });

  group('Phase 8 — Step 8.1 & 8.2 & 8.5: UI Presentation Tests', () {
    testWidgets('AccountCardTile renders account details, balance, and deactivated tag', (tester) async {
      const activeAccount = Account(
        id: 'acc-act',
        name: 'Awash Bank',
        type: 'bank',
        balance: 7500.25,
        currency: 'ETB',
        isArchived: false,
      );

      const archivedAccount = Account(
        id: 'acc-arch',
        name: 'Old Wallet',
        type: 'cash',
        balance: 0.0,
        currency: 'ETB',
        isArchived: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AccountCardTile(account: activeAccount, onTap: () {}),
                AccountCardTile(account: archivedAccount, onTap: () {}),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Awash Bank'), findsOneWidget);
      expect(find.text('Bank Account'), findsOneWidget);
      expect(find.text('ETB 7,500.25'), findsOneWidget);

      expect(find.text('Old Wallet'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);
      expect(find.text('Deactivated'), findsOneWidget);
    });

    testWidgets('AccountsScreen displays combined net worth and separates active/deactivated accounts', (tester) async {
      final accounts = [
        const Account(
          id: '1',
          name: 'CBE Checking',
          type: 'bank',
          balance: 10000.0,
          currency: 'ETB',
          isArchived: false,
        ),
        const Account(
          id: '2',
          name: 'Telebirr',
          type: 'mobile_money',
          balance: 3000.0,
          currency: 'ETB',
          isArchived: false,
        ),
        const Account(
          id: '3',
          name: 'Closed Savings',
          type: 'savings',
          balance: 0.0,
          currency: 'ETB',
          isArchived: true,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userAccountsProvider.overrideWith((ref) => Future.value(accounts)),
          ],
          child: const MaterialApp(
            home: AccountsScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Combined Net Worth should be 10000 + 3000 = 13000 (active only)
      expect(find.text('Combined Net Worth'), findsOneWidget);
      expect(find.text('ETB 13,000.00'), findsOneWidget);
      expect(find.text('Across 2 active accounts'), findsOneWidget);

      // Section headers
      expect(find.text('Active Accounts (2)'), findsOneWidget);
      expect(find.text('Deactivated Accounts (1)'), findsOneWidget);
      expect(find.text('Financial history and past transactions are preserved.'), findsOneWidget);

      // Accounts rendered
      expect(find.text('CBE Checking'), findsOneWidget);
      expect(find.text('Telebirr'), findsOneWidget);
      expect(find.text('Closed Savings'), findsOneWidget);
    });
  });
}
