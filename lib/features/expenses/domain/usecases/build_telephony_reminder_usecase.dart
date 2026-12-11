import '../../../../core/errors/failures.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/phone_validator.dart';

enum ReminderChannel {
  whatsapp('WhatsApp'),
  sms('SMS'),
  phone('Telepon');

  final String label;
  const ReminderChannel(this.label);
}

/// Use case domain murni untuk menyusun pesan penagihan sopan dan URI eksternal
/// (WhatsApp, SMS, Telepon) sesuai PRD Bab 6.G & Bab 9.
class BuildTelephonyReminderUseCase {
  const BuildTelephonyReminderUseCase();

  String buildReminderMessage({
    required String debtorName,
    required String expenseTitle,
    required int amount,
    required String householdName,
  }) {
    final nominal = CurrencyFormatter.formatRupiah(amount);
    return 'Halo $debtorName, sekadar mengingatkan dengan ramah untuk tagihan '
        '$expenseTitle sebesar $nominal di rumah $householdName. '
        'Mohon dicek ya, terima kasih.';
  }

  Uri buildUri({
    required ReminderChannel channel,
    required String? rawPhone,
    required String debtorName,
    required String expenseTitle,
    required int amount,
    required String householdName,
  }) {
    if (rawPhone == null || rawPhone.trim().isEmpty) {
      throw ValidationFailure(
        'Nomor telepon $debtorName belum tersedia di profil.',
      );
    }

    final normalized = PhoneValidator.validateAndNormalize(rawPhone);
    final message = buildReminderMessage(
      debtorName: debtorName,
      expenseTitle: expenseTitle,
      amount: amount,
      householdName: householdName,
    );

    switch (channel) {
      case ReminderChannel.whatsapp:
        final waDigits = PhoneValidator.toWhatsAppDigits(normalized);
        return Uri.parse(
          'https://wa.me/$waDigits?text=${Uri.encodeComponent(message)}',
        );
      case ReminderChannel.sms:
        return Uri(
          scheme: 'sms',
          path: normalized,
          queryParameters: {'body': message},
        );
      case ReminderChannel.phone:
        return Uri(scheme: 'tel', path: normalized);
    }
  }
}
