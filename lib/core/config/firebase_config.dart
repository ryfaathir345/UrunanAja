import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

abstract final class FirebaseConfig {
  static const bool useEmulator = true;

  /// Android emulator menghubungkan host mesin melalui 10.0.2.2
  static String get emulatorHost =>
      Platform.isAndroid ? '10.0.2.2' : 'localhost';

  static const int authPort = 9099;
  static const int firestorePort = 8080;
  static const int storagePort = 9199;
  static const int functionsPort = 5001;
  static const String functionsRegion = 'asia-southeast2';

  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      if (useEmulator) {
        await setupEmulators();
      }
    } catch (e, stack) {
      debugPrint('FirebaseConfig.initialize warning/error: $e\n$stack');
    }
  }

  static Future<void> setupEmulators() async {
    final host = emulatorHost;

    try {
      // Auth Emulator
      await FirebaseAuth.instance.useAuthEmulator(host, authPort);

      // Firestore Emulator dengan offline persistence aktif (PRD P1-2)
      FirebaseFirestore.instance.useFirestoreEmulator(host, firestorePort);
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );

      // Storage Emulator
      await FirebaseStorage.instance.useStorageEmulator(host, storagePort);

      // Cloud Functions Emulator (region asia-southeast2)
      FirebaseFunctions.instanceFor(region: functionsRegion)
          .useFunctionsEmulator(host, functionsPort);

      debugPrint(
        'Firebase Local Emulator Suite dikonfigurasikan di host $host (Auth:$authPort, Firestore:$firestorePort, Storage:$storagePort, Functions:$functionsPort)',
      );
    } catch (e) {
      debugPrint('Gagal menghubungkan ke Firebase Emulator: $e');
    }
  }
}
