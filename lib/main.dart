import 'package:date_your_love/app/app.dart';
import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/dev/prod_env.dart';
import 'package:date_your_love/services/service_locator.dart' as di;
import 'package:date_your_love/local_database/hive_service.dart';
import 'package:date_your_love/services/notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/storage/seen_msg_storage.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  ProdEnv.setup();
  await HiveService.init();
  await SeenMatchesStorage.init();
  await di.init();
  final notificationService = NotificationService();
  await notificationService.init();

  final savedTheme = await loadPersistedThemeMode();

  runApp(
    ProviderScope(
      overrides: [
        themeProvider.overrideWith(() => ThemeNotifier(initial: savedTheme)),
        notificationServiceProvider.overrideWithValue(notificationService),
      ],
      child: const MyApp(),
    ),
  );
}
