import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_auth_service.dart';
import 'firebase_functions_service.dart';
import 'firebase_messaging_service.dart';
import 'firebase_storage_service.dart';
import 'firestore_service.dart';

// Firebase Native Instances
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final firebaseStorageProvider = Provider<FirebaseStorage>((ref) {
  return FirebaseStorage.instance;
});

final firebaseMessagingProvider = Provider<FirebaseMessaging>((ref) {
  return FirebaseMessaging.instance;
});

final firebaseFunctionsProvider = Provider<FirebaseFunctions>((ref) {
  return FirebaseFunctions.instanceFor(region: 'asia-southeast2');
});

// Clean Architecture Service Layer Providers
final googleAuthClientProvider = Provider<GoogleAuthClient>((ref) {
  return GoogleAuthClientImpl();
});

final authServiceProvider = Provider<FirebaseAuthService>((ref) {
  return FirebaseAuthServiceImpl(auth: ref.watch(firebaseAuthProvider));
});

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreServiceImpl(firestore: ref.watch(firebaseFirestoreProvider));
});

final storageServiceProvider = Provider<FirebaseStorageService>((ref) {
  return FirebaseStorageServiceImpl(
    storage: ref.watch(firebaseStorageProvider),
  );
});

final messagingServiceProvider = Provider<FirebaseMessagingService>((ref) {
  return FirebaseMessagingServiceImpl(
    messaging: ref.watch(firebaseMessagingProvider),
  );
});

final functionsServiceProvider = Provider<FirebaseFunctionsService>((ref) {
  return FirebaseFunctionsServiceImpl(
    functions: ref.watch(firebaseFunctionsProvider),
  );
});
