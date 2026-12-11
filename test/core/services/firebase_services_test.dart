import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/config/firebase_config.dart';
import 'package:urunanaja/core/services/firebase/firebase_auth_service.dart';
import 'package:urunanaja/core/services/firebase/firebase_functions_service.dart';
import 'package:urunanaja/core/services/firebase/firebase_messaging_service.dart';
import 'package:urunanaja/core/services/firebase/firebase_providers.dart';
import 'package:urunanaja/core/services/firebase/firebase_storage_service.dart';
import 'package:urunanaja/core/services/firebase/firestore_service.dart';

class FakeAuthService implements FirebaseAuthService {
  @override
  Stream<User?> get authStateChanges => const Stream.empty();
  @override
  User? get currentUser => null;
  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) => throw UnimplementedError();
  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) => throw UnimplementedError();
  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) =>
      throw UnimplementedError();
  @override
  Future<void> sendEmailVerification() async {}
  @override
  Future<User?> reloadAndGetCurrentUser() async => null;
  @override
  Future<void> signOut() async {}
  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => 'fake-token';
  @override
  Future<void> updateDisplayName(String displayName) async {}
}

class FakeFirestoreService implements FirestoreService {
  @override
  FirebaseFirestore get firestore => throw UnimplementedError();
  @override
  CollectionReference<Map<String, dynamic>> get usersCollection =>
      throw UnimplementedError();
  @override
  CollectionReference<Map<String, dynamic>> get householdsCollection =>
      throw UnimplementedError();
  @override
  CollectionReference<Map<String, dynamic>> get invitesCollection =>
      throw UnimplementedError();
  @override
  CollectionReference<Map<String, dynamic>> membersCollection(String hid) =>
      throw UnimplementedError();
  @override
  CollectionReference<Map<String, dynamic>> transactionsCollection(
    String hid,
  ) => throw UnimplementedError();
  @override
  CollectionReference<Map<String, dynamic>> debtsCollection(String hid) =>
      throw UnimplementedError();
  @override
  CollectionReference<Map<String, dynamic>> choresCollection(String hid) =>
      throw UnimplementedError();
  @override
  CollectionReference<Map<String, dynamic>> activityCollection(String hid) =>
      throw UnimplementedError();
}

class FakeStorageService implements FirebaseStorageService {
  @override
  Reference getReceiptRef({
    required String householdId,
    required String transactionId,
  }) => throw UnimplementedError();
  @override
  UploadTask uploadReceipt({
    required String householdId,
    required String transactionId,
    required File file,
  }) => throw UnimplementedError();
  @override
  UploadTask uploadReceiptBytes({
    required String householdId,
    required String transactionId,
    required Uint8List bytes,
    required String uploadedBy,
  }) => throw UnimplementedError();
  @override
  Future<void> deleteReceipt({
    required String householdId,
    required String transactionId,
  }) async {}
  @override
  Future<String> getReceiptDownloadUrl({
    required String householdId,
    required String transactionId,
  }) async => 'https://fake-storage-url';
}

class FakeMessagingService implements FirebaseMessagingService {
  @override
  Future<void> initialize() async {}
  @override
  Future<String?> getFcmToken() async => 'fake-fcm-token';
  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
  @override
  Stream<String?> get onTransactionNotificationTap => const Stream.empty();
  @override
  Future<String?> getInitialTransactionId() async => null;
}

class FakeFunctionsService implements FirebaseFunctionsService {
  @override
  HttpsCallable callable(String name) => throw UnimplementedError();
}

void main() {
  group('FirebaseConfig & Service Layer Foundation Tests', () {
    test('FirebaseConfig ports and host properties are valid', () {
      expect(FirebaseConfig.authPort, 9099);
      expect(FirebaseConfig.firestorePort, 8080);
      expect(FirebaseConfig.storagePort, 9199);
      expect(FirebaseConfig.functionsPort, 5001);
      expect(FirebaseConfig.functionsRegion, 'asia-southeast2');
      expect(FirebaseConfig.useEmulator, isTrue);

      expect(
        FirebaseConfig.emulatorHost,
        anyOf(equals('10.0.2.2'), equals('localhost')),
      );
    });

    test('Riverpod providers can be overridden and read in container', () {
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(FakeAuthService()),
          firestoreServiceProvider.overrideWithValue(FakeFirestoreService()),
          storageServiceProvider.overrideWithValue(FakeStorageService()),
          messagingServiceProvider.overrideWithValue(FakeMessagingService()),
          functionsServiceProvider.overrideWithValue(FakeFunctionsService()),
        ],
      );

      expect(container.read(authServiceProvider), isA<FirebaseAuthService>());
      expect(container.read(firestoreServiceProvider), isA<FirestoreService>());
      expect(
        container.read(storageServiceProvider),
        isA<FirebaseStorageService>(),
      );
      expect(
        container.read(messagingServiceProvider),
        isA<FirebaseMessagingService>(),
      );
      expect(
        container.read(functionsServiceProvider),
        isA<FirebaseFunctionsService>(),
      );
    });
  });
}
