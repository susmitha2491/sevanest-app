import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/utils/age_validation_utils.dart';

void main() {
  group('AgeValidationUtils Unit Tests', () {
    final referenceDate = DateTime(2026, 11, 23); // Standard audit reference date

    test('1. Exactly 18 years old today is accepted', () {
      final dob = DateTime(2008, 11, 23);
      expect(AgeValidationUtils.calculateAge(dob, referenceDate), equals(18));
      expect(AgeValidationUtils.isAtLeast18(dob, referenceDate), isTrue);
      expect(
        AgeValidationUtils.validateDateOfBirth(dob, referenceDate: referenceDate),
        isNull,
      );
    });

    test('2. 18th birthday today is accepted', () {
      final dob = DateTime(2008, 11, 23);
      final error = AgeValidationUtils.validateDateOfBirth(
        dob,
        referenceDate: referenceDate,
      );
      expect(error, isNull);
    });

    test('3. Birthday tomorrow (17 years, 364 days) is rejected', () {
      final dob = DateTime(2008, 11, 24);
      expect(AgeValidationUtils.calculateAge(dob, referenceDate), equals(17));
      expect(AgeValidationUtils.isAtLeast18(dob, referenceDate), isFalse);
      final error = AgeValidationUtils.validateDateOfBirth(
        dob,
        referenceDate: referenceDate,
      );
      expect(error, equals('Workers must be at least 18 years old to register.'));
    });

    test('4. 17 years old is rejected', () {
      final dob = DateTime(2009, 5, 10);
      expect(AgeValidationUtils.calculateAge(dob, referenceDate), equals(17));
      expect(AgeValidationUtils.isAtLeast18(dob, referenceDate), isFalse);
      final error = AgeValidationUtils.validateDateOfBirth(
        dob,
        referenceDate: referenceDate,
      );
      expect(error, equals('Workers must be at least 18 years old to register.'));
    });

    test('5. Future date of birth is rejected', () {
      final tomorrow = referenceDate.add(const Duration(days: 1));
      final farFuture = DateTime(2030, 1, 1);

      expect(AgeValidationUtils.isAtLeast18(tomorrow, referenceDate), isFalse);
      expect(
        AgeValidationUtils.validateDateOfBirth(tomorrow, referenceDate: referenceDate),
        equals('Date of birth cannot be in the future.'),
      );
      expect(
        AgeValidationUtils.validateDateOfBirth(farFuture, referenceDate: referenceDate),
        equals('Date of birth cannot be in the future.'),
      );
    });

    test('6. Invalid date format string is rejected', () {
      final error = AgeValidationUtils.validateDateOfBirthString(
        'not-a-valid-date',
        referenceDate: referenceDate,
      );
      expect(error, equals('Please select a valid date of birth.'));
    });

    test('7. Missing date of birth is rejected when required', () {
      final nullError = AgeValidationUtils.validateDateOfBirth(
        null,
        referenceDate: referenceDate,
        isRequired: true,
      );
      expect(nullError, equals('Please select your date of birth'));

      final emptyError = AgeValidationUtils.validateDateOfBirthString(
        '',
        referenceDate: referenceDate,
        isRequired: true,
      );
      expect(emptyError, equals('Please select your date of birth'));
    });

    test('8. Leap year birthday (Feb 29) boundary handling', () {
      // Born on leap day: 2008-02-29
      final leapDob = DateTime(2008, 2, 29);

      // On 2026-02-28 (day before 18th anniversary in a common year) -> age 17
      final feb28Ref = DateTime(2026, 2, 28);
      expect(AgeValidationUtils.calculateAge(leapDob, feb28Ref), equals(17));
      expect(AgeValidationUtils.isAtLeast18(leapDob, feb28Ref), isFalse);
      expect(
        AgeValidationUtils.validateDateOfBirth(leapDob, referenceDate: feb28Ref),
        equals('Workers must be at least 18 years old to register.'),
      );

      // On 2026-03-01 (18th completed anniversary) -> age 18
      final mar1Ref = DateTime(2026, 3, 1);
      expect(AgeValidationUtils.calculateAge(leapDob, mar1Ref), equals(18));
      expect(AgeValidationUtils.isAtLeast18(leapDob, mar1Ref), isTrue);
      expect(
        AgeValidationUtils.validateDateOfBirth(leapDob, referenceDate: mar1Ref),
        isNull,
      );
    });

    test('9. ISO string parsing and validation (YYYY-MM-DD)', () {
      expect(
        AgeValidationUtils.validateDateOfBirthString(
          '2000-01-15',
          referenceDate: referenceDate,
        ),
        isNull,
      );
      expect(
        AgeValidationUtils.validateDateOfBirthString(
          '2015-06-01',
          referenceDate: referenceDate,
        ),
        equals('Workers must be at least 18 years old to register.'),
      );
    });

    test('10. getMaximumSelectableDob dynamically returns exact 18-year cutoff date', () {
      final maxDob = AgeValidationUtils.getMaximumSelectableDob(referenceDate);
      expect(maxDob, equals(DateTime(2008, 11, 23)));
      expect(AgeValidationUtils.isAtLeast18(maxDob, referenceDate), isTrue);
      expect(AgeValidationUtils.validateDateOfBirth(maxDob, referenceDate: referenceDate), isNull);

      final oneDayAfterCutoff = maxDob.add(const Duration(days: 1));
      expect(AgeValidationUtils.isAtLeast18(oneDayAfterCutoff, referenceDate), isFalse);
      expect(
        AgeValidationUtils.validateDateOfBirth(oneDayAfterCutoff, referenceDate: referenceDate),
        equals('Workers must be at least 18 years old to register.'),
      );
    });

    test('11. getMaximumSelectableDob handles leap year reference dates safely', () {
      // Leap year reference: 2028-02-29
      final leapRef = DateTime(2028, 2, 29);
      final maxDob = AgeValidationUtils.getMaximumSelectableDob(leapRef);
      // 18 years prior (2010) is a non-leap year, so Feb 29 clamps safely to Feb 28
      expect(maxDob, equals(DateTime(2010, 2, 28)));
      expect(AgeValidationUtils.isAtLeast18(maxDob, leapRef), isTrue);
    });

    test('12. getMaximumSelectableDob is dynamic across different calendar years without hardcoding 2008', () {
      final year2030Ref = DateTime(2030, 5, 10);
      final maxDob2030 = AgeValidationUtils.getMaximumSelectableDob(year2030Ref);
      expect(maxDob2030, equals(DateTime(2012, 5, 10)));
      expect(AgeValidationUtils.isAtLeast18(maxDob2030, year2030Ref), isTrue);

      final year2024Ref = DateTime(2024, 1, 1);
      final maxDob2024 = AgeValidationUtils.getMaximumSelectableDob(year2024Ref);
      expect(maxDob2024, equals(DateTime(2006, 1, 1)));
      expect(AgeValidationUtils.isAtLeast18(maxDob2024, year2024Ref), isTrue);
    });

    test('13. getMinimumSelectableDob returns expected earliest selectable date', () {
      final minDob = AgeValidationUtils.getMinimumSelectableDob(referenceDate, 80);
      expect(minDob, equals(DateTime(1946, 1, 1)));
    });
  });
}

