import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../presentation/providers/bank_sms_sync_providers.dart';

/// Service managing native Android automatic SMS reception, permissions, and inbox scanning
class AutomaticSmsListenerService {
  static const MethodChannel _permissionChannel =
      MethodChannel('com.hisabe.app/sms_permission');
  static const EventChannel _smsStreamChannel =
      EventChannel('com.hisabe.app/sms_stream');

  final Ref _ref;
  StreamSubscription? _subscription;
  bool _isListening = false;

  AutomaticSmsListenerService(this._ref);

  bool get isListening => _isListening;

  /// Checks if Android SMS reception permission (RECEIVE_SMS) is granted
  Future<bool> checkPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final bool granted =
          await _permissionChannel.invokeMethod('checkPermission') ?? false;
      return granted;
    } catch (_) {
      return false;
    }
  }

  /// Requests SMS reception permission natively from Android OS
  Future<bool> requestPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final bool granted =
          await _permissionChannel.invokeMethod('requestPermission') ?? false;
      if (granted) {
        startListening();
      }
      return granted;
    } catch (_) {
      return false;
    }
  }

  /// Scans device SMS inbox for bank messages within the specified time range.
  /// Strictly queries only bank messages starting from [startTime].
  Future<List<Map<String, dynamic>>> scanInbox({
    String? senderFilter,
    DateTime? startTime,
  }) async {
    if (!Platform.isAndroid) return [];
    try {
      final startTimeMs = startTime?.millisecondsSinceEpoch ?? 0;
      final List<dynamic>? rawMessages = await _permissionChannel.invokeMethod(
        'scanInbox',
        {
          'senderFilter': senderFilter,
          'startTimeMs': startTimeMs,
        },
      );

      if (rawMessages == null) return [];

      return rawMessages
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Starts listening to the incoming SMS stream from native Android BroadcastReceiver
  void startListening() {
    if (!Platform.isAndroid || _isListening) return;

    try {
      _subscription = _smsStreamChannel.receiveBroadcastStream().listen(
        (dynamic event) {
          if (event is Map) {
            final sender = event['sender']?.toString() ?? '';
            final message = event['message']?.toString() ?? '';
            final rawTimestamp = event['timestamp'];
            DateTime? timestamp;

            if (rawTimestamp is int) {
              timestamp = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
            }

            // Check if feature is enabled in state and user has registered accounts
            final syncState = _ref.read(bankSmsSyncNotifierProvider);
            if (!syncState.isMasterEnabled) return;
            // Only scan/import SMS if user has added at least one bank account
            if (syncState.registeredAccounts.isEmpty) return;

            // Import and detect transaction automatically
            _ref.read(bankSmsSyncNotifierProvider.notifier).importSms(
                  senderId: sender,
                  message: message,
                  timestamp: timestamp,
                );
          }
        },
        onError: (_) {},
      );
      _isListening = true;
    } catch (_) {}
  }

  /// Stops listening to the SMS stream
  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
    _isListening = false;
  }
}

final automaticSmsListenerServiceProvider =
    Provider<AutomaticSmsListenerService>((ref) {
  final service = AutomaticSmsListenerService(ref);
  // Auto-start if permission is already granted on Android
  service.checkPermission().then((granted) {
    if (granted) {
      service.startListening();
    }
  });
  return service;
});
