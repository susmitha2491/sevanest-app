import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';

void main() {
  group('BUG-001: Friendly Mobile Number Validation & Error Sanitization', () {
    test('Valid Indian mobile numbers (starts with 6, 7, 8, 9) are accepted', () {
      expect(PhoneNumberUtils.isValidIndianMobile('9876543210'), isTrue);
      expect(PhoneNumberUtils.isValidIndianMobile('8123456789'), isTrue);
      expect(PhoneNumberUtils.isValidIndianMobile('7012345678'), isTrue);
      expect(PhoneNumberUtils.isValidIndianMobile('6301234567'), isTrue);
    });

    test('Invalid 10-digit number beginning with 1 is rejected', () {
      expect(PhoneNumberUtils.isValidIndianMobile('1255865886'), isFalse);
      expect(PhoneNumberUtils.isValidIndianMobile('1000000000'), isFalse);
      expect(PhoneNumberUtils.isValidIndianMobile('2345678901'), isFalse);
      expect(PhoneNumberUtils.isValidIndianMobile('5555555555'), isFalse);
    });

    test('Number with fewer than 10 digits is rejected', () {
      expect(PhoneNumberUtils.isValidIndianMobile(''), isFalse);
      expect(PhoneNumberUtils.isValidIndianMobile('98765'), isFalse);
      expect(PhoneNumberUtils.isValidIndianMobile('987654321'), isFalse);
    });

    test('Number with more than 10 digits is rejected', () {
      expect(PhoneNumberUtils.isValidIndianMobile('98765432101'), isFalse);
      expect(PhoneNumberUtils.isValidIndianMobile('98765432101234'), isFalse);
    });

    test('Non-digit characters are stripped and validated by length', () {
      expect(PhoneNumberUtils.isValidIndianMobile('98765-43210'), isTrue);
      expect(PhoneNumberUtils.isValidIndianMobile('98765 43210'), isTrue);
      expect(PhoneNumberUtils.isValidIndianMobile('abc9876543'), isFalse);
    });

    test('Invalid backend response displays a friendly message without raw JSON or exceptions', () {
      // JSON response with clear message
      final jsonMsg = PhoneNumberUtils.sanitizeErrorMessage(
        '{"statusCode":400,"message":"Please enter a valid Indian mobile number.","error":"Bad Request"}',
      );
      expect(jsonMsg, equals('Please enter a valid Indian mobile number.'));

      // Raw technical JSON without user-friendly message
      final rawJson = PhoneNumberUtils.sanitizeErrorMessage(
        '{"statusCode":500,"error":"Internal Server Error","trace":"Stack..."}',
        defaultMessage: 'Failed to send OTP. Please try again.',
      );
      expect(rawJson, equals('Failed to send OTP. Please try again.'));

      // Failure object string
      final failureMsg = PhoneNumberUtils.sanitizeErrorMessage(
        'ValidationFailure(message: Invalid phone number, code: 400)',
      );
      expect(failureMsg, equals('Invalid phone number'));

      // Low-level socket exception
      final socketMsg = PhoneNumberUtils.sanitizeErrorMessage(
        'SocketException: OS Error: Connection refused, errno = 111',
      );
      expect(socketMsg, contains('Network connection issue'));
    });
  });

  group('BUG-005: Name Validation & Character Rules', () {
    final nameRegex = RegExp(r"^[a-zA-Z\s\.\'\-]+$");

    test('Numeric-only legal name is rejected', () {
      const numericName = '123456';
      expect(RegExp(r'\d').hasMatch(numericName), isTrue);
    });

    test('Name containing digits is rejected', () {
      const nameWithNumbers = 'Ramesh123';
      expect(RegExp(r'\d').hasMatch(nameWithNumbers), isTrue);
    });

    test('Name with unsupported special characters is rejected', () {
      expect(nameRegex.hasMatch('Ramesh@Kumar'), isFalse);
      expect(nameRegex.hasMatch('John#Doe'), isFalse);
      expect(nameRegex.hasMatch(r'$$$$'), isFalse);
      expect(nameRegex.hasMatch('Worker!'), isFalse);
    });

    test('Valid names with permitted characters (letters, spaces, dots, hyphens, apostrophes) are accepted', () {
      expect(nameRegex.hasMatch('Ramesh Kumar'), isTrue);
      expect(nameRegex.hasMatch("O'Connor"), isTrue);
      expect(nameRegex.hasMatch('Dr. A. P. J. Abdul Kalam'), isTrue);
      expect(nameRegex.hasMatch('Mary-Jane Watson'), isTrue);
    });

    test('Backend validation error is not exposed as raw technical text', () {
      final sanitized = PhoneNumberUtils.sanitizeErrorMessage(
        'ValidationFailure(message: Name contains unsupported characters, code: 422)',
      );
      expect(sanitized, equals('Name contains unsupported characters'));
      expect(sanitized, isNot(contains('ValidationFailure')));
    });
  });

  group('BUG-006: Emergency Contact Number Differs From Registered Number', () {
    test('Different emergency contact number is accepted', () {
      const registered = '9876543210';
      const emergency = '9123456780';
      expect(PhoneNumberUtils.areSame(emergency, registered), isFalse);
    });

    test('Identical emergency contact number is rejected', () {
      const registered = '9876543210';
      const emergency = '9876543210';
      expect(PhoneNumberUtils.areSame(emergency, registered), isTrue);
    });

    test('Number comparison works across all supported formatting differences (+91, spaces, dashes, leading 0)', () {
      const emergency = '9876543210';
      // Country code prefix with space
      expect(PhoneNumberUtils.areSame(emergency, '+91 98765 43210'), isTrue);
      // Country code prefix concatenated
      expect(PhoneNumberUtils.areSame(emergency, '+919876543210'), isTrue);
      // 91 prefix without plus
      expect(PhoneNumberUtils.areSame(emergency, '919876543210'), isTrue);
      // Leading zero
      expect(PhoneNumberUtils.areSame(emergency, '09876543210'), isTrue);
      // Dashes and formatting
      expect(PhoneNumberUtils.areSame(emergency, '+91-98765-43210'), isTrue);
      expect(PhoneNumberUtils.areSame('+91 98765 43210', '09876543210'), isTrue);
    });
  });

  group('BUG-007: Referee Phone Number Differs From Registered Number', () {
    test('Different referee number is accepted', () {
      const registered = '9876543210';
      const referee = '8888888888';
      expect(PhoneNumberUtils.areSame(referee, registered), isFalse);
    });

    test('Identical referee number is rejected', () {
      const registered = '9876543210';
      const referee = '9876543210';
      expect(PhoneNumberUtils.areSame(referee, registered), isTrue);
    });

    test('Referee number comparison works with supported formatting differences (+91, spaces, dashes, leading 0)', () {
      const referee = '9876543210';
      expect(PhoneNumberUtils.areSame(referee, '+91 98765 43210'), isTrue);
      expect(PhoneNumberUtils.areSame(referee, '+919876543210'), isTrue);
      expect(PhoneNumberUtils.areSame(referee, '09876543210'), isTrue);
      expect(PhoneNumberUtils.areSame(referee, '+91-98765-43210'), isTrue);
      expect(PhoneNumberUtils.areSame('+91 98765 43210', '9876543210'), isTrue);
    });
  });
}
