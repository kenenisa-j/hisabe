import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/database/database_provider.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../settings/data/profile_repository.dart';
import '../../../reminders/data/reminder_repository.dart';
export '../../../../core/storage/token_storage.dart' show tokenStorageProvider;

enum AuthStatus { initial, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final String? token;
  final String? errorMessage;

  const AuthState({required this.status, this.token, this.errorMessage});

  factory AuthState.initial() => const AuthState(status: AuthStatus.initial);

  factory AuthState.authenticated(String token) =>
      AuthState(status: AuthStatus.authenticated, token: token);

  factory AuthState.unauthenticated([String? message]) =>
      AuthState(status: AuthStatus.unauthenticated, errorMessage: message);
}

class AuthNotifier extends StateNotifier<AuthState> {
  final TokenStorage _tokenStorage;
  final FirebaseAuth _firebaseAuth;
  final Ref? _ref;

  AuthNotifier(this._tokenStorage, {FirebaseAuth? firebaseAuth, Ref? ref})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
      _ref = ref,
      super(AuthState.initial()) {
    _firebaseAuth.authStateChanges().listen(_handleAuthChange);
  }

  Future<void> _handleAuthChange(User? user) async {
    if (user == null) {
      await _tokenStorage.deleteToken().catchError((_) {});
      if (mounted) state = AuthState.unauthenticated();
      return;
    }

    try {
      final token = await user.getIdToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          state = AuthState.unauthenticated(
            'Could not obtain a Firebase authentication token.',
          );
        }
        return;
      }

      await _tokenStorage.saveToken(token);
      if (mounted) state = AuthState.authenticated(token);
    } on FirebaseAuthException {
      if (mounted) {
        state = AuthState.unauthenticated(
          'Could not verify your session. Please sign in again.',
        );
      }
    } catch (_) {
      if (mounted) {
        state = AuthState.unauthenticated('An authentication error occurred.');
      }
    }
  }

  Future<void> checkAuthStatus() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        await _tokenStorage.deleteToken().catchError((_) {});
        if (mounted) state = AuthState.unauthenticated();
        return;
      }

      final token = await user.getIdToken();
      if (token == null || token.isEmpty) {
        if (mounted) state = AuthState.unauthenticated();
        return;
      }

      await _tokenStorage.saveToken(token);
      if (mounted) state = AuthState.authenticated(token);
      _onUserAuthenticated();
    } catch (_) {
      if (mounted) {
        state = AuthState.unauthenticated(
          'Could not restore your session. Please sign in again.',
        );
      }
    }
  }

  Future<bool> login(String token) async {
    final user = _firebaseAuth.currentUser;
    if (user == null || token.trim().isEmpty) return false;

    try {
      final freshToken = await user.getIdToken();
      if (freshToken == null || freshToken.isEmpty) return false;

      await _tokenStorage.saveToken(freshToken);
      if (mounted) state = AuthState.authenticated(freshToken);
      _onUserAuthenticated();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> setAuthenticated(String token) async {
    await login(token);
  }

  void _onUserAuthenticated() {
    if (_ref != null) {
      try {
        _ref.read(reminderRepositoryProvider).ensureDefaultDailyReminder().catchError((_) {});
      } catch (_) {}
    }
  }

  Future<void> logout() async {
    try {
      await _firebaseAuth.signOut();
    } catch (_) {}
    try {
      final googleSignIn = GoogleSignIn();
      if (await googleSignIn.isSignedIn()) {
        await googleSignIn.signOut();
      }
    } catch (_) {}
    await _tokenStorage.deleteToken().catchError((_) {});

    // Clear local cache so previous user's data doesn't leak to next account
    if (_ref != null) {
      try {
        await _ref.read(appDatabaseProvider).clearAllData();
      } catch (_) {}
      try {
        await _ref.read(profileRepositoryProvider).clearCachedProfile();
        _ref.invalidate(userProfileProvider);
      } catch (_) {}
    }

    if (mounted) state = AuthState.unauthenticated();
  }

  Future<void> signOut() => logout();
}

class AppUser {
  final String name;
  final String email;
  final String? photoUrl;
  const AppUser({required this.name, required this.email, this.photoUrl});
}

final currentUserProvider = Provider<AppUser?>((ref) {
  // Listen to auth state to re-evaluate when user signs in or out
  ref.watch(authNotifierProvider);
  final fbUser = FirebaseAuth.instance.currentUser;
  if (fbUser == null) return null;
  final name = fbUser.displayName?.trim().isNotEmpty == true
      ? fbUser.displayName!.trim()
      : (fbUser.email?.split('@').first ?? 'User');
  return AppUser(
    name: name,
    email: fbUser.email ?? '',
    photoUrl: fbUser.photoURL,
  );
});

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((
  ref,
) {
  return AuthNotifier(ref.watch(tokenStorageProvider), ref: ref);
});
