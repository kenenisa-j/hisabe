import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'app/app.dart';
import 'core/notifications/notification_service.dart';
import 'features/notifications/data/notifications_repository.dart';
import 'features/bank_sms_sync/data/bank_sms_sync_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase using existing project options
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize local notifications & timezone support
  await NotificationService().initialize();

  // Preload persisted read notifications to prevent badge reappearing on startup
  await NotificationsNotifier.preload();

  // Preload persisted bank SMS review items to prevent disappearing on startup/refresh
  await BankSmsSyncRepository.preload();

  runApp(const ProviderScope(child: HISABEApp()));
}
