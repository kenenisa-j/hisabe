import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../domain/models/app_notification.dart';

class NotificationsRepository {
  final ApiClient _apiClient;

  NotificationsRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<AppNotification>> getNotifications() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.notifications);
      final list = (response['data'] as List?) ?? (response as List?) ?? [];
      return list
          .map((item) => AppNotification.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return NotificationsRepository(apiClient: apiClient);
});

class NotificationsNotifier extends StateNotifier<AsyncValue<List<AppNotification>>> {
  static Set<String> _cachedReadIds = {};
  static List<AppNotification> _cachedCustomList = [];

  static String _getCurrentUserId() {
    return FirebaseAuth.instance.currentUser?.uid ?? 'guest';
  }

  static DateTime _getCurrentUserCreationTime() {
    return FirebaseAuth.instance.currentUser?.metadata.creationTime ?? DateTime.now();
  }

  static String _getReadFileName(String userId) => 'hisabe_read_notifications_$userId.json';
  static String _getCustomFileName(String userId) => 'hisabe_custom_notifications_$userId.json';

  static List<AppNotification> _getDefaultNotifications(String userId) {
    final creationTime = _getCurrentUserCreationTime();
    return [
      AppNotification(
        id: 'welcome-$userId',
        title: 'Welcome to HISABE',
        description: 'Start managing your finances by adding your bank accounts and savings goals.',
        category: 'general',
        type: 'success',
        timestamp: creationTime,
        isRead: false,
      ),
    ];
  }

  static Future<void> preload() async {
    try {
      final userId = _getCurrentUserId();
      final dir = await getApplicationDocumentsDirectory();
      final readFile = File('${dir.path}/${_getReadFileName(userId)}');
      if (await readFile.exists()) {
        final content = await readFile.readAsString();
        if (content.isNotEmpty) {
          _cachedReadIds = (jsonDecode(content) as List).cast<String>().toSet();
        } else {
          _cachedReadIds = {};
        }
      } else {
        _cachedReadIds = {};
      }

      final customFile = File('${dir.path}/${_getCustomFileName(userId)}');
      if (await customFile.exists()) {
        final content = await customFile.readAsString();
        if (content.isNotEmpty) {
          final decoded = jsonDecode(content) as List;
          _cachedCustomList = decoded
              .map((d) => AppNotification.fromJson(d as Map<String, dynamic>))
              .toList();
        } else {
          _cachedCustomList = [];
        }
      } else {
        _cachedCustomList = [];
      }
    } catch (_) {
      _cachedReadIds = {};
      _cachedCustomList = [];
    }
  }

  static List<AppNotification> _buildInitialList() {
    final userId = _getCurrentUserId();
    final defaultList = _getDefaultNotifications(userId);
    final all = [..._cachedCustomList, ...defaultList];
    final seen = <String>{};
    final merged = <AppNotification>[];
    for (final n in all) {
      if (seen.add(n.id)) {
        merged.add(_cachedReadIds.contains(n.id) ? n.copyWith(isRead: true) : n);
      }
    }
    return merged;
  }

  NotificationsNotifier() : super(AsyncValue.data(_buildInitialList())) {
    _loadPersisted();
    FirebaseAuth.instance.authStateChanges().listen((_) {
      _loadPersisted();
    });
  }

  Future<void> _loadPersisted() async {
    try {
      await preload();
      state = AsyncValue.data(_buildInitialList());
    } catch (_) {}
  }

  Future<void> markAsRead(String id) async {
    _cachedReadIds.add(id);
    final current = state.valueOrNull ?? [];
    final updated = current.map((n) => n.id == id ? n.copyWith(isRead: true) : n).toList();
    state = AsyncValue.data(updated);
    _saveState(updated);
  }

  Future<void> markAllAsRead([Iterable<String>? ids]) async {
    final targetIds = ids?.toSet();
    if (targetIds != null) {
      _cachedReadIds.addAll(targetIds);
    } else {
      final current = state.valueOrNull ?? [];
      _cachedReadIds.addAll(current.map((n) => n.id));
    }
    final current = state.valueOrNull ?? [];
    final updated = current.map((n) {
      if (targetIds == null || targetIds.contains(n.id)) {
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList();
    state = AsyncValue.data(updated);
    _saveState(updated);
  }

  Future<void> addNotification(AppNotification notification) async {
    final current = state.valueOrNull ?? [];
    final updated = [
      notification,
      ...current.where((n) => n.id != notification.id),
    ];
    state = AsyncValue.data(updated);
    _saveState(updated);
  }

  Future<void> _saveState(List<AppNotification> list) async {
    try {
      final userId = _getCurrentUserId();
      final readIds = list.where((n) => n.isRead).map((n) => n.id).toList();
      _cachedReadIds = readIds.toSet();

      final dir = await getApplicationDocumentsDirectory();
      final readFile = File('${dir.path}/${_getReadFileName(userId)}');
      await readFile.writeAsString(jsonEncode(readIds));

      final defaultIds = _getDefaultNotifications(userId).map((d) => d.id).toSet();
      final customItems = list.where((n) => !defaultIds.contains(n.id)).toList();
      _cachedCustomList = customItems;
      final customFile = File('${dir.path}/${_getCustomFileName(userId)}');
      await customFile.writeAsString(
        jsonEncode(customItems.map((n) => n.toJson()).toList()),
      );
    } catch (_) {}
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, AsyncValue<List<AppNotification>>>((ref) {
  return NotificationsNotifier();
});

class ReadNotificationIdsNotifier extends StateNotifier<Set<String>> {
  final Ref _ref;

  ReadNotificationIdsNotifier(this._ref) : super({}) {
    _ref.listen<AsyncValue<List<AppNotification>>>(notificationsProvider, (_, next) {
      final list = next.valueOrNull ?? [];
      state = list.where((n) => n.isRead).map((n) => n.id).toSet();
    }, fireImmediately: true);
  }

  void markAsRead(String id) {
    _ref.read(notificationsProvider.notifier).markAsRead(id);
  }

  void markAllAsRead(Iterable<String> ids) {
    _ref.read(notificationsProvider.notifier).markAllAsRead(ids);
  }
}

final readNotificationIdsProvider =
    StateNotifierProvider<ReadNotificationIdsNotifier, Set<String>>((ref) {
  return ReadNotificationIdsNotifier(ref);
});
