import 'dart:convert';

/// Utility functions for Indian mobile number validation, phone number normalization,
/// and error message sanitization across authentication and onboarding workflows.
abstract final class PhoneNumberUtils {
  /// Validates whether a mobile number is a valid 10-digit Indian mobile number
  /// starting with 6, 7, 8, or 9.
  static bool isValidIndianMobile(String? mobile) {
    if (mobile == null) return false;
    final cleaned = mobile.replaceAll(RegExp(r'\D'), '');
    return RegExp(r'^[6-9]\d{9}$').hasMatch(cleaned);
  }

  /// Normalizes a phone number by stripping all non-digit characters and
  /// trimming country-code prefixes (such as +91, 91, or leading 0) down to the 10-digit number.
  static String normalize(String? phone) {
    if (phone == null) return '';
    var digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      digits = digits.substring(digits.length - 10);
    }
    return digits;
  }

  /// Checks if two phone numbers match after normalization.
  static bool areSame(String? phone1, String? phone2) {
    final n1 = normalize(phone1);
    final n2 = normalize(phone2);
    if (n1.isEmpty || n2.isEmpty) return false;
    return n1 == n2;
  }

  /// Ensures raw backend validation exceptions, technical JSON, or failure object strings
  /// are converted into clean, human-readable user messages.
  static String sanitizeErrorMessage(
    String? raw, {
    String defaultMessage = 'An error occurred. Please try again.',
  }) {
    if (raw == null || raw.trim().isEmpty) return defaultMessage;
    var text = raw.trim();

    // Check if raw text is JSON or contains JSON
    if (text.startsWith('{') && text.endsWith('}')) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map) {
          final rawMsg = decoded['message'];
          String? msg;
          if (rawMsg is List && rawMsg.isNotEmpty) {
            msg = rawMsg.first.toString();
          } else if (rawMsg != null) {
            msg = rawMsg.toString();
          }
          if (msg != null && msg.isNotEmpty) {
            if (msg.toLowerCase().contains('categoryid') ||
                msg.toLowerCase().contains('uuid')) {
              return 'Please select at least one standard service category. Custom services will be reviewed by our team.';
            }
            if (!msg.contains('{') && !msg.contains('Exception') && !msg.contains('Failure(')) {
              return msg;
            }
          }
        }
      } catch (_) {}
      return defaultMessage;
    }

    if (text.toLowerCase().contains('categoryid') &&
        text.toLowerCase().contains('uuid')) {
      return 'Please select at least one standard service category. Custom services will be reviewed by our team.';
    }

    // Extract structured backend validation messages cleanly:
    // e.g. "Request validation failed: [{field: check, messages: [The check cannot be submitted yet]}]"
    final bracketMsgsMatch =
        RegExp(r'messages:\s*\[([^\]]+)\]').firstMatch(text);
    if (bracketMsgsMatch != null) {
      final extracted = bracketMsgsMatch.group(1)?.trim();
      if (extracted != null &&
          extracted.isNotEmpty &&
          !extracted.contains('{') &&
          !extracted.contains('field:')) {
        return extracted;
      }
    }

    // Check for Failure(message: ...) or Exception strings
    if (text.contains('Failure(')) {
      final withoutCode = text.replaceFirst(
        RegExp(r',\s*code:\s*[^,)]*(?:,\s*statusCode:\s*[^,)]*)?(?:,\s*fieldErrors:\s*\{[^}]*\})?\)\s*$'),
        '',
      );
      final msgStart = withoutCode.indexOf('message:');
      if (msgStart != -1) {
        final inner = withoutCode.substring(msgStart + 8).trim();
        if (inner.isNotEmpty &&
            !inner.startsWith('{') &&
            !inner.contains('[{field:')) {
          return inner;
        }
      }
      return defaultMessage;
    }

    if (text.contains('[{field:') || text.contains('Request validation failed:')) {
      return defaultMessage;
    }

    if (text.startsWith('Exception:')) {
      text = text.replaceFirst('Exception:', '').trim();
    }

    // Filter out common low-level technical socket/HTTP exception artifacts
    if (text.contains('SocketException') ||
        text.contains('ClientException') ||
        text.contains('FormatException') ||
        text.contains('HttpException')) {
      return 'Network connection issue. Please check your internet and try again.';
    }

    return text.isNotEmpty ? text : defaultMessage;
  }
}

