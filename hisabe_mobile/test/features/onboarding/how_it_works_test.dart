import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/core/storage/token_storage.dart';
import 'package:hisabe_mobile/features/onboarding/data/tutorial_step_data.dart';
import 'package:hisabe_mobile/features/onboarding/presentation/screens/how_it_works_screen.dart';

class MockTokenStorage extends TokenStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

void main() {
  group('How to Use HISABE Feature Tests', () {
    test('TutorialData has 3 core principles and 6 steps', () {
      expect(TutorialData.corePrinciples.length, equals(3));
      expect(TutorialData.steps.length, equals(6));

      expect(TutorialData.corePrinciples[0].title, contains('Password'));
      expect(TutorialData.corePrinciples[1].title, contains('Income and Expenses'));
      expect(TutorialData.corePrinciples[2].title, contains('SMS'));

      expect(TutorialData.steps[0].title, equals('Set Up Your Accounts'));
      expect(TutorialData.steps[1].title, equals('Record Income & Expenses'));
      expect(TutorialData.steps[2].title, equals('Connect Bank SMS (Optional)'));
      expect(TutorialData.steps[3].title, equals('Set Budgets & Savings Goals'));
      expect(TutorialData.steps[4].title, equals('Track Debts & Loans'));
      expect(TutorialData.steps[5].title, equals('Financial Overview & Reports'));
    });

    testWidgets('Renders Introduction Page with core principles and 6 steps', (tester) async {
      final mockStorage = MockTokenStorage();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(mockStorage),
          ],
          child: const MaterialApp(
            home: HowItWorksScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify intro header
      expect(find.text('How to Use'), findsOneWidget);
      expect(find.text('HISABE'), findsWidgets);
      expect(find.text('Start Learning'), findsOneWidget);
      expect(find.text("I'll Explore Later"), findsOneWidget);

      // Verify Core Principles
      expect(find.text('Core Principles'), findsOneWidget);
      expect(find.text('Your Bank Password Stays Private'), findsOneWidget);
      expect(find.text('Record Your Income and Expenses'), findsOneWidget);
      expect(find.text('Track Bank Transactions with SMS'), findsOneWidget);

      // Verify Step-by-Step list
      expect(find.text('How to Use — Steps'), findsOneWidget);
      expect(find.text('6 Steps'), findsOneWidget);
      expect(find.text('Set Up Your Accounts'), findsOneWidget);
      expect(find.text('Record Income & Expenses'), findsOneWidget);
      expect(find.text('Connect Bank SMS (Optional)'), findsOneWidget);
      expect(find.text('Set Budgets & Savings Goals'), findsOneWidget);
      expect(find.text('Track Debts & Loans'), findsOneWidget);
      expect(find.text('Financial Overview & Reports'), findsOneWidget);
    });

    testWidgets('Tapping Start Learning navigates to Step 1', (tester) async {
      final mockStorage = MockTokenStorage();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(mockStorage),
          ],
          child: const MaterialApp(
            home: HowItWorksScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Start Learning
      await tester.tap(find.text('Start Learning'));
      await tester.pumpAndSettle();

      // Should be on Step 1
      expect(find.text('1/6'), findsOneWidget);
      expect(find.text('Step 1'), findsOneWidget);
      expect(find.text('Set Up Your Accounts'), findsOneWidget);
      expect(find.text('Next Step'), findsOneWidget);
      expect(find.text('Previous'), findsOneWidget);
    });

    testWidgets('Navigating through all 6 steps and finishing guide', (tester) async {
      final mockStorage = MockTokenStorage();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(mockStorage),
          ],
          child: const MaterialApp(
            home: HowItWorksScreen(initialStep: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1
      expect(find.text('1/6'), findsOneWidget);
      await tester.tap(find.text('Next Step'));
      await tester.pumpAndSettle();

      // Step 2
      expect(find.text('2/6'), findsOneWidget);
      expect(find.text('Record Income & Expenses'), findsOneWidget);
      await tester.tap(find.text('Next Step'));
      await tester.pumpAndSettle();

      // Step 3
      expect(find.text('3/6'), findsOneWidget);
      expect(find.text('Connect Bank SMS (Optional)'), findsOneWidget);
      await tester.tap(find.text('Next Step'));
      await tester.pumpAndSettle();

      // Step 4
      expect(find.text('4/6'), findsOneWidget);
      expect(find.text('Set Budgets & Savings Goals'), findsOneWidget);
      await tester.tap(find.text('Next Step'));
      await tester.pumpAndSettle();

      // Step 5
      expect(find.text('5/6'), findsOneWidget);
      expect(find.text('Track Debts & Loans'), findsOneWidget);
      await tester.tap(find.text('Next Step'));
      await tester.pumpAndSettle();

      // Step 6
      expect(find.text('6/6'), findsOneWidget);
      expect(find.text('Financial Overview & Reports'), findsOneWidget);
      expect(find.text('Finish Guide'), findsOneWidget);
      expect(find.text('Or Explore HISABE'), findsOneWidget);

      // Previous button from Step 6 returns to Step 5
      await tester.tap(find.text('Previous'));
      await tester.pumpAndSettle();
      expect(find.text('5/6'), findsOneWidget);
    });
  });
}
