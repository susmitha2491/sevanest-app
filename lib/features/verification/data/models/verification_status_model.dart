class ApplicationRejectionModel {
  const ApplicationRejectionModel({
    this.rejectedAt,
    this.reason,
  });

  final DateTime? rejectedAt;
  final String? reason;

  factory ApplicationRejectionModel.fromJson(Map<String, dynamic> json) {
    return ApplicationRejectionModel(
      rejectedAt: json['rejectedAt'] != null
          ? DateTime.tryParse(json['rejectedAt'].toString())
          : null,
      reason: json['reason']?.toString().trim(),
    );
  }
}

class VerificationStatusModel {
  const VerificationStatusModel({
    required this.level,
    this.applicationReference,
    this.applicationStatus,
    this.applicationRejection,
    this.requiredChecks = const [],
    this.checks = const [],
  });

  final String level; // 'VERIFIED', 'IN_PROGRESS', 'NOT_STARTED'
  final String? applicationReference;
  final String?
  applicationStatus; // 'DRAFT', 'SUBMITTED', 'UNDER_REVIEW', 'ACTION_REQUIRED', 'VERIFIED', 'ACTIVE', 'REJECTED'
  final ApplicationRejectionModel? applicationRejection;
  final List<String> requiredChecks;
  final List<CheckViewModel> checks;

