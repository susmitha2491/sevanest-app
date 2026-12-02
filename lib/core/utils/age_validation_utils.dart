/// Utilities for validating worker age and date of birth according to
/// SevaNest compliance requirements:
/// - Workers must be at least 18 years of age on registration date.
/// - Exact day, month, and leap-year calculations are enforced (not simple year subtraction).
/// - Future dates, invalid dates, and missing required dates are rejected with clear guidance.
class AgeValidationUtils {
  AgeValidationUtils._();

  static const int minimumWorkerAge = 18;
  static const String underageErrorMessage =
      'Workers must be at least 18 years old to register.';
  static const String futureDateErrorMessage =
      'Date of birth cannot be in the future.';
  static const String invalidDateErrorMessage =
      'Please select a valid date of birth.';
  static const String missingDobErrorMessage =
      'Please select your date of birth';

  /// Calculates the exact completed age in years as of [referenceDate] (defaults to current date).
  ///
  /// Correctly handles leap years and birthday boundaries down to the exact day.
  /// Does NOT simply subtract birth year from current year.
  static int calculateAge(DateTime birthDate, [DateTime? referenceDate]) {
    final ref = referenceDate ?? DateTime.now();
    int age = ref.year - birthDate.year;
    if (ref.month < birthDate.month ||
        (ref.month == birthDate.month && ref.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  /// Returns the maximum selectable date of birth that satisfies the 18+ requirement.
  ///
  /// Dynamically computes the exact date 18 years prior to [referenceDate] (defaults to current date).
  /// Correctly handles leap-year boundaries:
  /// - If [referenceDate] is February 29 on a leap year, 18 years prior will be a common year,
  ///   so the boundary clamps safely to February 28 to avoid month overflow.
  static DateTime getMaximumSelectableDob([DateTime? referenceDate]) {
    final ref = referenceDate ?? DateTime.now();
    final targetYear = ref.year - minimumWorkerAge;
    int targetMonth = ref.month;
    int targetDay = ref.day;

    if (targetMonth == DateTime.february && targetDay == 29) {
      final isLeapYear = (targetYear % 4 == 0 &&
          (targetYear % 100 != 0 || targetYear % 400 == 0));
      if (!isLeapYear) {
        targetDay = 28;
      }
    }
    return DateTime(targetYear, targetMonth, targetDay);
  }

  /// Returns the earliest selectable date of birth (e.g. 80 years prior to [referenceDate]).
  static DateTime getMinimumSelectableDob([
    DateTime? referenceDate,
    int maxAgeYears = 80,
  ]) {
    final ref = referenceDate ?? DateTime.now();
    return DateTime(ref.year - maxAgeYears, 1, 1);
  }

  /// Returns true if the person is at least 18 years of age on [referenceDate]
  /// and the birth date is not in the future.
  static bool isAtLeast18(DateTime? birthDate, [DateTime? referenceDate]) {
    if (birthDate == null) return false;
    final ref = referenceDate ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final bday = DateTime(birthDate.year, birthDate.month, birthDate.day);
    if (bday.isAfter(today)) return false;
    return calculateAge(birthDate, ref) >= minimumWorkerAge;
  }

  /// Validates a [DateTime] date of birth.
  /// Returns null if valid, or a descriptive error message if invalid.
  static String? validateDateOfBirth(
    DateTime? birthDate, {
    DateTime? referenceDate,
    bool isRequired = true,
  }) {
    if (birthDate == null) {
      return isRequired ? missingDobErrorMessage : null;
    }
    final ref = referenceDate ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final bday = DateTime(birthDate.year, birthDate.month, birthDate.day);

    if (bday.isAfter(today)) {
      return futureDateErrorMessage;
    }
    if (calculateAge(birthDate, ref) < minimumWorkerAge) {
      return underageErrorMessage;
    }
    return null;
  }

  /// Validates an ISO date string (YYYY-MM-DD or standard parseable format).
  /// Returns null if valid, or a descriptive error message if invalid.
  static String? validateDateOfBirthString(
    String? dobString, {
    DateTime? referenceDate,
    bool isRequired = true,
  }) {
    if (dobString == null || dobString.trim().isEmpty) {
      return isRequired ? missingDobErrorMessage : null;
    }
    final parsed = DateTime.tryParse(dobString.trim());
    if (parsed == null) {
      return invalidDateErrorMessage;
    }
    return validateDateOfBirth(
      parsed,
      referenceDate: referenceDate,
      isRequired: isRequired,
    );
  }
}
