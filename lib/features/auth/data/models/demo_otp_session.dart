import 'dart:math';

class DemoOtpSession {
  DemoOtpSession({
    required this.code,
    required this.expiresAt,
    this.remainingAttempts = 3,
  });

  final String code;
  final DateTime expiresAt;
  int remainingAttempts;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Generates a cryptographically secure 6-digit OTP string between 100000 and 999999.
  static DemoOtpSession generate({
    Duration validDuration = const Duration(minutes: 5),
  }) {
    final random = Random.secure();
    final otpInt = 100000 + random.nextInt(900000);
    return DemoOtpSession(
      code: otpInt.toString(),
      expiresAt: DateTime.now().add(validDuration),
      remainingAttempts: 3,
    );
  }
}
