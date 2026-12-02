import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/utils/document_validation_utils.dart';

void main() {
  group('BUG-003: Aadhaar KYC PDF-Only Validation Unit Tests', () {
    const validPdfHeader = [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34]; // %PDF-1.4
    const jpegHeader = [0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46];
    const pngHeader = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    const webpHeader = [0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00, 0x57, 0x45, 0x42, 0x50];

    test('1. Valid PDF file is accepted', () {
      final bytes = List<int>.from(validPdfHeader)..addAll(List.filled(100, 0x20));
      final result = DocumentValidationUtils.validateAadhaarPdf(
        fileName: 'aadhaar_card.pdf',
        bytes: bytes,
      );

      expect(result.isValid, isTrue);
      expect(result.errorMessage, isNull);
    });

    test('2. JPG selection is rejected', () {
      final result = DocumentValidationUtils.validateAadhaarPdf(
        fileName: 'aadhaar_front.jpg',
        bytes: jpegHeader,
      );

      expect(result.isValid, isFalse);
      expect(
        result.errorMessage,
        equals(DocumentValidationUtils.invalidPdfFormatMessage),
      );
    });

    test('3. JPEG selection is rejected', () {
      final result = DocumentValidationUtils.validateAadhaarPdf(
        fileName: 'aadhaar_front.jpeg',
        bytes: jpegHeader,
      );

      expect(result.isValid, isFalse);
      expect(
        result.errorMessage,
        equals(DocumentValidationUtils.invalidPdfFormatMessage),
      );
    });

    test('4. PNG selection is rejected', () {
      final result = DocumentValidationUtils.validateAadhaarPdf(
        fileName: 'aadhaar_front.png',
        bytes: pngHeader,
      );

      expect(result.isValid, isFalse);
      expect(
        result.errorMessage,
        equals(DocumentValidationUtils.invalidPdfFormatMessage),
      );
    });

    test('5. WEBP selection is rejected', () {
      final result = DocumentValidationUtils.validateAadhaarPdf(
        fileName: 'aadhaar_front.webp',
        bytes: webpHeader,
      );

      expect(result.isValid, isFalse);
      expect(
        result.errorMessage,
        equals(DocumentValidationUtils.invalidPdfFormatMessage),
      );
    });

    test('6. A file renamed to .pdf without valid PDF content is rejected (fake PDF)', () {
      // Renamed JPG to .pdf
      final fakePdfWithJpgBytes = DocumentValidationUtils.validateAadhaarPdf(
        fileName: 'aadhaar_scanned.pdf',
        bytes: jpegHeader,
      );
      expect(fakePdfWithJpgBytes.isValid, isFalse);
      expect(
        fakePdfWithJpgBytes.errorMessage,
        equals(DocumentValidationUtils.invalidPdfContentMessage),
      );

      // Renamed text file to .pdf
      final fakePdfWithTextBytes = DocumentValidationUtils.validateAadhaarPdf(
        fileName: 'document.pdf',
        bytes: utf8.encode('This is just a text file with no PDF signature'),
      );
      expect(fakePdfWithTextBytes.isValid, isFalse);
      expect(
        fakePdfWithTextBytes.errorMessage,
        equals(DocumentValidationUtils.invalidPdfContentMessage),
      );
    });

    test('7. Empty PDF file (0 bytes) is rejected', () {
      final result = DocumentValidationUtils.validateAadhaarPdf(
        fileName: 'empty_document.pdf',
        bytes: <int>[],
      );

      expect(result.isValid, isFalse);
      expect(
        result.errorMessage,
        equals(DocumentValidationUtils.invalidPdfContentMessage),
      );
    });

    test('8. PDF with leading bytes or BOM within first 1024 bytes is recognized', () {
      // PDF standard ISO 32000-1 allows preceding characters up to first 1024 bytes
      final leadingBytes = List.filled(50, 0x20); // 50 spaces
      final bytes = [...leadingBytes, ...validPdfHeader, ...List.filled(100, 0x00)];

      expect(DocumentValidationUtils.hasPdfSignature(bytes), isTrue);
      final result = DocumentValidationUtils.validateAadhaarPdf(
        fileName: 'prefixed.pdf',
        bytes: bytes,
      );
      expect(result.isValid, isTrue);
    });

    test('9. Oversized PDF exceeds 5MB limit and is rejected', () {
      final oversizedBytes = List<int>.from(validPdfHeader)
        ..addAll(List.filled(5 * 1024 * 1024 + 10, 0x20));

      final result = DocumentValidationUtils.validateAadhaarPdf(
        fileName: 'large_aadhaar.pdf',
        bytes: oversizedBytes,
        maxBytes: DocumentValidationUtils.maxFileSize5Mb,
      );

      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('exceeds 5MB limit'));
    });

    test('10. Missing or null file name is rejected', () {
      final result = DocumentValidationUtils.validateAadhaarPdf(
        fileName: null,
        bytes: validPdfHeader,
      );

      expect(result.isValid, isFalse);
      expect(
        result.errorMessage,
        equals(DocumentValidationUtils.invalidPdfFormatMessage),
      );
    });
  });
}

