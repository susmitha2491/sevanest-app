class VerificationStatusModel {
  const VerificationStatusModel({
    required this.level,
    this.applicationReference,
    this.applicationStatus,
    this.requiredChecks = const [],
    this.checks = const [],
  });

  final String level; // 'VERIFIED', 'IN_PROGRESS', 'NOT_STARTED'
  final String? applicationReference;
  final String?
  applicationStatus; // 'DRAFT', 'SUBMITTED', 'UNDER_REVIEW', 'ACTION_REQUIRED', 'VERIFIED', 'ACTIVE', 'REJECTED'
  final List<String> requiredChecks;
  final List<CheckViewModel> checks;

  factory VerificationStatusModel.fromJson(Map<String, dynamic> json) {
    return VerificationStatusModel(
      level: (json['level'] ?? 'NOT_STARTED') as String,
      applicationReference: json['applicationReference'] as String?,
      applicationStatus: json['applicationStatus'] as String?,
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
    required this.checkType,
    required this.status,
    required this.required,
    this.remarks,
    this.rejectionCode,
    this.rejectionMessage,
    this.terminal = false,
    this.maskedDocumentNumber,
    this.documentExpiresOn,
    this.documents = const [],
  });

  final String checkType;
  final String
  status; // 'NOT_SUBMITTED', 'SUBMITTED', 'IN_REVIEW', 'APPROVED', 'REJECTED', 'ACTION_REQUIRED', 'RECHECK_DUE'
  final bool required;
  final dynamic remarks;
  final String? rejectionCode;
  final String? rejectionMessage;
  final bool terminal;
  final String? maskedDocumentNumber;
  final String? documentExpiresOn;
  final List<DocumentViewModel> documents;

  bool get isApproved => status.toUpperCase() == 'APPROVED';
  bool get isRejected =>
      status.toUpperCase() == 'REJECTED' ||
      status.toUpperCase() == 'ACTION_REQUIRED' ||
      status.toUpperCase() == 'FAILED';
  bool get isPendingReview =>
      status.toUpperCase() == 'SUBMITTED' ||
      status.toUpperCase() == 'IN_REVIEW' ||
      status.toUpperCase() == 'PENDING';
  bool get isRecheckDue => status.toUpperCase() == 'RECHECK_DUE';
  bool get isNotSubmitted => status.toUpperCase() == 'NOT_SUBMITTED';
  bool get isActionable =>
      (isRejected || isRecheckDue || isNotSubmitted) && !terminal;
  String get effectiveRemark =>
      rejectionMessage ??
      (remarks is String ? remarks as String : remarks?.toString() ?? '');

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
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return 'Approved';
      case 'SUBMITTED':
        return 'Submitted';
      case 'IN_REVIEW':
        return 'In Review';
      case 'REJECTED':
      case 'ACTION_REQUIRED':
        return terminal ? 'Disqualified' : 'Needs Correction';
      case 'RECHECK_DUE':
        return 'Re-check Due';
      case 'NOT_SUBMITTED':
      default:
        return 'Not Submitted';
    }
  }

  factory CheckViewModel.fromJson(Map<String, dynamic> json) {
    return CheckViewModel(
      checkType: (json['checkType'] ?? '') as String,
      status: (json['status'] ?? 'NOT_SUBMITTED') as String,
      required: json['required'] as bool? ?? false,
      remarks: json['remarks'],
      rejectionCode: json['rejectionCode'] as String?,
      rejectionMessage: json['rejectionMessage'] as String?,
      terminal: json['terminal'] as bool? ?? false,
      maskedDocumentNumber: json['maskedDocumentNumber'] as String?,
      documentExpiresOn: json['documentExpiresOn'] as String?,
      documents:
          (json['documents'] as List<dynamic>?)
              ?.map(
                (e) => DocumentViewModel.fromJson(e as Map<String, dynamic>),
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
  });

  final String id;
  final String status;
  final String? contentType;
  final int? sizeBytes;
  final bool submitted;

  factory DocumentViewModel.fromJson(Map<String, dynamic> json) {
    return DocumentViewModel(
      id: (json['id'] ?? '') as String,
      status: (json['status'] ?? '') as String,
      contentType: json['contentType'] as String?,
      sizeBytes: json['sizeBytes'] as int?,
      submitted: json['submitted'] as bool? ?? false,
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
