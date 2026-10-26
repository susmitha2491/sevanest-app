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
}

extension DisplayLabelExtension on String? {
  /// Converts this string to an underscore-free human-readable display label.
  String toDisplayLabel() => DisplayFormatters.formatLabel(this);
}
