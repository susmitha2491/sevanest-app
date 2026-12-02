import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Configured using verified credentials for Firebase project `sevanest-ab168`.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return android;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAPuYVek9zzywQ7T3GS8JGNqAoOvZGNHqg',
    appId: '1:669725240903:android:ed01681ca1bef4cfb08b62',
    messagingSenderId: '669725240903',
    projectId: 'sevanest-ab168',
    storageBucket: 'sevanest-ab168.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAPuYVek9zzywQ7T3GS8JGNqAoOvZGNHqg',
    appId: '1:669725240903:ios:pending_googleservice_info_plist',
    messagingSenderId: '669725240903',
    projectId: 'sevanest-ab168',
    storageBucket: 'sevanest-ab168.firebasestorage.app',
    iosBundleId: 'com.sevanest.worker.sevanestWorkerApp',
  );
}
