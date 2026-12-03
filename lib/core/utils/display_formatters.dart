/// Formats technical identifiers, enums, snake_case, and SCREAMING_SNAKE_CASE strings
/// into clear, human-readable display labels for user-facing UI without underscores.
abstract final class DisplayFormatters {
  /// Converts an underscored technical identifier or enum into a human-readable label.
  static String formatLabel(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final cleaned = raw.trim();

    // Specific domain workflow mappings
    switch (cleaned.toUpperCase()) {
      case 'IN_PROGRESS':
        return 'In Progress';
      case 'IN_REVIEW':
      case 'UNDER_REVIEW':
        return 'Under Review';
      case 'ACTION_REQUIRED':
        return 'Action Required';
      case 'NOT_STARTED':
        return 'Not Started';
      case 'NOT_SUBMITTED':
        return 'Not Submitted';
      case 'RECHECK_DUE':
        return 'Check Again';
      case 'VERIFIED':
        return 'Verified';
      case 'APPROVED':
        return 'Approved';
      case 'REJECTED':
        return 'Rejected';
      case 'FULL_TIME':
        return 'Full Time';
      case 'PART_TIME':
        return 'Part Time';
      case 'LIVE_IN':
        return 'Live In';
      case 'HOURLY':
        return 'Hourly';
      case 'DAILY':
        return 'Daily';
      case 'MONTHLY':
        return 'Monthly';
      case 'SHIFT':
        return 'Shift';
      case 'ONE_TIME':
        return 'One-time';
      case 'HALF_DAY':
        return 'Half Day';
      case 'ON_LEAVE':
        return 'On Leave';
      case 'PRESENT':
        return 'Present';
      case 'ABSENT':
        return 'Absent';
      case 'JOB_ISSUE':
        return 'Job Issue';
      case 'PAYMENT':
        return 'Payment';
      case 'VERIFICATION':
        return 'Verification';
      case 'TECHNICAL':
        return 'Technical';
      case 'INTERVIEW_SET':
        return 'Interview Set';
      case 'POLICE_CLEARANCE':
        return 'Police Clearance';
      case 'WORK_PROFILE':
        return 'Work Profile';
      case 'VERIFICATION_PENDING':
        return 'Verification Pending';
    }

    // Generic fallback for any other underscore-separated string
    if (cleaned.contains('_')) {
      final parts = cleaned.split('_').where((p) => p.isNotEmpty);
      return parts
          .map((p) {
            if (p.isEmpty) return '';
            return '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}';
          })
          .join(' ');
    }

    return cleaned;
  }

  /// Formats a technical worker or user UUID into a clean, human-friendly application reference ID
  /// consisting of 4 alphabetic characters followed by 8 digits (e.g. SEVA50317599).
  static String formatApplicationReference(
    String? rawId, {
    String prefix = 'SEVA',
  }) {
    if (rawId == null || rawId.trim().isEmpty) {
      return '${prefix.toUpperCase()}20268849';
    }
    final trimmed = rawId.trim();

    // If it already matches 4 characters followed by 8 digits (optionally separated by dash or space)
    final existingPattern = RegExp(r'^([A-Za-z]{4})[- ]?(\d{8})$');
    final match = existingPattern.firstMatch(trimmed);
    if (match != null) {
      return '${match.group(1)!.toUpperCase()}${match.group(2)}';
    }

    // Deterministically generate 8 numeric digits from any UUID or string
    int hash = 5381;
    for (int i = 0; i < trimmed.length; i++) {
      hash = ((hash << 5) + hash) + trimmed.codeUnitAt(i);
      hash &= 0x7FFFFFFF;
    }
    final eightDigits = (hash % 90000000 + 10000000).toString();
    final cleanPrefix = prefix.length == 4 ? prefix.toUpperCase() : 'SEVA';
    return '$cleanPrefix$eightDigits';
  }

  static final RegExp uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Returns true if [value] is a valid RFC-4122 style UUID string.
  static bool isValidUuid(String? value) {
    if (value == null) return false;
    return uuidRegex.hasMatch(value.trim());
  }

  /// Returns true if [value] is a valid UUID or human booking reference (e.g. BK-01A1CE19).
  static bool isValidBookingReferenceFormat(String? value) {
    if (value == null) return false;
    final trimmed = value.trim();
    if (trimmed.isEmpty) return false;
    if (isValidUuid(trimmed)) return true;
    return RegExp(
      r'^#?BK-[A-Z0-9]{4,16}$',
      caseSensitive: false,
    ).hasMatch(trimmed);
  }

