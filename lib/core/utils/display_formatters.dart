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
}

extension DisplayLabelExtension on String? {
  /// Converts this string to an underscore-free human-readable display label.
  String toDisplayLabel() => DisplayFormatters.formatLabel(this);
}
