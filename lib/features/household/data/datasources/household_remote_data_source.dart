import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/services/firebase/firebase_auth_service.dart';
import '../../../../core/services/firebase/firestore_service.dart';
import '../../domain/entities/household_entity.dart';
import '../../domain/entities/household_member_entity.dart';
import '../../domain/entities/household_role.dart';
import '../models/household_member_model.dart';
import '../models/household_model.dart';

abstract class HouseholdRemoteDataSource {
  Future<HouseholdEntity> createHousehold({
    required String name,
    required String userDisplayName,
  });

  Future<HouseholdEntity> joinHousehold({
    required String inviteCode,
    required String userDisplayName,
  });

  Future<HouseholdEntity?> getHousehold(String householdId);

  Stream<HouseholdEntity?> watchHousehold(String householdId);

  Future<List<HouseholdMemberEntity>> getMembers(String householdId);

  Stream<List<HouseholdMemberEntity>> watchMembers(String householdId);

  Future<String?> getUserHouseholdId(String uid);

  Stream<String?> watchUserHouseholdId(String uid);

  Future<void> updateMemberPhone({
    required String householdId,
    required String uid,
    required String phone,
  });
}

class HouseholdRemoteDataSourceImpl implements HouseholdRemoteDataSource {
  final FirestoreService firestoreService;
  final FirebaseAuthService authService;

  HouseholdRemoteDataSourceImpl({
    required this.firestoreService,
    required this.authService,
  });

  FirebaseFirestore get _firestore => firestoreService.firestore;

  /// Himpunan karakter alfanumerik 32 karakter tanpa huruf ambigu (0, O, 1, I) sesuai PRD Bab 6.B
  static const String _inviteCharset = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

  String _generateInviteCode() {
    final random = Random.secure();
    return List.generate(
      6,
      (index) => _inviteCharset[random.nextInt(_inviteCharset.length)],
    ).join();
  }