  factory VerificationStatusModel.fromJson(Map<String, dynamic> json) {
    final rawAppRejection = json['applicationRejection'];
    return VerificationStatusModel(
      level: (json['level'] ?? 'NOT_STARTED') as String,
      applicationReference: json['applicationReference'] as String?,
      applicationStatus: json['applicationStatus'] as String?,
      applicationRejection: rawAppRejection is Map
          ? ApplicationRejectionModel.fromJson(
              Map<String, dynamic>.from(rawAppRejection),
            )
          : null,
      requiredChecks:
          (json['requiredChecks'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      checks:
          (json['checks'] as List<dynamic>?)
              ?.map((e) => CheckViewModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  bool get isVerified =>
      level.toUpperCase() == 'VERIFIED' ||
      applicationStatus?.toUpperCase() == 'VERIFIED';
  bool get isActive => applicationStatus?.toUpperCase() == 'ACTIVE';
  bool get isActionRequired =>
      applicationStatus?.toUpperCase() == 'ACTION_REQUIRED';
  List<CheckViewModel> get actionableReverificationChecks =>
      checks.where((c) => c.requiresWorkerReverification).toList();
  bool get hasActionableReverification =>
      isActionRequired || actionableReverificationChecks.isNotEmpty;
  bool get isRejectedOverall => applicationStatus?.toUpperCase() == 'REJECTED';
  bool get isUnderReview => applicationStatus?.toUpperCase() == 'UNDER_REVIEW';
  bool get isInProgress => level.toUpperCase() == 'IN_PROGRESS';
  bool get isNotStarted => level.toUpperCase() == 'NOT_STARTED';

  CheckViewModel? getCheck(String type) {
    for (final c in checks) {
      if (c.checkType.toUpperCase() == type.toUpperCase()) return c;
    }
    return null;
  }

  bool get allRequiredApproved {
    if (requiredChecks.isEmpty) return isVerified;
    for (final req in requiredChecks) {
      final chk = getCheck(req);
      if (chk == null || !chk.isApproved) return false;
    }
    return true;
  }
}

class CheckViewModel {
  const CheckViewModel({
    this.id,
    required this.checkType,
    required this.status,
    required this.required,
    this.remarks,
    this.rejectionCode,
    this.rejectionMessage,
    this.terminal = false,
    this.maskedDocumentNumber,
    this.documentExpiresOn,
    this.isRecheckRequestedFlag = false,
    this.recheckRequestedAt,
    this.submittedAt,
    this.reviewedAt,
    this.documents = const [],
  });

  final String? id;
  final String checkType;
  final String
  status; // 'NOT_SUBMITTED', 'SUBMITTED', 'IN_REVIEW', 'APPROVED', 'REJECTED', 'ACTION_REQUIRED', 'RECHECK_DUE', 'REVERIFICATION_REQUESTED', 'RESUBMISSION_REQUIRED', 'CHANGES_REQUESTED'
  final bool required;
  final dynamic remarks;
  final String? rejectionCode;
  final String? rejectionMessage;
  final bool terminal;
  final String? maskedDocumentNumber;
  final String? documentExpiresOn;
  final bool isRecheckRequestedFlag;
  final String? recheckRequestedAt;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final List<DocumentViewModel> documents;

  static const Set<String> _reverificationStatuses = {
    'RECHECK_DUE',
    'REVERIFICATION_REQUESTED',
    'RESUBMISSION_REQUIRED',
    'CHANGES_REQUESTED',
    'CORRECTION_REQUIRED',
    'REOPENED',
  };

  bool get isApproved {
    final s = status.toUpperCase();
    return s == 'APPROVED' || s == 'VERIFIED';
  }

  bool get isRejected {
    final s = status.toUpperCase();
    return s == 'REJECTED' || s == 'ACTION_REQUIRED' || s == 'FAILED';
  }

  bool get isReverificationRequested =>
      _reverificationStatuses.contains(status.toUpperCase());

  /// Backend POST /admin/verification/checks/{checkId}/recheck moves an APPROVED check
  /// back to IN_REVIEW (setting `isRecheckRequested: true` and remarks)
  /// and opens replacement uploads while unclaimed.
  bool get isExplicitRecheckInReview {
    if (status.toUpperCase() != 'IN_REVIEW' || terminal) return false;
    if (isRecheckRequestedFlag) return true;
    return rejectionCode == null &&
        (effectiveRemark.isNotEmpty ||
            (recheckRequestedAt != null &&
                recheckRequestedAt!.trim().isNotEmpty)) &&
        !(submittedAt != null &&
            reviewedAt != null &&
            submittedAt!.isAfter(reviewedAt!));
  }

  bool get requiresWorkerReverification =>
      !terminal &&
      (isReverificationRequested || isRejected || isExplicitRecheckInReview);

  bool get isPendingReview {
    final s = status.toUpperCase();
    return s == 'SUBMITTED' ||
        (s == 'IN_REVIEW' && !isExplicitRecheckInReview) ||
        s == 'PENDING';
  }

  bool get isRecheckDue => isReverificationRequested;
  bool get isNotSubmitted => status.toUpperCase() == 'NOT_SUBMITTED';
  bool get isActionable =>
      (requiresWorkerReverification || isNotSubmitted) && !terminal;
  bool get isEditableForResubmission => isActionable;

  static String formatDateLabel(String? rawValue) {
    final raw = rawValue?.trim();
    if (raw == null || raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
  }

  String? get formattedRecheckDate {
    final formatted = formatDateLabel(recheckRequestedAt);
    return formatted.isEmpty ? null : formatted;
  }

  static String formatRejectionCode(String? code) {
    final clean = code?.trim();
    if (clean == null || clean.isEmpty) return '';
    switch (clean.toUpperCase()) {
      case 'BLURRY_IMAGE':
        return 'Blurry Image';
      case 'DOCUMENT_EXPIRED':
        return 'Document Expired';
      case 'NAME_MISMATCH':
        return 'Name Mismatch';
      case 'INCOMPLETE_DOCUMENT':
        return 'Incomplete Document';
      case 'INVALID_DOCUMENT_TYPE':
        return 'Invalid Document Type';
      case 'SUSPECTED_TAMPERING':
        return 'Suspected Tampering';
      case 'UNVERIFIABLE_REFERENCE':
        return 'Unverifiable Reference';
      case 'CRIMINAL_RECORD_DISQUALIFIED':
        return 'Criminal Record Disqualified';
      case 'OTHER':
        return 'Other';
      default:
        return clean
            .split('_')
            .where((w) => w.isNotEmpty)
            .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
            .join(' ');
    }
  }

  String get effectiveRemark {
    String customRemark = '';
    if (remarks is String) {
      customRemark = (remarks as String).trim();
    } else if (remarks is Map) {
      final map = remarks as Map;
      final val =
          map['reason'] ?? map['message'] ?? map['note'] ?? map['remark'];
      if (val != null) customRemark = val.toString().trim();
    } else if (remarks != null) {
      customRemark = remarks.toString().trim();
    }
    if (customRemark.isNotEmpty) return customRemark;
    if (rejectionMessage != null && rejectionMessage!.trim().isNotEmpty) {
      return rejectionMessage!.trim();
    }
    return '';
  }

  /// Returns the latest active/uploaded document when multiple versions exist.
  DocumentViewModel? get latestDocument {
    if (documents.isEmpty) return null;
    final candidates = documents.where((d) => !d.isSuperseded).toList();
    final pool = candidates.isNotEmpty ? candidates : documents;
    final uploaded = pool.where((d) => d.isUploadedOrSubmitted).toList();
    final selectedPool = uploaded.isNotEmpty ? uploaded : pool;
    final sorted = List<DocumentViewModel>.from(selectedPool);
    sorted.sort((a, b) {
      final aDate = a.createdAt;
      final bDate = b.createdAt;
      if (aDate != null && bDate != null) {
        return aDate.compareTo(bDate);
      }
      if (aDate != null) return 1;
      if (bDate != null) return -1;
      return 0;
    });
    return sorted.lastOrNull;
  }

  String get displayCheckType {
    switch (checkType.toUpperCase()) {
      case 'IDENTITY':
        return 'Identity Proof (Aadhaar)';
      case 'ADDRESS':
        return 'Residential Address Proof';
      case 'POLICE_VERIFICATION':
        return 'Police Verification & Clearance';
      case 'SKILL_CERTIFICATE':
        return 'Skill Certificate';
      case 'LICENSE':
        return 'Trade / Driving License';
      case 'PREVIOUS_EMPLOYMENT':
        return 'Previous Employment Reference';
      case 'EMERGENCY_CONTACT':
        return 'Emergency Contact';
      default:
        return checkType.replaceAll('_', ' ');
    }
  }

  String get displayStatus {
    final s = status.toUpperCase();
    if (_reverificationStatuses.contains(s)) {
      return s == 'RECHECK_DUE'
          ? 'Re-check Due'
          : 'Action Required – Re-verification';
    }
    switch (s) {
      case 'APPROVED':
      case 'VERIFIED':
        return 'Approved';
      case 'SUBMITTED':
        return 'Submitted';
      case 'IN_REVIEW':
      case 'PENDING':
        return 'In Review';
      case 'REJECTED':
      case 'ACTION_REQUIRED':
      case 'FAILED':
        return terminal ? 'Disqualified' : 'Needs Correction';
      case 'NOT_SUBMITTED':
      default:
        return 'Not Submitted';
    }
  }

  factory CheckViewModel.fromJson(Map<String, dynamic> json) {
    final rawDocs =
        (json['documents'] ?? json['docs'] ?? json['files']) as List<dynamic>?;
    return CheckViewModel(
      id: (json['id'] ?? json['checkId'])?.toString(),
      checkType: (json['checkType'] ?? '') as String,
      status: (json['status'] ?? 'NOT_SUBMITTED') as String,
      required: json['required'] as bool? ?? false,
      remarks:
          json['remarks'] ??
          json['reviewerRemarks'] ??
          json['reason'] ??
          json['instructions'],
      rejectionCode: json['rejectionCode'] as String?,
      rejectionMessage:
          (json['rejectionMessage'] ?? json['rejectionReason']) as String?,
      terminal: json['terminal'] as bool? ?? false,
      maskedDocumentNumber: json['maskedDocumentNumber'] as String?,
      documentExpiresOn:
          (json['documentExpiresOn'] ?? json['expiresAt']) as String?,
      isRecheckRequestedFlag: json['isRecheckRequested'] as bool? ?? false,
      recheckRequestedAt:
          (json['recheckRequestedAt'] ??
                  json['recheckAt'] ??
                  json['reverificationRequestedAt'] ??
                  json['requestedAt'])
              ?.toString(),
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'].toString())
          : null,
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.tryParse(json['reviewedAt'].toString())
          : null,
      documents:
          rawDocs
              ?.whereType<Map>()
              .map(
                (e) => DocumentViewModel.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList() ??
          [],
    );
  }
}

class DocumentViewModel {
  const DocumentViewModel({
    required this.id,
    required this.status,
    this.contentType,
    this.sizeBytes,
    this.submitted = false,
    this.fileName,
    this.fileUrl,
    this.documentType,
    this.createdAt,
  });

  final String id;
  final String status;
  final String? contentType;
  final int? sizeBytes;
  final bool submitted;
  final String? fileName;
  final String? fileUrl;
  final String? documentType;
  final DateTime? createdAt;

  bool get isSuperseded {
    final s = status.toUpperCase();
    return s == 'SUPERSEDED' || s == 'REPLACED' || s == 'ARCHIVED' || s == 'DELETED';
  }

  bool get isUploadedOrSubmitted {
    final s = status.toUpperCase();
    return s == 'UPLOADED' ||
        s == 'READY' ||
        s == 'SUBMITTED' ||
        s == 'VERIFIED' ||
        s == 'APPROVED' ||
        submitted;
  }

  factory DocumentViewModel.fromJson(Map<String, dynamic> json) {
    final rawCreated =
        json['uploadedAt'] ?? json['submittedAt'] ?? json['createdAt'];
    return DocumentViewModel(
      id: (json['id'] ?? json['documentId'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      contentType: json['contentType']?.toString(),
      sizeBytes: json['sizeBytes'] is int
          ? json['sizeBytes'] as int
          : int.tryParse(json['sizeBytes']?.toString() ?? ''),
      submitted: json['submitted'] as bool? ?? false,
      fileName:
          (json['fileName'] ??
                  json['filename'] ??
                  json['originalFileName'] ??
                  json['name'])
              ?.toString(),
      fileUrl:
          (json['fileUrl'] ??
                  json['url'] ??
                  json['downloadUrl'] ??
                  json['viewUrl'])
              ?.toString(),
      documentType: (json['documentType'] ?? json['type'])?.toString(),
      createdAt: rawCreated != null ? DateTime.tryParse(rawCreated.toString()) : null,
    );
  }
}

class DocumentUploadInstructionModel {
  const DocumentUploadInstructionModel({
    required this.documentId,
    required this.checkType,
    required this.uploadUrl,
    required this.httpMethod,
    required this.contentType,
    required this.maxBytes,
  });

  final String documentId;
  final String checkType;
  final String uploadUrl;
  final String httpMethod;
  final String contentType;
  final int maxBytes;

  factory DocumentUploadInstructionModel.fromJson(Map<String, dynamic> json) {
    final upload = json['upload'] as Map<String, dynamic>? ?? {};
    return DocumentUploadInstructionModel(
      documentId: (json['documentId'] ?? '') as String,
      checkType: (json['checkType'] ?? '') as String,
      uploadUrl: (upload['url'] ?? '') as String,
      httpMethod: (upload['method'] ?? 'PUT') as String,
      contentType: (upload['contentType'] ?? 'image/jpeg') as String,
      maxBytes: (upload['maxBytes'] ?? 10485760) as int,
    );
  }
}

/// Strongly-typed independent document upload item state.
/// Ensures each document type (IDENTITY, ADDRESS, POLICE_VERIFICATION, SKILL_CERTIFICATE, LICENSE, PREVIOUS_EMPLOYMENT)
/// maintains isolated state, backend documentId, local file path, upload status and timestamps
/// without being overwritten or cleared by other document actions.
class KycDocumentItemModel {
  const KycDocumentItemModel({
    required this.checkType,
    this.documentType,
    this.documentId,
    this.localFilePath,
    this.localBackPath,
    this.fileName,
    this.fileSizeBytes,
    this.contentType,
    this.status = 'PENDING_UPLOAD',
    this.isUploaded = false,
    this.isDeferred = false,
    this.documentNumber,
    this.expiresOn,
    this.errorMessage,
    this.updatedAt,
  });

  final String checkType;
  final String? documentType;
  final String? documentId;
  final String? localFilePath;
  final String? localBackPath;
  final String? fileName;
  final int? fileSizeBytes;
  final String? contentType;
  final String status;
  final bool isUploaded;
  final bool isDeferred;
  final String? documentNumber;
  final String? expiresOn;
  final String? errorMessage;
  final String? updatedAt;

  bool get hasFile =>
      (localFilePath != null && localFilePath!.isNotEmpty) ||
      (isUploaded && documentId != null && documentId!.isNotEmpty);

  KycDocumentItemModel copyWith({
    String? checkType,
    String? documentType,
    String? documentId,
    String? localFilePath,
    String? localBackPath,
    String? fileName,
    int? fileSizeBytes,
    String? contentType,
    String? status,
    bool? isUploaded,
    bool? isDeferred,
    String? documentNumber,
    String? expiresOn,
    String? errorMessage,
    String? updatedAt,
  }) {
    return KycDocumentItemModel(
      checkType: checkType ?? this.checkType,
      documentType: documentType ?? this.documentType,
      documentId: documentId ?? this.documentId,
      localFilePath: localFilePath ?? this.localFilePath,
      localBackPath: localBackPath ?? this.localBackPath,
      fileName: fileName ?? this.fileName,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      contentType: contentType ?? this.contentType,
      status: status ?? this.status,
      isUploaded: isUploaded ?? this.isUploaded,
      isDeferred: isDeferred ?? this.isDeferred,
      documentNumber: documentNumber ?? this.documentNumber,
      expiresOn: expiresOn ?? this.expiresOn,
      errorMessage: errorMessage ?? this.errorMessage,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'checkType': checkType,
      if (documentType != null) 'documentType': documentType,
      if (documentId != null) 'documentId': documentId,
      if (localFilePath != null) 'localFilePath': localFilePath,
      if (localBackPath != null) 'localBackPath': localBackPath,
      if (fileName != null) 'fileName': fileName,
      if (fileSizeBytes != null) 'fileSizeBytes': fileSizeBytes,
      if (contentType != null) 'contentType': contentType,
      'status': status,
      'isUploaded': isUploaded,
      'isDeferred': isDeferred,
      if (documentNumber != null) 'documentNumber': documentNumber,
      if (expiresOn != null) 'expiresOn': expiresOn,
      if (errorMessage != null) 'errorMessage': errorMessage,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
  }

  factory KycDocumentItemModel.fromJson(Map<String, dynamic> json) {
    return KycDocumentItemModel(
      checkType: (json['checkType'] ?? '') as String,
      documentType: json['documentType'] as String?,
      documentId: json['documentId'] as String?,
      localFilePath: json['localFilePath'] as String?,
      localBackPath: json['localBackPath'] as String?,
      fileName: json['fileName'] as String?,
      fileSizeBytes: json['fileSizeBytes'] as int?,
      contentType: json['contentType'] as String?,
      status: (json['status'] ?? 'PENDING_UPLOAD') as String,
      isUploaded: json['isUploaded'] as bool? ?? false,
      isDeferred: json['isDeferred'] as bool? ?? false,
      documentNumber: json['documentNumber'] as String?,
      expiresOn: json['expiresOn'] as String?,
      errorMessage: json['errorMessage'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }
}
