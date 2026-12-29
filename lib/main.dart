import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const options = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_APP_ID'),
    messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
  );
  FirebaseAuth? auth;
  final explicit = [
    options.apiKey,
    options.appId,
    options.messagingSenderId,
    options.projectId
  ];
  if (explicit.every((s) => s.isEmpty) || explicit.every((s) => s.isNotEmpty)) {
    try {
      final app = explicit.first.isEmpty
          ? await Firebase.initializeApp()
          : await Firebase.initializeApp(name: 'configured', options: options);
      final instance = FirebaseAuth.instanceFor(app: app);
      if (kDebugMode && options.projectId == 'demo-kathiravan') {
        await instance.useAuthEmulator('127.0.0.1', 9099,
            automaticHostMapping: false);
      }
      auth = instance;
    } on FirebaseException catch (error) {
      debugPrint('Firebase unavailable: ${error.code}');
    } on Exception {
      debugPrint(
          'Firebase configuration unavailable. Guest access remains enabled.');
    }
  }
  runApp(KathiravanApp(auth: auth));
}