  /// Matches [rawInput] (UUID or BK-... reference) against [bookings] and returns the booking UUID.
  static String? resolveBookingUuid<T>(
    String? rawInput,
    Iterable<T> bookings,
    String Function(T) getId,
    String Function(T) getRef,
  ) {
    if (rawInput == null) return null;
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;

    final normalizedNoHash = trimmed.replaceFirst('#', '').toLowerCase();
    final shortCode = normalizedNoHash.startsWith('bk-')
        ? normalizedNoHash.substring(3)
        : normalizedNoHash;

    for (final booking in bookings) {
      final id = getId(booking).trim();
      final ref = getRef(booking).trim();
      final formatted = formatBookingReference(id, backendRef: ref)
          .replaceFirst('#', '')
          .toLowerCase();
      final cleanRef = ref.replaceFirst('#', '').toLowerCase();

      final matches =
          id.toLowerCase() == normalizedNoHash ||
          (cleanRef.isNotEmpty && cleanRef == normalizedNoHash) ||
          formatted == normalizedNoHash ||
          (shortCode.length >= 6 &&
              RegExp(r'^[0-9a-fA-F]+$').hasMatch(shortCode) &&
              id.toLowerCase().startsWith(shortCode));

      if (matches && id.isNotEmpty) {
        return id;
      }
    }
    return null;
  }

  /// Canonical human-readable booking status shared across Main Dashboard and My Work.
  static String formatBookingStatus(
    String? rawStatus, {
    bool hasWorkerResponded = false,
  }) {
    final normalized = (rawStatus ?? '').trim().toUpperCase();
    switch (normalized) {
      case 'NEW':
      case 'NEW_REQUEST':
      case 'PENDING_REVIEW':
        return 'Awaiting Your Response';
      case 'MATCHED':
        return hasWorkerResponded
            ? 'Awaiting Confirmation'
            : 'Awaiting Your Response';
      case 'INTERVIEW_SET':
      case 'INTERVIEW_TRIAL_SCHEDULED':
      case 'TRIAL_SCHEDULED':
      case 'INTERVIEW_SCHEDULED':
        return 'Interview / Trial Scheduled';
      case 'INTERVIEW_TRIAL_COMPLETED':
        return 'Interview / Trial Completed';
      case 'PENDING_PAYMENT':
        return 'Pending Payment';
      case 'UPCOMING':
      case 'CONFIRMED':
        return 'Confirmed';
      case 'ACTIVE':
      case 'IN_PROGRESS':
      case 'WORKING':
        return 'In Progress';
      case 'COMPLETED':
      case 'FINISHED':
        return '✓ Completed';
      case 'CANCELLED':
        return 'Cancelled';
      case 'DECLINED':
        return 'Declined';
      case 'REPLACEMENT_REQUESTED':
        return 'Replacement Requested';
      case 'REPLACED':
        return 'Replaced';
      default:
        return formatLabel(rawStatus).isNotEmpty
            ? formatLabel(rawStatus)
            : 'Pending';
    }
  }

  /// Formats a technical booking UUID or ID into a clean, standardized, human-readable display reference
  /// (e.g. #BK-01A1AF9A, #BK-7821).
  /// Always preserves the underlying raw UUID for API calls.
  static String formatBookingReference(
    String? rawId, {
    String? backendRef,
  }) {
    if (backendRef != null && backendRef.trim().isNotEmpty) {
      final trimmed = backendRef.trim();
      final uuidRegex = RegExp(r'^[#]?[0-9a-fA-F]{8}-[0-9a-fA-F]{4}');
      if (uuidRegex.hasMatch(trimmed)) {
        final cleanUuid = trimmed.replaceFirst('#', '');
        return '#BK-${cleanUuid.substring(0, 8).toUpperCase()}';
      }
      return trimmed.startsWith('#') ? trimmed : '#$trimmed';
    }

    if (rawId == null || rawId.trim().isEmpty) {
      return '#BK-PENDING';
    }

    final trimmed = rawId.trim();

    if (RegExp(r'^#?[A-Za-z]{2,4}-\d+').hasMatch(trimmed)) {
      return trimmed.startsWith('#') ? trimmed : '#$trimmed';
    }

    final cleaned = trimmed.replaceFirst(RegExp(r'^(booking_|job_)'), '');

    final uuidRegex = RegExp(r'^[#]?[0-9a-fA-F]{8}-[0-9a-fA-F]{4}');
    if (uuidRegex.hasMatch(cleaned)) {
      final clean = cleaned.replaceFirst('#', '');
      return '#BK-${clean.substring(0, 8).toUpperCase()}';
    }

    if (cleaned.length >= 8 && RegExp(r'^[0-9a-fA-F]+$').hasMatch(cleaned)) {
      return '#BK-${cleaned.substring(0, 8).toUpperCase()}';
    }

    return cleaned.startsWith('#') ? cleaned : '#$cleaned';
  }

