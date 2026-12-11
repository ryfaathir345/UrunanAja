// Integration Test: Firestore & Storage Security Rules (Real Firebase Emulator Suite)
// Project: UrunanAja (com.urunanaja.app)
// Menguji isolasi rumah, Client Atomic Write (DEC-019), Settlement 2-Langkah (DEC-007),
// anti self-confirmation, immutability, dan Storage Rules 500 KB + MIME JPEG.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const host = '127.0.0.1';
  const authPort = 9099;
  const firestorePort = 8080;
  const storagePort = 9199;
  const projectId = 'demo-urunanaja';
  const bucket = '$projectId.appspot.com';
  const apiKey = 'demo-api-key';

  late HttpClient client;

  setUpAll(() {
    client = HttpClient();
  });

  tearDownAll(() {
    client.close();
  });

  Future<({String uid, String idToken})> signUpUser(String email) async {
    final uri = Uri.parse(
      'http://$host:$authPort/identitytoolkit.googleapis.com/v1/accounts:signUp?key=$apiKey',
    );
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    req.write(
      jsonEncode({
        'email': email,
        'password': 'Password123!',
        'returnSecureToken': true,
      }),
    );
    final res = await req.close();
    final body = jsonDecode(
      await res.transform(utf8.decoder).join(),
    ) as Map<String, dynamic>;
    expect(res.statusCode, 200, reason: 'SignUp $email gagal: $body');
    return (uid: body['localId'] as String, idToken: body['idToken'] as String);
  }

  Future<({int statusCode, Map<String, dynamic> body})> firestoreCommit({
    required String? idToken,
    required List<Map<String, dynamic>> writes,
  }) async {
    final uri = Uri.parse(
      'http://$host:$firestorePort/v1/projects/$projectId/databases/(default)/documents:commit',
    );
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    if (idToken != null) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
    }
    req.write(jsonEncode({'writes': writes}));
    final res = await req.close();
    final raw = await res.transform(utf8.decoder).join();
    final parsed = raw.isNotEmpty
        ? jsonDecode(raw) as Map<String, dynamic>
        : <String, dynamic>{};
    return (statusCode: res.statusCode, body: parsed);
  }

  Future<int> firestoreGet({
    required String? idToken,
    required String docPath,
  }) async {
    final uri = Uri.parse(
      'http://$host:$firestorePort/v1/projects/$projectId/databases/(default)/documents/$docPath',
    );
    final req = await client.getUrl(uri);
    if (idToken != null) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
    }
    final res = await req.close();
    await res.drain<void>();
    return res.statusCode;
  }

  Future<({int statusCode, String body})> storageUpload({
    required String? idToken,
    required String objectPath,
    required Uint8List bytes,
    required String contentType,
    String? uploadedBy,
  }) async {
    final encodedPath = Uri.encodeComponent(objectPath);
    final uri = Uri.parse(
      'http://$host:$storagePort/v0/b/$bucket/o?name=$encodedPath',
    );
    final req = await client.postUrl(uri);
    req.headers.set(HttpHeaders.contentTypeHeader, contentType);
    req.headers.contentLength = bytes.length;
    if (uploadedBy != null) {
      req.headers.set('x-goog-meta-uploadedBy', uploadedBy);
    }
    if (idToken != null) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Firebase $idToken');
    }
    req.add(bytes);
    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    return (statusCode: res.statusCode, body: body);
  }

  Future<int> storageGet({
    required String? idToken,
    required String objectPath,
  }) async {
    final encodedPath = Uri.encodeComponent(objectPath);
    final uri = Uri.parse(
      'http://$host:$storagePort/v0/b/$bucket/o/$encodedPath?alt=media',
    );
    final req = await client.getUrl(uri);
    if (idToken != null) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Firebase $idToken');
    }
    final res = await req.close();
    await res.drain<void>();
    return res.statusCode;
  }

  String docName(String path) =>
      'projects/$projectId/databases/(default)/documents/$path';

  Map<String, dynamic> strVal(String v) => {'stringValue': v};
  Map<String, dynamic> intVal(int v) => {'integerValue': v.toString()};
  Map<String, dynamic> nullVal() => {'nullValue': null};

  group('Firestore & Storage Security Rules Integration Tests', () {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final hid = 'hid_$ts';
    final inviteCode = 'K${(ts % 89999 + 10000)}';
    final txId = 'tx_$ts';

    late ({String uid, String idToken}) bima; // Koordinator & Payer
    late ({String uid, String idToken}) dinda; // Anggota & Debtor
    late ({String uid, String idToken}) outsider; // Bukan anggota rumah

    test(
      '0. Setup: Registrasi Bima, Dinda, Outsider & buat rumah atomik',
      () async {
        bima = await signUpUser('bima_$ts@urunanaja.app');
        dinda = await signUpUser('dinda_$ts@urunanaja.app');
        outsider = await signUpUser('outsider_$ts@urunanaja.app');

        // Bima membuat household + member + invite + users/{uid} secara atomik
        final createHousehold = await firestoreCommit(
          idToken: bima.idToken,
          writes: [
            {
              'update': {
                'name': docName('households/$hid'),
                'fields': {
                  'name': strVal('Kontrakan Melati 12'),
                  'inviteCode': strVal(inviteCode),
                  'createdBy': strVal(bima.uid),
                },
              },
            },
            {
              'update': {
                'name': docName('households/$hid/members/${bima.uid}'),
                'fields': {
                  'uid': strVal(bima.uid),
                  'displayName': strVal('Bima'),
                  'role': strVal('koordinator'),
                  'joinOrder': intVal(1),
                },
              },
            },
            {
              'update': {
                'name': docName('invites/$inviteCode'),
                'fields': {
                  'code': strVal(inviteCode),
                  'householdId': strVal(hid),
                  'householdName': strVal('Kontrakan Melati 12'),
                  'memberCount': intVal(1),
                  'createdAt': strVal('2026-12-05T00:00:00Z'),
                },
              },
            },
            {
              'update': {
                'name': docName('users/${bima.uid}'),
                'fields': {
                  'displayName': strVal('Bima'),
                  'email': strVal('bima_$ts@urunanaja.app'),
                  'householdId': strVal(hid),
                },
              },
            },
          ],
        );
        expect(
          createHousehold.statusCode,
          200,
          reason: 'Buat rumah atomik gagal: ${createHousehold.body}',
        );

        // Dinda bergabung ke rumah secara atomik
        final joinHousehold = await firestoreCommit(
          idToken: dinda.idToken,
          writes: [
            {
              'update': {
                'name': docName('households/$hid/members/${dinda.uid}'),
                'fields': {
                  'uid': strVal(dinda.uid),
                  'displayName': strVal('Dinda'),
                  'role': strVal('anggota'),
                  'joinOrder': intVal(2),
                },
              },
            },
            {
              'update': {
                'name': docName('invites/$inviteCode'),
                'fields': {
                  'code': strVal(inviteCode),
                  'householdId': strVal(hid),
                  'householdName': strVal('Kontrakan Melati 12'),
                  'memberCount': intVal(2),
                  'createdAt': strVal('2026-12-05T00:00:00Z'),
                },
              },
            },
            {
              'update': {
                'name': docName('users/${dinda.uid}'),
                'fields': {
                  'displayName': strVal('Dinda'),
                  'email': strVal('dinda_$ts@urunanaja.app'),
                  'householdId': strVal(hid),
                },
              },
            },
          ],
        );
        expect(
          joinHousehold.statusCode,
          200,
          reason: 'Gabung rumah atomik gagal: ${joinHousehold.body}',
        );
      },
    );

    test('1. TC-EXP-ATOMIC: Client Atomic Write transaksi + debt (DEC-019) berhasil', () async {
      final debtId = '${txId}_${dinda.uid}';
      final res = await firestoreCommit(
        idToken: bima.idToken,
        writes: [
          {
            'update': {
              'name': docName('households/$hid/transactions/$txId'),
              'fields': {
                'id': strVal(txId),
                'householdId': strVal(hid),
                'title': strVal('Token Listrik'),
                'amountTotal': intVal(100000),
                'category': strVal('Listrik dan Air'),
                'storeName': nullVal(),
                'payerUid': strVal(bima.uid),
                'splitMode': strVal('equal'),
                'participantUids': {
                  'arrayValue': {
                    'values': [strVal(bima.uid), strVal(dinda.uid)],
                  },
                },
                'participants': {
                  'arrayValue': {
                    'values': [
                      {
                        'mapValue': {
                          'fields': {
                            'uid': strVal(bima.uid),
                            'displayName': strVal('Bima'),
                            'share': intVal(50000),
                          },
                        },
                      },
                      {
                        'mapValue': {
                          'fields': {
                            'uid': strVal(dinda.uid),
                            'displayName': strVal('Dinda'),
                            'share': intVal(50000),
                          },
                        },
                      },
                    ],
                  },
                },
                'receiptPath': nullVal(),
                'createdBy': strVal(bima.uid),
              },
            },
            'updateTransforms': [
              {'fieldPath': 'createdAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
          {
            'update': {
              'name': docName('households/$hid/debts/$debtId'),
              'fields': {
                'id': strVal(debtId),
                'transactionId': strVal(txId),
                'householdId': strVal(hid),
                'fromUid': strVal(dinda.uid),
                'toUid': strVal(bima.uid),
                'amount': intVal(50000),
                'status': strVal('belum_bayar'),
                'paidMarkedAt': nullVal(),
                'confirmedAt': nullVal(),
              },
            },
            'updateTransforms': [
              {'fieldPath': 'createdAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(
        res.statusCode,
        200,
        reason: 'Atomic write transaksi + debt harus 200 OK: ${res.body}',
      );
    });

    test(
      '2. TC-SEC-NEG-01/02: Outsider & Unauthenticated ditolak (403)',
      () async {
        final unauthStatus = await firestoreGet(
          idToken: null,
          docPath: 'households/$hid/transactions/$txId',
        );
        expect(unauthStatus, 403);

        final outsiderStatus = await firestoreGet(
          idToken: outsider.idToken,
          docPath: 'households/$hid/transactions/$txId',
        );
        expect(outsiderStatus, 403);

        final memberStatus = await firestoreGet(
          idToken: dinda.idToken,
          docPath: 'households/$hid/transactions/$txId',
        );
        expect(memberStatus, 200);
      },
    );

    test(
      '3. TC-DBT-NEG-05: Update transaksi immutable ditolak (403)',
      () async {
        final res = await firestoreCommit(
          idToken: bima.idToken,
          writes: [
            {
              'update': {
                'name': docName('households/$hid/transactions/$txId'),
                'fields': {'amountTotal': intVal(999999)},
              },
              'updateMask': {
                'fieldPaths': ['amountTotal'],
              },
            },
          ],
        );
        expect(res.statusCode, 403);
      },
    );

    test('4. TC-SET-01/02 & NEG: Settlement 2-Langkah, anti self-confirm, immutable lunas', () async {
      final debtId = '${txId}_${dinda.uid}';
      final debtPath = docName('households/$hid/debts/$debtId');

      // Negatif: Debtor mencoba langsung melunaskan sendiri -> DITOLAK (403)
      final selfConfirmEarly = await firestoreCommit(
        idToken: dinda.idToken,
        writes: [
          {
            'update': {
              'name': debtPath,
              'fields': {'status': strVal('lunas')},
            },
            'updateMask': {
              'fieldPaths': ['status'],
            },
            'updateTransforms': [
              {'fieldPath': 'confirmedAt', 'setToServerValue': 'REQUEST_TIME'},
              {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(selfConfirmEarly.statusCode, 403);

      // Positif Langkah 1: Debtor menandai "Saya Sudah Bayar" -> 200 OK
      final markPaid = await firestoreCommit(
        idToken: dinda.idToken,
        writes: [
          {
            'update': {
              'name': debtPath,
              'fields': {'status': strVal('menunggu_konfirmasi')},
            },
            'updateMask': {
              'fieldPaths': ['status'],
            },
            'updateTransforms': [
              {'fieldPath': 'paidMarkedAt', 'setToServerValue': 'REQUEST_TIME'},
              {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(
        markPaid.statusCode,
        200,
        reason: 'Mark paid gagal: ${markPaid.body}',
      );

      // Negatif: Debtor mencoba konfirmasi lunas sendiri -> DITOLAK (403)
      final selfConfirm = await firestoreCommit(
        idToken: dinda.idToken,
        writes: [
          {
            'update': {
              'name': debtPath,
              'fields': {'status': strVal('lunas')},
            },
            'updateMask': {
              'fieldPaths': ['status'],
            },
            'updateTransforms': [
              {'fieldPath': 'confirmedAt', 'setToServerValue': 'REQUEST_TIME'},
              {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(selfConfirm.statusCode, 403);

      // Positif Langkah 2: Creditor (Bima) mengonfirmasi Lunas -> 200 OK
      final confirmPaid = await firestoreCommit(
        idToken: bima.idToken,
        writes: [
          {
            'update': {
              'name': debtPath,
              'fields': {'status': strVal('lunas')},
            },
            'updateMask': {
              'fieldPaths': ['status'],
            },
            'updateTransforms': [
              {'fieldPath': 'confirmedAt', 'setToServerValue': 'REQUEST_TIME'},
              {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(
        confirmPaid.statusCode,
        200,
        reason: 'Confirm gagal: ${confirmPaid.body}',
      );

      // Negatif: Rollback status setelah Lunas -> DITOLAK (403)
      final rollback = await firestoreCommit(
        idToken: bima.idToken,
        writes: [
          {
            'update': {
              'name': debtPath,
              'fields': {'status': strVal('belum_bayar')},
            },
            'updateMask': {
              'fieldPaths': ['status'],
            },
            'updateTransforms': [
              {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(rollback.statusCode, 403);
    });

    test('5. TC-RCP-SEC: Storage Rules (valid <=500KB, >500KB ditolak, fake MIME ditolak, outsider ditolak)', () async {
      final validPath = 'households/$hid/receipts/$txId.jpg';
      final smallJpeg = Uint8List.fromList([
        0xFF,
        0xD8,
        0xFF,
        0xE0,
        ...List.filled(1024, 0x22),
      ]);
      final oversizedJpeg = Uint8List(520000); // > 512.000 bytes

      // Positif: anggota upload JPEG <= 500 KB -> 200 OK
      final okUpload = await storageUpload(
        idToken: bima.idToken,
        objectPath: validPath,
        bytes: smallJpeg,
        contentType: 'image/jpeg',
        uploadedBy: bima.uid,
      );
      expect(
        okUpload.statusCode,
        200,
        reason: 'Upload valid gagal: ${okUpload.body}',
      );

      // Negatif: ukuran > 500 KB -> 403
      final bigUpload = await storageUpload(
        idToken: bima.idToken,
        objectPath: 'households/$hid/receipts/big_$txId.jpg',
        bytes: oversizedJpeg,
        contentType: 'image/jpeg',
        uploadedBy: bima.uid,
      );
      expect(bigUpload.statusCode, 403);

      // Negatif: MIME palsu (text/plain) -> 403
      final fakeMime = await storageUpload(
        idToken: bima.idToken,
        objectPath: 'households/$hid/receipts/mime_$txId.jpg',
        bytes: smallJpeg,
        contentType: 'text/plain',
        uploadedBy: bima.uid,
      );
      expect(fakeMime.statusCode, 403);

      // Negatif: outsider baca struk rumah lain -> 403
      final outsiderRead = await storageGet(
        idToken: outsider.idToken,
        objectPath: validPath,
      );
      expect(outsiderRead, 403);

      // Positif: anggota rumah (Dinda) baca struk -> 200
      final memberRead = await storageGet(
        idToken: dinda.idToken,
        objectPath: validPath,
      );
      expect(memberRead, 200);
    });

    test('6. TC-CHORE-SEC: Firestore Rules Piket (Koordinator rotasi & custom tasks 200, non-koordinator 403, non-assignee complete 403, assignee complete 200)', () async {
      const weekKey = '2026-12-07';
      final choreId = '${weekKey}_0';
      final chorePath = docName('households/$hid/chores/$choreId');

      // Positif: Koordinator membuat jadwal piket untuk Dinda -> 200 OK
      final createChore = await firestoreCommit(
        idToken: bima.idToken,
        writes: [
          {
            'update': {
              'name': chorePath,
              'fields': {
                'id': strVal(choreId),
                'householdId': strVal(hid),
                'weekKey': strVal(weekKey),
                'weekStart': {'timestampValue': '2026-12-06T17:00:00Z'},
                'slotIndex': intVal(0),
                'task': strVal('Cuci piring'),
                'assigneeUid': strVal(dinda.uid),
                'assigneeName': strVal('Dinda'),
                'status': strVal('belum'),
                'doneAt': nullVal(),
                'doneByUid': nullVal(),
              },
            },
          },
        ],
      );
      expect(
        createChore.statusCode,
        200,
        reason:
            'Koordinator buat jadwal piket harus 200 OK: ${createChore.body}',
      );

      // Positif: Koordinator memperbarui daftar tugas kustom (DEC-021) -> 200 OK
      final updateTasksByCoord = await firestoreCommit(
        idToken: bima.idToken,
        writes: [
          {
            'update': {
              'name': docName('households/$hid'),
              'fields': {
                'createdBy': strVal(bima.uid),
                'inviteCode': strVal(inviteCode),
                'choreTasks': {
                  'arrayValue': {
                    'values': [
                      strVal('Cuci piring'),
                      strVal('Kuras bak mandi'),
                    ],
                  },
                },
              },
            },
            'updateMask': {
              'fieldPaths': ['choreTasks'],
            },
            'updateTransforms': [
              {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(
        updateTasksByCoord.statusCode,
        200,
        reason:
            'Koordinator update choreTasks gagal: ${updateTasksByCoord.body}',
      );

      // Negatif: Anggota biasa (Dinda) mencoba ubah choreTasks -> DITOLAK (403)
      final updateTasksByMember = await firestoreCommit(
        idToken: dinda.idToken,
        writes: [
          {
            'update': {
              'name': docName('households/$hid'),
              'fields': {
                'choreTasks': {
                  'arrayValue': {
                    'values': [strVal('Tugas Ilegal')],
                  },
                },
              },
            },
            'updateMask': {
              'fieldPaths': ['choreTasks'],
            },
          },
        ],
      );
      expect(updateTasksByMember.statusCode, 403);

      // Negatif: Outsider mencoba menandai selesai tugas -> DITOLAK (403)
      final completeByOutsider = await firestoreCommit(
        idToken: outsider.idToken,
        writes: [
          {
            'update': {
              'name': chorePath,
              'fields': {
                'status': strVal('selesai'),
                'doneByUid': strVal(outsider.uid),
              },
            },
            'updateMask': {
              'fieldPaths': ['status', 'doneByUid'],
            },
            'updateTransforms': [
              {'fieldPath': 'doneAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(completeByOutsider.statusCode, 403);

      // Positif: Anggota bertugas (Dinda) menandai selesai tugas miliknya -> 200 OK
      final completeByAssignee = await firestoreCommit(
        idToken: dinda.idToken,
        writes: [
          {
            'update': {
              'name': chorePath,
              'fields': {
                'status': strVal('selesai'),
                'doneByUid': strVal(dinda.uid),
              },
            },
            'updateMask': {
              'fieldPaths': ['status', 'doneByUid'],
            },
            'updateTransforms': [
              {'fieldPath': 'doneAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(
        completeByAssignee.statusCode,
        200,
        reason:
            'Assignee tandai selesai harus 200 OK: ${completeByAssignee.body}',
      );
    });

    test('10. Member Phone Rules (Blok B1): Hanya pemilik akun boleh update phone valid +628...', () async {
      // Positif: Dinda update phone miliknya dengan format +628...
      final validSelfUpdate = await firestoreCommit(
        idToken: dinda.idToken,
        writes: [
          {
            'update': {
              'name': docName('households/$hid/members/${dinda.uid}'),
              'fields': {'phone': strVal('+6281234567890')},
            },
            'updateMask': {
              'fieldPaths': ['phone'],
            },
            'updateTransforms': [
              {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(
        validSelfUpdate.statusCode,
        200,
        reason: 'Self update phone valid gagal: ${validSelfUpdate.body}',
      );

      // Negatif: Format nomor tidak diawali +628 -> DITOLAK (403)
      final invalidPhoneUpdate = await firestoreCommit(
        idToken: dinda.idToken,
        writes: [
          {
            'update': {
              'name': docName('households/$hid/members/${dinda.uid}'),
              'fields': {'phone': strVal('081234567890')},
            },
            'updateMask': {
              'fieldPaths': ['phone'],
            },
            'updateTransforms': [
              {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(invalidPhoneUpdate.statusCode, 403);

      // Negatif: Bima (koordinator) mencoba mengubah phone milik Dinda -> DITOLAK (403)
      final otherUserUpdate = await firestoreCommit(
        idToken: bima.idToken,
        writes: [
          {
            'update': {
              'name': docName('households/$hid/members/${dinda.uid}'),
              'fields': {'phone': strVal('+628999999999')},
            },
            'updateMask': {
              'fieldPaths': ['phone'],
            },
            'updateTransforms': [
              {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(otherUserUpdate.statusCode, 403);

      // Negatif: Dinda mencoba menyelipkan eskalasi role saat update phone -> DITOLAK (403)
      final roleEscalation = await firestoreCommit(
        idToken: dinda.idToken,
        writes: [
          {
            'update': {
              'name': docName('households/$hid/members/${dinda.uid}'),
              'fields': {
                'phone': strVal('+6281234567890'),
                'role': strVal('koordinator'),
              },
            },
            'updateMask': {
              'fieldPaths': ['phone', 'role'],
            },
            'updateTransforms': [
              {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
        ],
      );
      expect(roleEscalation.statusCode, 403);
    });
  });
}
