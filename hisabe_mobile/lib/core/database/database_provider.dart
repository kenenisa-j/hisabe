import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Singleton Drift AppDatabase provider for the entire application.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

/// Helper provider to get current active user ID (or 'local_user' if offline/testing).
final currentUserIdProvider = Provider<String>((ref) {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.uid.isNotEmpty) {
      return user.uid;
    }
  } catch (_) {
    // FirebaseAuth might not be initialized in unit tests
  }
  return 'local_user';
});