  /// Formats currency with the standard Indian Rupee symbol and Indian numbering format (e.g. ₹28,400).
  static String formatCurrency(num? amount) {
    if (amount == null) return '₹0';
    final intValue = amount.round();
    final isNegative = intValue < 0;
    final absStr = intValue.abs().toString();
    if (absStr.length <= 3) {
      return '${isNegative ? '-' : ''}₹$absStr';
    }
    final lastThree = absStr.substring(absStr.length - 3);
    final rest = absStr.substring(0, absStr.length - 3);
    final buffer = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) {
        buffer.write(',');
      }
      buffer.write(rest[i]);
    }
    buffer.write(',');
    buffer.write(lastThree);
    return '${isNegative ? '-' : ''}₹${buffer.toString()}';
  }

  /// Formats currency in compact notation with Indian Rupee symbol (e.g. ₹28.4K, ₹12K, ₹1.5L).
  static String formatCurrencyCompact(num? amount) {
    if (amount == null || amount == 0) return '₹0';
    final isNegative = amount < 0;
    final absVal = amount.abs();

    if (absVal >= 100000) {
      final inLakhs = absVal / 100000;
      final formatted = inLakhs.toStringAsFixed(inLakhs % 1 == 0 ? 0 : 1);
      return '${isNegative ? '-' : ''}₹${formatted}L';
    }
    if (absVal >= 1000) {
      final inThousands = absVal / 1000;
      final formatted = inThousands.toStringAsFixed(inThousands % 1 == 0 ? 0 : 1);
      return '${isNegative ? '-' : ''}₹${formatted}K';
    }
    return '${isNegative ? '-' : ''}₹${absVal.toInt()}';
  }

  /// Formats ratings with a clean star symbol (e.g. 4.9 ★).
  static String formatRating(num? score) {
    if (score == null || score <= 0) return '0.0 ★';
    return '${score.toDouble().toStringAsFixed(1)} ★';
  }

  /// Formats language ISO codes (e.g. 'en', 'hi', 'te') or names into full readable names.
  static String formatLanguage(String? codeOrName) {
    if (codeOrName == null || codeOrName.trim().isEmpty) return '';
    final cleaned = codeOrName.trim();
    const map = {
      'en': 'English',
      'hi': 'Hindi',
      'te': 'Telugu',
      'ta': 'Tamil',
      'kn': 'Kannada',
      'mr': 'Marathi',
      'bn': 'Bengali',
      'gu': 'Gujarati',
      'ml': 'Malayalam',
      'or': 'Odia',
      'od': 'Odia',
      'pa': 'Punjabi',
      'as': 'Assamese',
      'ur': 'Urdu',
      'bho': 'Bhojpuri',
      'mai': 'Maithili',
      'mwr': 'Marwari',
      'kok': 'Konkani',
      'ne': 'Nepali',
      'sd': 'Sindhi',
      'hne': 'Chhattisgarhi',
    };
    return map[cleaned.toLowerCase()] ?? cleaned;
  }

  /// Converts a full language display name (e.g. 'English', 'Hindi') to its ISO code ('en', 'hi').
  static String toLanguageCode(String? nameOrCode) {
    if (nameOrCode == null || nameOrCode.trim().isEmpty) return '';
    final cleaned = nameOrCode.trim();
    const reverseMap = {
      'english': 'en',
      'hindi': 'hi',
      'telugu': 'te',
      'tamil': 'ta',
      'kannada': 'kn',
      'marathi': 'mr',
      'bengali': 'bn',
      'gujarati': 'gu',
      'malayalam': 'ml',
      'odia': 'or',
      'oriya': 'or',
      'punjabi': 'pa',
      'assamese': 'as',
      'urdu': 'ur',
      'bhojpuri': 'bho',
      'maithili': 'mai',
      'marwari': 'mwr',
      'konkani': 'kok',
      'nepali': 'ne',
      'sindhi': 'sd',
      'chhattisgarhi': 'hne',
    };
    return reverseMap[cleaned.toLowerCase()] ?? cleaned.toLowerCase();
  }

  /// Formats language ISO codes with initial capitalization (e.g. 'en' -> 'En', 'hi' -> 'Hi', 'te' -> 'Te').
  static String formatLanguageCode(String? code) {
    if (code == null || code.trim().isEmpty) return '';
    final cleaned = code.trim();
    if (cleaned.length <= 3) {
      return cleaned[0].toUpperCase() + cleaned.substring(1).toLowerCase();
    }
    return cleaned;
  }
}

extension DisplayLabelExtension on String? {
  /// Converts this string to an underscore-free human-readable display label.
  String toDisplayLabel() => DisplayFormatters.formatLabel(this);
}
