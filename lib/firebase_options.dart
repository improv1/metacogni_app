import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Web platform is not configured.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBA6Zk0tC1v0HqR-vubNlQJt5g2irMC0Qc',
    appId: '1:139223218860:android:f5cac0007f16f862b03d09',
    messagingSenderId: '139223218860',
    projectId: 'learning-game-app-efc57',
    storageBucket: 'learning-game-app-efc57.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDf1IPygqrKJiOGXfL9NTJMXMd4uCbgdZ4',
    appId: '1:139223218860:ios:f4dab78128a1e0adb03d09',
    messagingSenderId: '139223218860',
    projectId: 'learning-game-app-efc57',
    storageBucket: 'learning-game-app-efc57.firebasestorage.app',
    iosBundleId: 'com.example.learningGameApp',
  );
}
