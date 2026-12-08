import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'services/playtime_service.dart';
import 'services/session.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('vi_VN');
  String? firebaseError;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    firebaseError = e.toString();
  }
  await SettingsService.instance.init();
  runApp(LotoApp(firebaseError: firebaseError));
}

class LotoApp extends StatelessWidget {
  final String? firebaseError;
  const LotoApp({super.key, this.firebaseError});

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
        },
      ),
      home: firebaseError != null ? FirebaseSetupScreen(error: firebaseError!) : const AuthGate(),
    );
    if (firebaseError != null) return app;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => Session()..start()),
        ChangeNotifierProvider.value(value: SettingsService.instance),
        ChangeNotifierProvider.value(value: PlaytimeService.instance),
      ],
      child: app,
    );
  }
}

class FirebaseSetupScreen extends StatelessWidget {
  final String error;
  const FirebaseSetupScreen({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.cloud_off, size: 64, color: AppColors.secondary),
            const SizedBox(height: 16),
            const Text('Chưa kết nối Firebase',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            const Text(
              'Để chơi online, hãy cấu hình Firebase:\n\n'
              '1. Tạo project tại console.firebase.google.com\n'
              '2. Bật Authentication (Email/Password), Cloud Firestore, Realtime Database\n'
              '3. Chạy: dart pub global activate flutterfire_cli\n'
              '4. Chạy: flutterfire configure\n'
              '5. Deploy firestore.rules & database.rules.json\n\n'
              'Xem chi tiết trong README.md',
              style: TextStyle(height: 1.5),
            ),
            const SizedBox(height: 16),
            Text(error, style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
