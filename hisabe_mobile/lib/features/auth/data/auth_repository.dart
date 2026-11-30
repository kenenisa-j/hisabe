import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/api_client.dart';

class AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final ApiClient? _apiClient;

  AuthRepository({FirebaseAuth? firebaseAuth, this._apiClient})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  /// Authenticate existing user with Email & Password
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthError(e);
    } catch (e) {
      throw const UnknownFailure(
        'An unexpected error occurred during sign-in.',
      );
    }
  }

  /// Register a new user with Email & Password
  Future<UserCredential> signUpWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthError(e);
    } catch (e) {
      throw const UnknownFailure(
        'An unexpected error occurred during sign-up.',
      );
    }
  }

  /// Send a password-reset email to [email]
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthError(e);
    } catch (e) {
      throw const UnknownFailure(
        'Failed to send password reset email. Please try again.',
      );
    }
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      final googleSignIn = GoogleSignIn(
        serverClientId: '3354008666-a3lhq9vopg2a91ne3d9icvgk5saqaagl.apps.googleusercontent.com',
      );
      final googleUser = await googleSignIn.signIn();

      // User cancelled the Google account picker.
      if (googleUser == null) return null;

      final googleAuth = await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      return await _firebaseAuth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthError(e);
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('sign_in_canceled') || msg.contains('canceled')) {
        return null;
      }
      if (msg.contains('network_error') || msg.contains('ApiException: 7')) {
        throw const NetworkFailure(
          'Network connection error. Please check your internet connection and try again.',
        );
      }
      if (msg.contains('10') || msg.contains('DEVELOPER_ERROR')) {
        throw const UnknownFailure(
          'Google Sign-In configuration error: Please ensure the app SHA-1 fingerprint is registered in the Firebase Console.',
        );
      }
      if (msg.contains('ApiException: 12500')) {
        throw const UnknownFailure(
          'Google Play Services sign-in failed. Please verify your Google account on this device.',
        );
      }
      throw const UnknownFailure('Google sign-in could not be completed. Please try again.');
    }
  }

  Failure _handleFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return const InvalidInputFailure(
          'Invalid email or password. Please try again.',
        );
      case 'email-already-in-use':
        return const InvalidInputFailure(
          'An account with this email already exists.',
        );
      case 'invalid-email':
        return const InvalidInputFailure('Please enter a valid email address.');
      case 'user-disabled':
        return const UnauthorizedFailure(
          'This user account has been disabled.',
        );
      case 'too-many-requests':
        return const ServerFailure(
          'Too many failed attempts. Please try again later.',
        );
      case 'network-request-failed':
        return const NetworkFailure(
          'Network connection failed. Please check your internet connection.',
        );
      default:
        return UnknownFailure(e.message ?? 'Authentication failed.');
    }
  }

  /// Update current user's password by re-authenticating first
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null || user.email == null) {
        throw const UnauthorizedFailure('No authenticated user found.');
      }
      // Re-authenticate to verify the current password
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      // Update to the new password
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthError(e);
    } catch (e) {
      if (e is Failure) rethrow;
      throw const UnknownFailure(
        'Failed to update password. Please try again.',
      );
    }
  }

  /// Terminate current authenticated session securely
  Future<void> signOut() async {
    try {
      await _apiClient?.post('/auth/logout', data: {});
    } catch (_) {}
    try {
      await _firebaseAuth.signOut();
    } catch (_) {}
    try {
      final googleSignIn = GoogleSignIn();
      if (await googleSignIn.isSignedIn()) {
        await googleSignIn.signOut();
      }
    } catch (_) {}
  }

  /// Permanently delete user account and associated financial data per retention rules
  Future<void> deleteAccount({required String confirmationReason}) async {
    await _apiClient?.delete(
      '/auth/account',
      data: {'confirmationReason': confirmationReason},
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AuthRepository(apiClient: apiClient);
});
