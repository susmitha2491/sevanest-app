class DocumentValidationResult {
  final bool isValid;
  final String? errorMessage;
  final String? contentType;

  const DocumentValidationResult.success({this.contentType})
      : isValid = true,
        errorMessage = null;

  const DocumentValidationResult.failure(this.errorMessage)
      : isValid = false,
        contentType = null;
}

class DocumentValidationUtils {
  DocumentValidationUtils._();

  static const int maxFileSize10Mb = 10 * 1024 * 1024; // 10,485,760 bytes
  static const int maxFileSize5Mb = 5 * 1024 * 1024; // 5,242,880 bytes

  static const String photoSizeExceededMessage =
      'Image size exceeds the 10MB limit. Please select a smaller image.';

  static const String invalidPdfFormatMessage =
      'Only PDF files are accepted for Aadhaar verification. Please select a PDF document.';
  static const String invalidPdfContentMessage =
      'Please select a valid PDF document.';
  static const String unsupportedFileFormatMessage =
      'Unsupported file format. Please select a PDF, JPG, or PNG file.';
  static const String invalidFileContentMessage =
      'Selected file is invalid or corrupted. Please choose a valid PDF, JPG, or PNG file.';
  static const String fileReadErrorMessage =
      'Unable to read this document. Please select another file.';

  /// Extracts a clean filename across platform separators.
  static String safeFileName(String path, {String fallback = 'document'}) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return fallback;
    final parts = trimmed.split(RegExp(r'[/\\]')).where((p) => p.isNotEmpty).toList();
    return parts.isNotEmpty ? parts.last : fallback;
  }

  /// Returns true if the file name or extension represents a PDF file.
  static bool isPdf(String? fileNameOrPath) {
    if (fileNameOrPath == null || fileNameOrPath.trim().isEmpty) return false;
    final lower = fileNameOrPath.trim().toLowerCase();
    return lower.endsWith('.pdf');
  }

  /// Returns true if file size in bytes is valid (> 0 and <= maxBytes).
  static bool isFileSizeValid(int? sizeBytes, {int maxBytes = maxFileSize10Mb}) {
    if (sizeBytes == null || sizeBytes <= 0) return false;
    return sizeBytes <= maxBytes;
  }

  /// Checks whether raw file bytes contain the standard PDF header signature (%PDF).
  /// ISO 32000-1 allows preceding characters up to the first 1024 bytes.
  static bool hasPdfSignature(List<int>? bytes) {
    if (bytes == null || bytes.isEmpty) return false;
    final limit = bytes.length < 1024 ? bytes.length : 1024;
    for (int i = 0; i <= limit - 4; i++) {
      if (bytes[i] == 0x25 && // %
          bytes[i + 1] == 0x50 && // P
          bytes[i + 2] == 0x44 && // D
          bytes[i + 3] == 0x46) { // F
        return true;
      }
    }
    return false;
  }

  static bool hasJpegSignature(List<int>? bytes) {
    if (bytes == null || bytes.length < 3) return false;
    return bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
  }

  static bool hasPngSignature(List<int>? bytes) {
    if (bytes == null || bytes.length < 4) return false;
    return bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47;
  }

  /// Validates extension, magic bytes/MIME type, and size for backend document upload.
  static DocumentValidationResult validateDocumentFile({
    required String? fileName,
    required List<int>? bytes,
    bool pdfOnly = false,
    String? pdfOnlyErrorMessage,
    int maxBytes = maxFileSize10Mb,
  }) {
    if (fileName == null || fileName.trim().isEmpty) {
      return DocumentValidationResult.failure(
        pdfOnly ? (pdfOnlyErrorMessage ?? invalidPdfFormatMessage) : unsupportedFileFormatMessage,
      );
    }

    final lower = fileName.trim().toLowerCase();
    final isPdfExt = lower.endsWith('.pdf');
    final isJpgExt = lower.endsWith('.jpg') || lower.endsWith('.jpeg');
    final isPngExt = lower.endsWith('.png');

    if (pdfOnly && !isPdfExt) {
      return DocumentValidationResult.failure(
        pdfOnlyErrorMessage ?? invalidPdfFormatMessage,
      );
    }
    if (!isPdfExt && !isJpgExt && !isPngExt) {
      return const DocumentValidationResult.failure(unsupportedFileFormatMessage);
    }

    if (bytes == null || bytes.isEmpty) {
      return DocumentValidationResult.failure(
        pdfOnly ? invalidPdfContentMessage : invalidFileContentMessage,
      );
    }

    if (bytes.length > maxBytes) {
      return DocumentValidationResult.failure(
        'File size exceeds ${maxBytes ~/ (1024 * 1024)}MB limit. Please choose a smaller document.',
      );
    }

    String? detectedMime;
    if (hasPdfSignature(bytes)) {
      detectedMime = 'application/pdf';
    } else if (hasPngSignature(bytes)) {
      detectedMime = 'image/png';
    } else if (hasJpegSignature(bytes)) {
      detectedMime = 'image/jpeg';
    }

    if (detectedMime == null) {
      return DocumentValidationResult.failure(
        pdfOnly ? invalidPdfContentMessage : invalidFileContentMessage,
      );
    }

    if (pdfOnly && detectedMime != 'application/pdf') {
      return const DocumentValidationResult.failure(invalidPdfContentMessage);
    }

    // Reject spoofed extension vs content mismatch (e.g. JPEG saved as .pdf or PDF saved as .jpg)
    if ((isPdfExt && detectedMime != 'application/pdf') ||
        (isJpgExt && detectedMime != 'image/jpeg') ||
        (isPngExt && detectedMime != 'image/png')) {
      return const DocumentValidationResult.failure(invalidFileContentMessage);
    }

    return DocumentValidationResult.success(contentType: detectedMime);
  }

  /// Validates that an Aadhaar document is a valid, readable, non-empty PDF file.
  static DocumentValidationResult validateAadhaarPdf({
    required String? fileName,
    required List<int>? bytes,
    int? maxBytes = maxFileSize5Mb,
  }) {
    if (fileName == null || fileName.trim().isEmpty || !isPdf(fileName)) {
      return const DocumentValidationResult.failure(invalidPdfFormatMessage);
    }
    if (bytes == null || bytes.isEmpty) {
      return const DocumentValidationResult.failure(invalidPdfContentMessage);
    }
    if (!hasPdfSignature(bytes)) {
      return const DocumentValidationResult.failure(invalidPdfContentMessage);
    }
    if (maxBytes != null && bytes.length > maxBytes) {
      return DocumentValidationResult.failure(
        'File size exceeds ${maxBytes ~/ (1024 * 1024)}MB limit. Please select a smaller document.',
      );
    }
    return const DocumentValidationResult.success();
  }

  /// Formats file size in bytes to MB with 1 decimal place (e.g. "4.8 MB", "12.5 MB").
  static String formatBytesToMb(int bytes) {
    if (bytes <= 0) return '0.0 MB';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

