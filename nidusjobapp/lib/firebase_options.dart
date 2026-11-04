import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) throw UnsupportedError('Web not supported');
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError('iOS not configured yet');
      default:
        throw UnsupportedError(
            'Unsupported platform: $defaultTargetPlatform');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC9OO_XVmsfoVgYuxTpZtNNBG9O8lwZNTg',
    appId: '1:699441751885:android:b7d43a3f1242f50fd4b904',
    messagingSenderId: '699441751885',
    projectId: 'nidusjobapp',
    storageBucket: 'nidusjobapp.firebasestorage.app',
  );
}
