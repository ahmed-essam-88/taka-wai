import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app.dart';
import 'core/services/providers.dart';
import 'core/services/store.dart';
import 'features/authentication/data/firebase_auth_service.dart';
import 'features/authentication/presentation/auth_page.dart';
import 'features/notifications/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final store = await Store.open();
  final notifier = LocalNotificationService();
  try {
    await notifier.init();
  } catch (_) {}
  final auth = await FirebaseAuthService.create();
  runApp(ProviderScope(
    overrides: [
      storeProvider.overrideWithValue(store),
      authServiceProvider.overrideWithValue(auth),
      notificationServiceProvider.overrideWithValue(notifier),
    ],
    child: const TakaWaiApp(),
  ));
}