  @override
  Future<HouseholdEntity> createHousehold({
    required String name,
    required String userDisplayName,
  }) async {
    final user = authService.currentUser;
    if (user == null) {
      throw const ServerException('Pengguna belum terautentikasi');
    }
    final uid = user.uid;

    final trimmedName = name.trim();
    if (trimmedName.length < 3 || trimmedName.length > 40) {
      throw const ServerException(
        'Nama rumah harus memiliki panjang 3 hingga 40 karakter',
      );
    }

    final householdRef = firestoreService.householdsCollection.doc();
    final hid = householdRef.id;
    final memberRef = firestoreService.membersCollection(hid).doc(uid);
    final userRef = firestoreService.usersCollection.doc(uid);

    String inviteCode = _generateInviteCode();
    ServerException? domainException;

    try {
      await _firestore.runTransaction((tx) async {
        // 0. Periksa apakah pengguna sudah memiliki rumah kontrakan lain
        final userDoc = await tx.get(userRef);
        final userData = userDoc.data();
        final currentHid = userData?['householdId'] as String?;
        if (currentHid != null && currentHid.isNotEmpty) {
          domainException = const ServerException(
            'Kamu sudah terdaftar dalam grup kontrakan lain',
          );
          throw domainException!;
        }

        // Cek potensi benturan kode undangan (sangat jarang, 1 dari 1 miliar)
        final inviteRef = firestoreService.invitesCollection.doc(inviteCode);
        final inviteDoc = await tx.get(inviteRef);
        if (inviteDoc.exists) {
          inviteCode = _generateInviteCode();
        }
        final finalInviteRef = firestoreService.invitesCollection.doc(
          inviteCode,
        );

        // 1. Tulis dokumen rumah
        tx.set(householdRef, {
          'name': trimmedName,
          'inviteCode': inviteCode,
          'createdBy': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        // 2. Tulis keanggotaan pembuat rumah sebagai coordinator
        final effectiveName = userDisplayName.trim().isNotEmpty
            ? userDisplayName.trim()
            : (user.displayName ?? 'Koordinator');

        tx.set(memberRef, {
          'uid': uid,
          'displayName': effectiveName,
          'role': 'coordinator',
          'joinOrder': 1,
          'joinedAt': FieldValue.serverTimestamp(),
        });

        // 3. Tulis kode undangan ke koleksi invites
        tx.set(finalInviteRef, {
          'code': inviteCode,
          'householdId': hid,
          'householdName': trimmedName,
          'memberCount': 1,
          'createdAt': FieldValue.serverTimestamp(),
        });

        // 4. Perbarui relasi householdId pada dokumen profil pengguna
        tx.set(userRef, {
          'householdId': hid,
          'displayName': effectiveName,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });

      return HouseholdEntity(
        id: hid,
        name: trimmedName,
        inviteCode: inviteCode,
        createdBy: uid,
        createdAt: DateTime.now(),
        members: [
          HouseholdMemberEntity(
            uid: uid,
            displayName: userDisplayName.trim().isNotEmpty
                ? userDisplayName.trim()
                : (user.displayName ?? 'Koordinator'),
            role: HouseholdRole.coordinator,
            joinOrder: 1,
            joinedAt: DateTime.now(),
          ),
        ],
      );
    } catch (e) {
      if (domainException != null) throw domainException!;
      if (e is ServerException) rethrow;
      throw ServerException('Gagal membuat rumah kontrakan: ${e.toString()}');
    }
  }

  @override
  Future<HouseholdEntity> joinHousehold({
    required String inviteCode,
    required String userDisplayName,
  }) async {
    final user = authService.currentUser;
    if (user == null) {
      throw const ServerException('Pengguna belum terautentikasi');
    }
    final uid = user.uid;

    final normalizedCode = inviteCode.trim().toUpperCase();
    if (normalizedCode.length != 6) {
      throw const ServerException('Kode undangan harus tepat 6 karakter');
    }

    int attempts = 0;
    const maxAttempts = 5;

    while (attempts < maxAttempts) {
      attempts++;
      ServerException? domainException;

      try {
        String resolvedHid = '';
        String resolvedName = '';
        int calculatedJoinOrder = 2;

        await _firestore.runTransaction((tx) async {
          // 1. Verifikasi kode undangan
          final inviteRef = firestoreService.invitesCollection.doc(
            normalizedCode,
          );
          final inviteDoc = await tx.get(inviteRef);

          if (!inviteDoc.exists) {
            domainException = const ServerException(
              'Kode undangan tidak ditemukan. Mohon periksa kembali.',
            );
            throw domainException!;
          }

          final inviteData = inviteDoc.data();
          resolvedHid = inviteData?['householdId'] as String? ?? '';
          resolvedName = inviteData?['householdName'] as String? ?? '';

          if (resolvedHid.isEmpty) {
            domainException = const ServerException(
              'Rumah kontrakan tidak valid',
            );
            throw domainException!;
          }

          // 2. Periksa apakah pengguna sudah memiliki rumah kontrakan lain
          final userRef = firestoreService.usersCollection.doc(uid);
          final userDoc = await tx.get(userRef);
          final userData = userDoc.data();
          final currentHid = userData?['householdId'] as String?;
          if (currentHid != null &&
              currentHid.isNotEmpty &&
              currentHid != resolvedHid) {
            domainException = const ServerException(
              'Kamu sudah terdaftar dalam grup kontrakan lain',
            );
            throw domainException!;
          }

          // 3. Periksa apakah pengguna sudah menjadi anggota di rumah ini
          final memberRef = firestoreService
              .membersCollection(resolvedHid)
              .doc(uid);
          final memberDoc = await tx.get(memberRef);
          if (memberDoc.exists) {
            domainException = const ServerException(
              'Kamu sudah terdaftar sebagai anggota di rumah ini',
            );
            throw domainException!;
          }

          // 4. Hitung joinOrder dari counter memberCount pada dokumen invites
          final currentCount =
              (inviteData?['memberCount'] as num?)?.toInt() ?? 1;
          calculatedJoinOrder = currentCount + 1;
          tx.update(inviteRef, {'memberCount': FieldValue.increment(1)});

          final effectiveName = userDisplayName.trim().isNotEmpty
              ? userDisplayName.trim()
              : (user.displayName ?? 'Anggota');

          // 5. Daftarkan anggota dengan role member
          tx.set(memberRef, {
            'uid': uid,
            'displayName': effectiveName,
            'role': 'member',
            'joinOrder': calculatedJoinOrder,
            'joinedAt': FieldValue.serverTimestamp(),
          });

          // 6. Perbarui dokumen user
          tx.set(userRef, {
            'householdId': resolvedHid,
            'displayName': effectiveName,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        });

        return await getHousehold(resolvedHid) ??
            HouseholdEntity(
              id: resolvedHid,
              name: resolvedName,
              inviteCode: normalizedCode,
              createdBy: '',
              createdAt: DateTime.now(),
            );
      } catch (e) {
        if (domainException != null) throw domainException!;
        if (attempts >= maxAttempts) {
          if (e is ServerException) rethrow;
          throw ServerException('Gagal bergabung ke rumah: ${e.toString()}');
        }
        await Future.delayed(Duration(milliseconds: 50 * attempts));
      }
    }

    throw const ServerException(
      'Gagal bergabung ke rumah setelah beberapa percobaan',
    );
  }

  @override
  Future<HouseholdEntity?> getHousehold(String householdId) async {
    try {
      final doc = await firestoreService.householdsCollection
          .doc(householdId)
          .get();
      if (!doc.exists) return null;

      final members = await getMembers(householdId);
      return HouseholdModel.fromFirestore(doc, members: members);
    } catch (e) {
      throw ServerException('Gagal mengambil data rumah: ${e.toString()}');
    }
  }

  @override
  Stream<HouseholdEntity?> watchHousehold(String householdId) {
    return firestoreService.householdsCollection
        .doc(householdId)
        .snapshots()
        .asyncMap((snapshot) async {
          if (!snapshot.exists) return null;
          final members = await getMembers(householdId);
          return HouseholdModel.fromFirestore(snapshot, members: members);
        });
  }

  @override
  Future<List<HouseholdMemberEntity>> getMembers(String householdId) async {
    try {
      final snapshot = await firestoreService
          .membersCollection(householdId)
          .orderBy('joinOrder')
          .get();
      return snapshot.docs
          .map((doc) => HouseholdMemberModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw ServerException('Gagal mengambil daftar anggota: ${e.toString()}');
    }
  }

  @override
  Stream<List<HouseholdMemberEntity>> watchMembers(String householdId) {
    return firestoreService
        .membersCollection(householdId)
        .orderBy('joinOrder')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => HouseholdMemberModel.fromFirestore(doc))
              .toList();
        });
  }

  @override
  Future<String?> getUserHouseholdId(String uid) async {
    try {
      final doc = await firestoreService.usersCollection.doc(uid).get();
      if (!doc.exists) return null;
      return doc.data()?['householdId'] as String?;
    } catch (e) {
      return null;
    }
  }

  @override
  Stream<String?> watchUserHouseholdId(String uid) {
    return firestoreService.usersCollection.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return doc.data()?['householdId'] as String?;
    });
  }

  @override
  Future<void> updateMemberPhone({
    required String householdId,
    required String uid,
    required String phone,
  }) async {
    try {
      final batch = _firestore.batch();
      batch.update(firestoreService.membersCollection(householdId).doc(uid), {
        'phone': phone,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.set(firestoreService.usersCollection.doc(uid), {
        'phone': phone,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await batch.commit();
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Gagal memperbarui nomor telepon.');
    } catch (e) {
      throw ServerException('Gagal memperbarui nomor telepon: $e');
    }
  }
}
