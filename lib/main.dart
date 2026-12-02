import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:sevanest_worker_app/app/app.dart';
import 'package:sevanest_worker_app/core/services/fcm_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await initPush();
  } catch (e, stack) {
    developer.log(
      'initPush initialization notice: $e',
      name: 'main',
      error: e,
      stackTrace: stack,
    );
  }

  runApp(const SevaNestWorkerApp());
}
