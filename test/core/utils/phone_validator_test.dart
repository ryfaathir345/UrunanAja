import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/core/utils/phone_validator.dart';
import 'package:urunanaja/features/expenses/domain/usecases/build_telephony_reminder_usecase.dart';

void main() {
  group('PhoneValidator', () {
    test('menormalisasi format 08, 628, dan +628 ke +628...', () {
      expect(
        PhoneValidator.normalizeIndonesianPhone('0812-3456-7890'),
        '+6281234567890',
      );
      expect(
        PhoneValidator.normalizeIndonesianPhone('62 812 3456 7890'),
        '+6281234567890',
      );
      expect(
        PhoneValidator.normalizeIndonesianPhone('+6281234567890'),
        '+6281234567890',
      );
      expect(
        PhoneValidator.toWhatsAppDigits('+6281234567890'),
        '6281234567890',
      );
    });

    test('mengembalikan null untuk nomor tidak valid', () {
      expect(PhoneValidator.normalizeIndonesianPhone(''), isNull);
      expect(PhoneValidator.normalizeIndonesianPhone(null), isNull);
      expect(PhoneValidator.normalizeIndonesianPhone('0211234567'), isNull);
      expect(PhoneValidator.normalizeIndonesianPhone('08123'), isNull);
      expect(PhoneValidator.normalizeIndonesianPhone('+62812abc6789'), isNull);
    });

    test('validateAndNormalize melempar ValidationFailure jika invalid', () {
      expect(
        () => PhoneValidator.validateAndNormalize('  '),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => PhoneValidator.validateAndNormalize('0215551234'),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('BuildTelephonyReminderUseCase', () {
    const useCase = BuildTelephonyReminderUseCase();

    test('membentuk URI WhatsApp dengan pesan sopan yang ter-encode', () {
      final uri = useCase.buildUri(
        channel: ReminderChannel.whatsapp,
        rawPhone: '081234567890',
        debtorName: 'Dinda',
        expenseTitle: 'Token Listrik',
        amount: 50000,
        householdName: 'Kontrakan Melati',
      );

      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/6281234567890');
      expect(uri.queryParameters['text'], contains('Halo Dinda'));
      expect(uri.queryParameters['text'], contains('Token Listrik'));
      expect(uri.queryParameters['text'], contains('Rp 50.000'));
      expect(uri.queryParameters['text'], contains('Kontrakan Melati'));
    });

    test('membentuk URI SMS dan Telepon dengan nomor +62', () {
      final smsUri = useCase.buildUri(
        channel: ReminderChannel.sms,
        rawPhone: '081234567890',
        debtorName: 'Dinda',
        expenseTitle: 'Galon Air',
        amount: 20000,
        householdName: 'Kos Mawar',
      );
      final telUri = useCase.buildUri(
        channel: ReminderChannel.phone,
        rawPhone: '081234567890',
        debtorName: 'Dinda',
        expenseTitle: 'Galon Air',
        amount: 20000,
        householdName: 'Kos Mawar',
      );

      expect(smsUri.scheme, 'sms');
      expect(smsUri.path, '+6281234567890');
      expect(smsUri.queryParameters['body'], contains('Rp 20.000'));
      expect(telUri.scheme, 'tel');
      expect(telUri.path, '+6281234567890');
    });

    test('melempar ValidationFailure bila nomor telepon kosong', () {
      expect(
        () => useCase.buildUri(
          channel: ReminderChannel.whatsapp,
          rawPhone: null,
          debtorName: 'Dinda',
          expenseTitle: 'Token Listrik',
          amount: 50000,
          householdName: 'Kontrakan Melati',
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'Nomor telepon Dinda belum tersedia di profil.',
          ),
        ),
      );
    });
  });
}
