import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    if (e is FirebaseException && e.code == 'duplicate-app') {
      // Firebase was already initialized natively (e.g. by the
      // google-services.json auto-init provider). Safe to continue.
    } else {
      rethrow;
    }
  }

  runApp(
    const ProviderScope(
      child: LawyerApp(),
    ),
  );
}