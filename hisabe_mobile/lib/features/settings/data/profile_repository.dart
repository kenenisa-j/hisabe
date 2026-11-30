import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';

class UserProfile {
  final String id;
  final String name;
  final String email;
  final String? phoneNumber;
  final String currency;
  final String? photoUrl;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.phoneNumber,
    this.currency = 'ETB',
    this.photoUrl,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    if (phoneNumber != null) 'phoneNumber': phoneNumber,
    'currency': currency,
    if (photoUrl != null) 'photoUrl': photoUrl,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawCurrency = json['currency'] ?? json['default_currency'];
    final currencyStr = rawCurrency?.toString().trim();
    // Guard against SAR being default or empty currency: HISABE default is ETB
    final currency =
        (currencyStr == null || currencyStr.isEmpty || currencyStr == 'SAR')
        ? 'ETB'
        : currencyStr;
    return UserProfile(
      id: json['id'] ?? json['_id'] ?? '',
      name: json['name'] ?? 'User',
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? json['phone'],
      currency: currency,
      photoUrl: json['photoUrl'] ?? json['avatarUrl'] ?? json['photo_url'],
    );
  }
}

class ProfileRepository {
  final ApiClient _apiClient;
  final TokenStorage _storage;
  static const String _profileKey = 'cached_user_profile';

  ProfileRepository({
    required ApiClient apiClient,
    required TokenStorage storage,
  }) : _apiClient = apiClient,
       _storage = storage;

  Future<UserProfile?> getCachedProfile() async {
    try {
      final raw = await _storage.read(_profileKey);
      if (raw != null && raw.isNotEmpty) {
        return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<UserProfile> getProfile() async {
    final cached = await getCachedProfile();
    try {
      final response = await _apiClient
          .get('/auth/profile')
          .timeout(const Duration(seconds: 4));
      final data = (response['data'] as Map<String, dynamic>?) ?? response;
      final profile = UserProfile.fromJson(data);
      await _storage.write(_profileKey, jsonEncode(profile.toJson()));
      return profile;
    } catch (_) {
      if (cached != null) return cached;
      final fbUser = FirebaseAuth.instance.currentUser;
      return UserProfile(
        id: fbUser?.uid ?? 'local_user',
        name: fbUser?.displayName?.trim().isNotEmpty == true
            ? fbUser!.displayName!.trim()
            : (fbUser?.email?.split('@').first ?? 'Hisabe User'),
        email: fbUser?.email ?? '',
        phoneNumber: fbUser?.phoneNumber,
        currency: 'ETB',
        photoUrl: fbUser?.photoURL,
      );
    }
  }

  Future<UserProfile> updateProfile({
    required String name,
    String? phoneNumber,
    required String currency,
    String? photoUrl,
  }) async {
    final current = await getCachedProfile();
    final fbUser = FirebaseAuth.instance.currentUser;
    final cleanCurrency = (currency.isEmpty || currency == 'SAR')
        ? 'ETB'
        : currency;
    final updated = UserProfile(
      id: current?.id ?? fbUser?.uid ?? 'local_user',
      name: name.trim(),
      email: current?.email.isNotEmpty == true
          ? current!.email
          : (fbUser?.email ?? ''),
      phoneNumber: phoneNumber?.trim(),
      currency: cleanCurrency,
      photoUrl: photoUrl ?? current?.photoUrl ?? fbUser?.photoURL,
    );

    // Persist locally first (100% offline persistence)
    await _storage.write(_profileKey, jsonEncode(updated.toJson()));

    // Sync to backend if available
    try {
      final response = await _apiClient
          .put(
            '/auth/profile',
            data: {
              'name': name.trim(),
              if (phoneNumber != null) 'phoneNumber': phoneNumber.trim(),
              'currency': cleanCurrency,
              if (photoUrl != null) 'photoUrl': photoUrl,
            },
          )
          .timeout(const Duration(seconds: 4));
      final data = (response['data'] as Map<String, dynamic>?) ?? response;
      final serverProfile = UserProfile.fromJson(data);
      await _storage.write(_profileKey, jsonEncode(serverProfile.toJson()));
      return serverProfile;
    } catch (_) {
      return updated;
    }
  }

  /// Clear cached user profile on logout or user switch
  Future<void> clearCachedProfile() async {
    try {
      await _storage.delete(_profileKey);
    } catch (_) {}
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final storage = ref.watch(tokenStorageProvider);
  return ProfileRepository(apiClient: apiClient, storage: storage);
});

final userProfileProvider = FutureProvider<UserProfile>((ref) async {
  final repository = ref.watch(profileRepositoryProvider);
  return await repository.getProfile();
});
