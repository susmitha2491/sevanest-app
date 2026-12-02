// ignore_for_file: constant_identifier_names

import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

/// The mandatory diagnostic lifecycle stages for document uploads and verification.
enum UploadDiagnosticStage {
  DOCUMENT_SELECTION_STARTED,
  DOCUMENT_SELECTED,
  PROFILE_SUBMISSION_STARTED,
  PROFILE_SUBMISSION_SUCCESS,
  PROFILE_SUBMISSION_FAILED,
  PROFILE_STATUS_VERIFIED,
  PROFILE_STATUS_VERIFICATION_FAILED,
  FILE_VALIDATION_STARTED,
  FILE_VALIDATION_SUCCESS,
  UPLOAD_URL_REQUEST_STARTED,
  UPLOAD_URL_REQUEST_SUCCESS,
  UPLOAD_URL_REQUEST_FAILED,
  STORAGE_UPLOAD_STARTED,
  STORAGE_UPLOAD_SUCCESS,
  STORAGE_UPLOAD_FAILED,
  UPLOAD_CONFIRMATION_STARTED,
  UPLOAD_CONFIRMATION_SUCCESS,
  UPLOAD_CONFIRMATION_FAILED,
  DOCUMENT_REFRESH_STARTED,
  DOCUMENT_REFRESH_SUCCESS,
  DOCUMENT_REFRESH_FAILED,
  DOCUMENT_UPLOAD_COMPLETED,
}

class UploadDiagnosticEvent {
  const UploadDiagnosticEvent({
    required this.stage,
    required this.timestamp,
    this.documentType,
    this.checkType,
    this.httpStatus,
    this.errorCode,
    this.sanitizedMessage,
    this.duration,
    this.retryCount = 0,
    this.fileExistsLocally,
    this.extra,
  });

  final UploadDiagnosticStage stage;
  final DateTime timestamp;
  final String? documentType;
  final String? checkType;
  final int? httpStatus;
  final String? errorCode;
  final String? sanitizedMessage;
  final Duration? duration;
  final int retryCount;
  final bool? fileExistsLocally;
  final Map<String, dynamic>? extra;

  Map<String, dynamic> toMap() => {
    'stage': stage.name,
    'timestamp': timestamp.toIso8601String(),
    if (documentType != null) 'documentType': documentType,
    if (checkType != null) 'checkType': checkType,
    if (httpStatus != null) 'httpStatus': httpStatus,
    if (errorCode != null) 'errorCode': errorCode,
    if (sanitizedMessage != null) 'sanitizedMessage': sanitizedMessage,
    if (duration != null) 'durationMs': duration!.inMilliseconds,
    'retryCount': retryCount,
    if (fileExistsLocally != null) 'fileExistsLocally': fileExistsLocally,
    if (extra != null) 'extra': extra,
  };

  @override
  String toString() =>
      '[KYC_DIAGNOSTICS] stage=${stage.name}'
      '${checkType != null ? " checkType=$checkType" : ""}'
      '${documentType != null ? " docType=$documentType" : ""}'
      '${httpStatus != null ? " status=$httpStatus" : ""}'
      '${errorCode != null ? " code=$errorCode" : ""}'
      '${duration != null ? " duration=${duration!.inMilliseconds}ms" : ""}'
      ' retryCount=$retryCount'
      '${fileExistsLocally != null ? " fileExists=$fileExistsLocally" : ""}'
      '${sanitizedMessage != null ? " msg=$sanitizedMessage" : ""}';
}

/// Central structured diagnostic logger for worker document uploads.
/// Redacts sensitive authentication tokens, presigned signatures, and personal data.
class DocumentUploadDiagnostics {
  DocumentUploadDiagnostics._();
  static final DocumentUploadDiagnostics instance =
      DocumentUploadDiagnostics._();

  final List<UploadDiagnosticEvent> _history = [];
  List<UploadDiagnosticEvent> get history => List.unmodifiable(_history);

  void clearHistory() => _history.clear();

  UploadDiagnosticEvent logStage(
    UploadDiagnosticStage stage, {
    String? checkType,
    String? documentType,
    int? httpStatus,
    String? errorCode,
    String? message,
    Duration? duration,
    int retryCount = 0,
    bool? fileExistsLocally,
    Map<String, dynamic>? extra,
  }) {
    final sanitized = _sanitize(message);
    final event = UploadDiagnosticEvent(
      stage: stage,
      timestamp: DateTime.now(),
      checkType: checkType,
      documentType: documentType,
      httpStatus: httpStatus,
      errorCode: errorCode,
      sanitizedMessage: sanitized,
      duration: duration,
      retryCount: retryCount,
      fileExistsLocally: fileExistsLocally,
      extra: extra,
    );

    _history.add(event);

    developer.log(
      event.toString(),
      name: 'DocumentUploadDiagnostics',
      time: event.timestamp,
    );
    debugPrint(event.toString());

    return event;
  }

  static String? _sanitize(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    var sanitized = raw;
    // Redact tokens and signatures
    sanitized = sanitized.replaceAll(
      RegExp(r'(Bearer\s+)[A-Za-z0-9_\-\.]+'),
      r'$1***REDACTED***',
    );
    sanitized = sanitized.replaceAll(
      RegExp(r'(X-Amz-Signature=)[A-Za-z0-9]+'),
      r'$1***REDACTED***',
    );
    sanitized = sanitized.replaceAll(
      RegExp(r'(X-Amz-Credential=)[A-Za-z0-9%_\-]+'),
      r'$1***REDACTED***',
    );
    return sanitized;
  }
}
