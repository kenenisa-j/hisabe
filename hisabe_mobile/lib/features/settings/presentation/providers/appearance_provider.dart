import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum AppThemeMode {
  system('system', 'System Default'),
  light('light', 'Light Mode'),
  dark('dark', 'Dark Mode');

  final String value;
  final String label;
  const AppThemeMode(this.value, this.label);
}

class AppearanceNotifier extends StateNotifier<AppThemeMode> {
  static const _prefKey = 'hisabe_theme_mode';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  AppearanceNotifier() : super(AppThemeMode.light) {
    _load();
  }

  Future<void> _load() async {
    try {
      final saved = await _storage.read(key: _prefKey);
      if (saved == 'dark') {
        state = AppThemeMode.dark;
      } else if (saved == 'system') {
        state = AppThemeMode.system;
      } else {
        // Default: Light mode (never default to system/dark on fresh install)
        state = AppThemeMode.light;
      }
    } catch (_) {
      state = AppThemeMode.light;
    }
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    state = mode;
    try {
      await _storage.write(key: _prefKey, value: mode.value);
    } catch (_) {}
  }

  ThemeMode get flutterThemeMode {
    switch (state) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }
}

final appearanceProvider =
    StateNotifierProvider<AppearanceNotifier, AppThemeMode>((ref) {
      return AppearanceNotifier();
    });
