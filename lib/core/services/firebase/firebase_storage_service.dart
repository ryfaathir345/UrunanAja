import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

abstract class FirebaseStorageService {
  Reference getReceiptRef({
    required String householdId,
    required String transactionId,
  });

  UploadTask uploadReceipt({
    required String householdId,
    required String transactionId,
    required File file,
  });

  UploadTask uploadReceiptBytes({
    required String householdId,
    required String transactionId,
    required Uint8List bytes,
    required String uploadedBy,
  });

  Future<void> deleteReceipt({
    required String householdId,
    required String transactionId,
  });

  Future<String> getReceiptDownloadUrl({
    required String householdId,
    required String transactionId,
  });
}

class FirebaseStorageServiceImpl implements FirebaseStorageService {
  final FirebaseStorage _storage;

  FirebaseStorageServiceImpl({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  @override
  Reference getReceiptRef({
    required String householdId,
    required String transactionId,
  }) {
    return _storage
        .ref()
        .child('households')
        .child(householdId)
        .child('receipts')
        .child('$transactionId.jpg');
  }

  @override
  UploadTask uploadReceipt({
    required String householdId,
    required String transactionId,
    required File file,
  }) {
    final ref = getReceiptRef(
      householdId: householdId,
      transactionId: transactionId,
    );
    final metadata = SettableMetadata(
      contentType: 'image/jpeg',
      customMetadata: {'uploadedAt': DateTime.now().toIso8601String()},
    );
    return ref.putFile(file, metadata);
  }

  @override
  UploadTask uploadReceiptBytes({
    required String householdId,
    required String transactionId,
    required Uint8List bytes,
    required String uploadedBy,
  }) {
    final ref = getReceiptRef(
      householdId: householdId,
      transactionId: transactionId,
    );
    final metadata = SettableMetadata(
      contentType: 'image/jpeg',
      customMetadata: {
        'uploadedBy': uploadedBy,
        'uploadedAt': DateTime.now().toIso8601String(),
      },
    );
    return ref.putData(bytes, metadata);
  }

  @override
  Future<void> deleteReceipt({
    required String householdId,
    required String transactionId,
  }) {
    return getReceiptRef(
      householdId: householdId,
      transactionId: transactionId,
    ).delete();
  }

  @override
  Future<String> getReceiptDownloadUrl({
    required String householdId,
    required String transactionId,
  }) {
    return getReceiptRef(
      householdId: householdId,
      transactionId: transactionId,
    ).getDownloadURL();
  }
}
