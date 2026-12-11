// File generated for local development and Firebase Local Emulator Suite
// Project: UrunanAja (com.urunanaja.app)
// Reference: DEC-010 (Firebase Local Emulator Suite)

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    // Fallback options untuk test environment dan non-Android platforms
    return android;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'demo-api-key',
    appId: '1:1234567890:android:abcdef123456',
    messagingSenderId: '1234567890',
    projectId: 'demo-urunanaja',
    storageBucket: 'demo-urunanaja.appspot.com',
  );
}
