import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/app/app.dart';
import 'package:hisabe_mobile/core/storage/token_storage.dart';
import 'package:hisabe_mobile/features/auth/presentation/providers/auth_provider.dart';

class FakeTokenStorage extends TokenStorage {
  @override
  Future<String?> getToken() async => null;

  @override
  Future<void> deleteToken() async {}

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<bool> hasToken() async => false;
}

class MockAuthNotifier extends StateNotifier<AuthState> implements AuthNotifier {
  MockAuthNotifier() : super(const AuthState(status: AuthStatus.unauthenticated));

  @override
  Future<void> checkAuthStatus() async {}

  @override
  Future<bool> login(String token) async => true;

  @override
  Future<void> logout() async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<void> setAuthenticated(String token) async {}
}

void main() {
  testWidgets('App initialization smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
          authNotifierProvider.overrideWith((ref) => MockAuthNotifier()),
        ],
        child: const HISABEApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(HISABEApp), findsOneWidget);
  });
}
