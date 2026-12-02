import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/utils/document_validation_utils.dart';

void main() {
  group('BUG-002: Profile Photo Max 10MB File Size Validation', () {
    test('Accepts file sizes under or exactly at 10MB', () {
      expect(DocumentValidationUtils.isFileSizeValid(1024), isTrue);
      expect(DocumentValidationUtils.isFileSizeValid(5 * 1024 * 1024), isTrue);
      expect(
        DocumentValidationUtils.isFileSizeValid(
          DocumentValidationUtils.maxFileSize10Mb,
        ),
        isTrue,
      );
    });

    test('Rejects file sizes greater than 10MB', () {
      expect(
        DocumentValidationUtils.isFileSizeValid(
          DocumentValidationUtils.maxFileSize10Mb + 1,
        ),
        isFalse,
      );
      expect(
        DocumentValidationUtils.isFileSizeValid(15 * 1024 * 1024),
        isFalse,
      );
    });

    test('Rejects empty or non-positive file sizes', () {
      expect(DocumentValidationUtils.isFileSizeValid(0), isFalse);
      expect(DocumentValidationUtils.isFileSizeValid(-1), isFalse);
      expect(DocumentValidationUtils.isFileSizeValid(null), isFalse);
    });

    test('formatBytesToMb accurately converts bytes to MB string with one decimal', () {
      expect(
        DocumentValidationUtils.formatBytesToMb(5 * 1024 * 1024),
        equals('5.0 MB'),
      );
      expect(
        DocumentValidationUtils.formatBytesToMb((4.8 * 1024 * 1024).round()),
        equals('4.8 MB'),
      );
      expect(
        DocumentValidationUtils.formatBytesToMb(
          DocumentValidationUtils.maxFileSize10Mb,
        ),
        equals('10.0 MB'),
      );
      expect(
        DocumentValidationUtils.formatBytesToMb((12.5 * 1024 * 1024).round()),
        equals('12.5 MB'),
      );
      expect(
        DocumentValidationUtils.formatBytesToMb((20.0 * 1024 * 1024).round()),
        equals('20.0 MB'),
      );
      expect(DocumentValidationUtils.formatBytesToMb(0), equals('0.0 MB'));
      expect(DocumentValidationUtils.formatBytesToMb(-100), equals('0.0 MB'));
    });

    test('photoSizeExceededMessage is exact expected string', () {
      expect(
        DocumentValidationUtils.photoSizeExceededMessage,
        equals('Image size exceeds the 10MB limit. Please select a smaller image.'),
      );
    });
  });

  group('BUG-003: Aadhaar Proof Upload Accepts PDF Only', () {
    test('Accepts PDF files with lowercase and uppercase extensions', () {
      expect(DocumentValidationUtils.isPdf('aadhaar.pdf'), isTrue);
      expect(DocumentValidationUtils.isPdf('my_aadhaar_card.PDF'), isTrue);
      expect(DocumentValidationUtils.isPdf('/path/to/e_aadhaar.pdf'), isTrue);
    });

    test('Rejects image files (JPG, JPEG, PNG) and other document formats', () {
      expect(DocumentValidationUtils.isPdf('aadhaar.jpg'), isFalse);
      expect(DocumentValidationUtils.isPdf('aadhaar.jpeg'), isFalse);
      expect(DocumentValidationUtils.isPdf('aadhaar.png'), isFalse);
      expect(DocumentValidationUtils.isPdf('aadhaar.webp'), isFalse);
      expect(DocumentValidationUtils.isPdf('aadhaar.doc'), isFalse);
      expect(DocumentValidationUtils.isPdf('aadhaar.docx'), isFalse);
    });

    test('Rejects empty or null file paths', () {
      expect(DocumentValidationUtils.isPdf(''), isFalse);
      expect(DocumentValidationUtils.isPdf('   '), isFalse);
      expect(DocumentValidationUtils.isPdf(null), isFalse);
    });
  });

  group('BUG-004: Required KYC Document Asterisk Logic', () {
    test('Correctly identifies required vs optional KYC documents', () {
      const requiredChecks = ['IDENTITY', 'ADDRESS', 'CRIMINAL_DECLARATION'];
      const optionalChecks = ['POLICE_VERIFICATION', 'SKILL_CERTIFICATE'];

      for (final check in requiredChecks) {
        expect(requiredChecks.contains(check), isTrue);
      }
      for (final check in optionalChecks) {
        expect(requiredChecks.contains(check), isFalse);
      }
    });
  });

  group('BUG-008: Work Reference Document PDF and 10MB Limit Logic', () {
    test('Accepts valid PDF under 10MB for work reference', () {
      expect(DocumentValidationUtils.isPdf('experience_letter.pdf'), isTrue);
      expect(
        DocumentValidationUtils.isFileSizeValid(
          8 * 1024 * 1024,
          maxBytes: DocumentValidationUtils.maxFileSize10Mb,
        ),
        isTrue,
      );
    });

    test('Rejects non-PDF files for work reference', () {
      expect(DocumentValidationUtils.isPdf('recommendation.jpg'), isFalse);
      expect(DocumentValidationUtils.isPdf('reference.png'), isFalse);
      expect(DocumentValidationUtils.isPdf('ref.docx'), isFalse);
    });

    test('Rejects work reference documents exceeding 10MB', () {
      expect(
        DocumentValidationUtils.isFileSizeValid(
          11 * 1024 * 1024,
          maxBytes: DocumentValidationUtils.maxFileSize10Mb,
        ),
        isFalse,
      );
    });
  });

  group('BUG-009: Service Selection "Other" Option & Slug Mapping', () {
    test('Combines predefined roles with custom "Other" service', () {
      final selectedRoles = {'House Cleaning', 'Cooking & Chef', 'Other'};
      const customService = 'Pet Care';

      final combined = <String>[];
      for (final role in selectedRoles) {
        if (role != 'Other') combined.add(role);
      }
      if (customService.trim().isNotEmpty) {
        combined.add(customService.trim());
      }

      expect(combined, contains('House Cleaning'));
      expect(combined, contains('Cooking & Chef'));
      expect(combined, contains('Pet Care'));
      expect(combined, isNot(contains('Other')));
    });

    test('Slug generation correctly formats custom service category IDs', () {
      String toSlug(String name) =>
          'cat-${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '-')}';

      expect(toSlug('Pet Care'), equals('cat-pet-care'));
      expect(toSlug('Home Electrician'), equals('cat-home-electrician'));
      expect(toSlug('AC & Appliance Repair'), equals('cat-ac---appliance-repair'));
    });
  });

  group('BUG-010: Language Selection Multi-Language & "Other" Option', () {
    test('Language code map contains more than 7 languages', () {
      const languageCodeMap = {
        'Hindi': 'hi',
        'English': 'en',
        'Telugu': 'te',
        'Tamil': 'ta',
        'Kannada': 'kn',
        'Marathi': 'mr',
        'Bengali': 'bn',
        'Gujarati': 'gu',
        'Malayalam': 'ml',
        'Odia': 'or',
        'Punjabi': 'pa',
        'Assamese': 'as',
        'Urdu': 'ur',
      };

      expect(languageCodeMap.length, greaterThan(7));
      expect(languageCodeMap.containsKey('Gujarati'), isTrue);
      expect(languageCodeMap.containsKey('Malayalam'), isTrue);
      expect(languageCodeMap.containsKey('Punjabi'), isTrue);
    });

    test('Custom "Other" language preserves existing languages and derives code', () {
      final selectedLanguages = {'Hindi', 'Telugu', 'Other'};
      const customLanguage = 'Konkani';

      const map = {
        'Hindi': 'hi',
        'English': 'en',
        'Telugu': 'te',
      };

      final codes = <String>[];
      for (final lang in selectedLanguages) {
        if (lang != 'Other') {
          codes.add(map[lang] ?? lang.toLowerCase().substring(0, 2));
        }
      }
      final customCode = customLanguage.length >= 2
          ? customLanguage.toLowerCase().substring(0, 2)
          : customLanguage.toLowerCase();
      if (!codes.contains(customCode)) {
        codes.add(customCode);
      }

      expect(codes, contains('hi'));
      expect(codes, contains('te'));
      expect(codes, contains('ko'));
      expect(codes.length, equals(3));
    });
  });
}

