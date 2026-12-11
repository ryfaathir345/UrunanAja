// Integration Test: Firebase Auth Emulator Real Communication
// Project: UrunanAja (com.urunanaja.app)
// Reference: Task 3.1-R (Temuan 2 — Firebase Auth Emulator Integration Test)
//
// Test ini berkomunikasi langsung dengan Firebase Authentication Emulator lokal (port 9099)
// menggunakan protokol HTTP Identity Toolkit resmi tanpa mock/fake repository.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const emulatorHost = '127.0.0.1';
  const emulatorPort = 9099;
  const apiKey = 'demo-api-key';
  final baseUrl =
      'http://$emulatorHost:$emulatorPort/identitytoolkit.googleapis.com/v1';

  late HttpClient client;

  setUpAll(() {
    client = HttpClient();
  });

  tearDownAll(() {
    client.close();
  });

  Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('$baseUrl/$endpoint?key=$apiKey');
    final request = await client.postUrl(uri);
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode(body));

    final response = await request.close();
    final responseBody = await response.transform(utf8.decoder).join();
    final json = jsonDecode(responseBody) as Map<String, dynamic>;

    return {'statusCode': response.statusCode, 'body': json};
  }

  group('Firebase Auth Emulator Real Integration Tests (Port 9099)', () {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final testEmail = 'user_$timestamp@urunanaja.app';
    const testPassword = 'Password123!';
    String? validIdToken;
    String? localId;

    test('0. Precheck: Firebase Auth Emulator is reachable', () async {
      try {
        final socket = await Socket.connect(
          emulatorHost,
          emulatorPort,
          timeout: const Duration(seconds: 3),
        );
        await socket.close();
      } catch (e) {
        fail(
          'Firebase Auth Emulator is NOT reachable at $emulatorHost:$emulatorPort.\n'
          'Ensure Firebase Local Emulator Suite is started with:\n'
          'firebase emulators:start --project demo-urunanaja',
        );
      }
    });

    test('1. Skenario 1: Registrasi akun baru pada Auth Emulator', () async {
      final res = await post('accounts:signUp', {
        'email': testEmail,
        'password': testPassword,
        'returnSecureToken': true,
      });

      expect(
        res['statusCode'],
        200,
        reason: 'Status code harus 200 OK saat pendaftaran berhasil',
      );
      final body = res['body'] as Map<String, dynamic>;
      expect(body['email'], testEmail);
      expect(body['localId'], isNotEmpty);
      expect(body['idToken'], isNotEmpty);

      localId = body['localId'] as String;
      validIdToken = body['idToken'] as String;
    });

    test(
      '2. Skenario 2: Login dengan kredensial yang berhasil didaftarkan',
      () async {
        final res = await post('accounts:signInWithPassword', {
          'email': testEmail,
          'password': testPassword,
          'returnSecureToken': true,
        });

        expect(
          res['statusCode'],
          200,
          reason: 'Login dengan akun terdaftar harus mengembalikan 200 OK',
        );
        final body = res['body'] as Map<String, dynamic>;
        expect(body['email'], testEmail);
        expect(body['localId'], localId);
        expect(body['idToken'], isNotEmpty);

        // Perbarui token aktif
        validIdToken = body['idToken'] as String;
      },
    );

    test('3. Skenario 3: Login menggunakan password salah ditolak', () async {
      final res = await post('accounts:signInWithPassword', {
        'email': testEmail,
        'password': 'wrong_password_123',
        'returnSecureToken': true,
      });

      expect(
        res['statusCode'],
        400,
        reason: 'Password salah harus menghasilkan HTTP 400',
      );
      final body = res['body'] as Map<String, dynamic>;
      expect(body.containsKey('error'), isTrue);

      final error = body['error'] as Map<String, dynamic>;
      expect(
        error['message'],
        anyOf(equals('INVALID_LOGIN_CREDENTIALS'), equals('INVALID_PASSWORD')),
      );
    });

    test('4. Skenario 4 & 6: Sesi autentikasi aktif dapat diverifikasi dan dipulihkan', () async {
      expect(validIdToken, isNotNull);

      // Verifikasi sesi akun menggunakan token aktif
      final res = await post('accounts:lookup', {'idToken': validIdToken});

      expect(res['statusCode'], 200);
      final body = res['body'] as Map<String, dynamic>;
      expect(body.containsKey('users'), isTrue);

      final users = body['users'] as List<dynamic>;
      expect(users.isNotEmpty, isTrue);
      expect(users.first['email'], testEmail);
      expect(users.first['localId'], localId);
    });

    test(
      '5. Skenario 5: Sesi tidak valid (setelah logout/token dibuang) ditolak',
      () async {
        // Simulasikan token yang telah dibuang/direset saat logout
        const invalidTokenAfterLogout = 'invalid_token_after_user_logged_out';

        final res = await post('accounts:lookup', {
          'idToken': invalidTokenAfterLogout,
        });

        expect(
          res['statusCode'],
          400,
          reason:
              'Lookup akun dengan token tidak valid harus ditolak (HTTP 400)',
        );
        final body = res['body'] as Map<String, dynamic>;
        expect(body.containsKey('error'), isTrue);

        final error = body['error'] as Map<String, dynamic>;
        expect(error['message'], equals('INVALID_ID_TOKEN'));
      },
    );
  });
}
