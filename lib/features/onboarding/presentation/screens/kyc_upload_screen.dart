import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/core/utils/document_upload_diagnostics.dart';
import 'package:sevanest_worker_app/core/utils/document_validation_utils.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/domain/entities/kyc_document_category.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

/// Worker onboarding step 10: KYC documents and compliance declarations.
/// Implements all six backend-supported verification categories with live contracts.
class KycUploadScreen extends ConsumerStatefulWidget {
  const KycUploadScreen({super.key});

  @override
  ConsumerState<KycUploadScreen> createState() => _KycUploadScreenState();
}

class _KycUploadScreenState extends ConsumerState<KycUploadScreen> {
  final ImagePicker _picker = ImagePicker();
  final ScrollController _scrollController = ScrollController();

  // GlobalKeys for auto-scrolling to errors
  final GlobalKey _aadhaarKey = GlobalKey();
  final GlobalKey _addressKey = GlobalKey();
  final GlobalKey _policeKey = GlobalKey();
  final GlobalKey _referenceKey = GlobalKey();

  // Category 1: Aadhaar Identity Card (IDENTITY) - PDF ONLY per BUG-003
  String? _aadhaarPdfPath;
  String? _aadhaarPdfName;
  int? _aadhaarPdfSizeBytes;
  String? _aadhaarError;
  bool _isAadhaarUploaded = false;

  // Category 2: Residential Address Proof (ADDRESS)
  String? _addressProofPath;
  String? _addressProofFileName;
  int? _addressProofSizeBytes;
  String? _addressProofError;
  bool _isAddressProofUploaded = false;

  // Category 3: Police Clearance / Criminal Declaration (POLICE_VERIFICATION)
  bool _hasCriminalRecord = false;
  bool _criminalConsentAccepted = false;
  final TextEditingController _criminalDetailsController = TextEditingController();
  String? _policeCertPath;
  String? _policeCertFileName;
  int? _policeCertSizeBytes;
  String? _policeError;
  bool _isPoliceUploaded = false;

  // Category 4: Prior Reference / Experience Letter (PREVIOUS_EMPLOYMENT) - PDF ONLY per BUG-008
  final TextEditingController _employerNameController = TextEditingController();
  final TextEditingController _employerMobileController = TextEditingController();
  bool _isFirstTimeWorker = false;
  String? _employerNameError;
  String? _employerMobileError;
  String? _referenceError;
  String? _referenceLetterPath;
  String? _referenceLetterFileName;
  int? _referenceLetterSizeBytes;
  bool _isReferenceUploaded = false;

  // Category 5: Skill Certificate / License (SKILL_CERTIFICATE)
  String? _skillCertPath;
  String? _skillCertFileName;
  int? _skillCertSizeBytes;
  bool _isSkillUploaded = false;

  // Category 5b: Driving Licence (Separate card - compulsory for Driver role)
  final GlobalKey _drivingLicenceKey = GlobalKey();
  String? _drivingLicencePath;
  String? _drivingLicenceFileName;
  int? _drivingLicenceSizeBytes;
  String? _drivingLicenceError;
  bool _isDrivingLicenceUploaded = false;

  bool get _isDriver {
    final obState = ref.read(onboardingStateProvider);
    final draft = obState.draftData;
    final roleNames = (draft['roleNames'] as List?)
            ?.map((e) => e.toString().toLowerCase())
            .toList() ??
        (draft['roles'] as List?)
            ?.map((e) => e.toString().toLowerCase())
            .toList() ??
        obState.profile?.categoryIds.map((e) => e.toLowerCase()).toList() ??
        <String>[];
    return roleNames.any((r) => r.contains('driver'));
  }

  // Global submit and per-check upload state
  bool _isSubmitting = false;
  String? _globalError;
  final Set<String> _uploadingChecks = {};
  final Map<String, String> _failedChecks = {};
  final Set<String> _submittedChecks = {};

  @override
  void initState() {
    super.initState();
    _restoreDraftAndState();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _criminalDetailsController.dispose();
    _employerNameController.dispose();
    _employerMobileController.dispose();
    super.dispose();
  }

  bool _resolveIsUploaded(
    OnboardingWizardState state,
    String checkType,
    bool draftFlag,
    KycDocumentItemModel? doc,
  ) {
    final chk = state.verificationStatus?.getCheck(checkType);
    if (chk != null) {
      if (chk.isRejected || (chk.isNotSubmitted && chk.documents.every((d) => d.status.toUpperCase() != 'UPLOADED'))) {
        // Backend check is authoritative when present unless a fresh local upload recorded a documentId
        return doc != null && doc.isUploaded && doc.documentId != null && doc.documentId!.isNotEmpty;
      }
      if (chk.isApproved || chk.isPendingReview || chk.documents.any((d) => d.status.toUpperCase() == 'UPLOADED')) {
        return true;
      }
    }
    return draftFlag ||
        state.isDocumentUploaded(checkType) ||
        (doc?.isUploaded == true && doc?.documentId != null && doc!.documentId!.isNotEmpty);
  }

  void _restoreDraftAndState() {
    final state = ref.read(onboardingStateProvider);
    final draft = state.draftData;

    // 1. Aadhaar Identity Card (PDF Only)
    final idDoc = state.getDocument('IDENTITY');
    _aadhaarPdfPath = (draft['aadhaarFilePath'] as String?) ??
        (draft['aadhaarPdfPath'] as String?) ??
        (draft['kycFrontPath'] as String?) ??
        idDoc?.localFilePath;
    _aadhaarPdfName = (draft['aadhaarFileName'] as String?) ??
        (draft['aadhaarPdfName'] as String?) ??
        idDoc?.fileName;
    if (_aadhaarPdfPath != null && _aadhaarPdfName == null) {
      _aadhaarPdfName = DocumentValidationUtils.safeFileName(_aadhaarPdfPath!);
    }
    _isAadhaarUploaded = _resolveIsUploaded(
      state,
      'IDENTITY',
      draft['isAadhaarUploaded'] == true,
      idDoc,
    );

    // 2. Address Proof
    final addrDoc = state.getDocument('ADDRESS');
    _addressProofPath = (draft['addressProofPath'] as String?) ??
        (draft['addressProofFilePath'] as String?) ??
        addrDoc?.localFilePath;
    _addressProofFileName = (draft['addressProofFileName'] as String?) ??
        addrDoc?.fileName;
    if (_addressProofPath != null && _addressProofFileName == null) {
      _addressProofFileName = DocumentValidationUtils.safeFileName(_addressProofPath!);
    }
    _isAddressProofUploaded = _resolveIsUploaded(
      state,
      'ADDRESS',
      draft['isAddressProofUploaded'] == true,
      addrDoc,
    );

    // 3. Criminal declaration & Police clearance
    _hasCriminalRecord = draft['hasCriminalRecord'] == true ||
        (state.profile?.criminalDeclaration?.hasCriminalRecord ?? false);
    _criminalConsentAccepted = draft['criminalConsentAccepted'] == true ||
        (state.profile?.criminalDeclaration != null);
    final savedDetails = (draft['criminalDetails'] as String?) ??
        state.profile?.criminalDeclaration?.details;
    if (savedDetails != null) {
      _criminalDetailsController.text = savedDetails;
    }
    final polDoc = state.getDocument('POLICE_VERIFICATION');
    _policeCertPath = (draft['policeCertPath'] as String?) ?? polDoc?.localFilePath;
    _policeCertFileName = (draft['policeCertFileName'] as String?) ?? polDoc?.fileName;
    if (_policeCertPath != null && _policeCertFileName == null) {
      _policeCertFileName = DocumentValidationUtils.safeFileName(_policeCertPath!);
    }
    _isPoliceUploaded = _resolveIsUploaded(
      state,
      'POLICE_VERIFICATION',
      draft['isPoliceUploaded'] == true,
      polDoc,
    );

    // 4. Experience / Reference (PREVIOUS_EMPLOYMENT)
    _isFirstTimeWorker = draft['isFirstTimeWorker'] == true;
    final draftPrevEmp = draft['previousEmployer'] as Map<String, dynamic>?;
    final profPrevEmp = state.profile?.previousEmployer;

    final initialEmpName = (profPrevEmp?.name.trim().isNotEmpty == true
            ? profPrevEmp!.name.trim()
            : (draftPrevEmp?['name']?.toString().trim() ??
                draft['employerName']?.toString().trim())) ??
        '';
    final initialEmpMobile = (profPrevEmp?.mobile.trim().isNotEmpty == true
            ? profPrevEmp!.mobile.trim()
            : (draftPrevEmp?['mobile']?.toString().trim() ??
                draft['employerMobile']?.toString().trim())) ??
        '';

    _employerNameController.text = initialEmpName;
    _employerMobileController.text = initialEmpMobile;

    if (profPrevEmp != null && profPrevEmp.name.trim().isNotEmpty) {
      _isFirstTimeWorker = false;
    }

    final refDoc = state.getDocument('PREVIOUS_EMPLOYMENT');
    _referenceLetterPath = (draft['referenceLetterPath'] as String?) ?? refDoc?.localFilePath;
    _referenceLetterFileName = (draft['referenceLetterFileName'] as String?) ?? refDoc?.fileName;
    if (_referenceLetterPath != null && _referenceLetterFileName == null) {
      _referenceLetterFileName = DocumentValidationUtils.safeFileName(_referenceLetterPath!);
    }
    _isReferenceUploaded = _resolveIsUploaded(
      state,
      'PREVIOUS_EMPLOYMENT',
      draft['isExperienceLetterUploaded'] == true || draft['isReferenceUploaded'] == true,
      refDoc,
    );

    // 5. Skill
    final sklDoc = state.getDocument('SKILL_CERTIFICATE');
    _skillCertPath = (draft['skillCertPath'] as String?) ?? sklDoc?.localFilePath;
    _skillCertFileName = (draft['skillCertFileName'] as String?) ?? sklDoc?.fileName;
    if (_skillCertPath != null && _skillCertFileName == null) {
      _skillCertFileName = DocumentValidationUtils.safeFileName(_skillCertPath!);
    }
    _isSkillUploaded = _resolveIsUploaded(
      state,
      'SKILL_CERTIFICATE',
      draft['isSkillUploaded'] == true,
      sklDoc,
    );

    // 5b. Driving Licence (backend checkType: LICENSE)
    final dlDoc = state.getDocument('LICENSE') ?? state.getDocument('DRIVING_LICENSE');
    _drivingLicencePath =
        (draft['drivingLicencePath'] as String?) ?? dlDoc?.localFilePath;
    _drivingLicenceFileName =
        (draft['drivingLicenceFileName'] as String?) ?? dlDoc?.fileName;
    if (_drivingLicencePath != null && _drivingLicenceFileName == null) {
      _drivingLicenceFileName =
          DocumentValidationUtils.safeFileName(_drivingLicencePath!);
    }
    _isDrivingLicenceUploaded = _resolveIsUploaded(
      state,
      'LICENSE',
      draft['isDrivingLicenceUploaded'] == true,
      dlDoc,
    );
  }

  Future<void> _saveCurrentDraft() async {
    final empName = _employerNameController.text.trim();
    final empMobile = _employerMobileController.text.trim();
    final hasEmployer = empName.isNotEmpty || empMobile.isNotEmpty;

    await ref.read(onboardingStateProvider.notifier).saveStepDraft({
      'kycFrontPath': _aadhaarPdfPath,
      'kycBackPath': _aadhaarPdfPath,
      'aadhaarFilePath': _aadhaarPdfPath,
      'aadhaarPdfPath': _aadhaarPdfPath,
      'aadhaarFileName': _aadhaarPdfName,
      'aadhaarPdfName': _aadhaarPdfName,
      'isAadhaarUploaded': _isAadhaarUploaded,
      'addressProofPath': _addressProofPath,
      'addressProofFilePath': _addressProofPath,
      'addressProofFileName': _addressProofFileName,
      'isAddressProofUploaded': _isAddressProofUploaded,
      'hasCriminalRecord': _hasCriminalRecord,
      'criminalConsentAccepted': _criminalConsentAccepted,
      'criminalDetails': _criminalDetailsController.text.trim(),
      'policeCertPath': _policeCertPath,
      'policeCertFileName': _policeCertFileName,
      'isPoliceUploaded': _isPoliceUploaded,
      'isFirstTimeWorker': _isFirstTimeWorker,
      'employerName': empName,
      'employerMobile': empMobile,
      'previousEmployer': _isFirstTimeWorker || !hasEmployer
          ? null
          : {'name': empName, 'mobile': empMobile},
      'referenceLetterPath': _referenceLetterPath,
      'referenceLetterFileName': _referenceLetterFileName,
      'isReferenceUploaded': _isReferenceUploaded,
      'isExperienceLetterUploaded': _isReferenceUploaded,
      'skillCertPath': _skillCertPath,
      'skillCertFileName': _skillCertFileName,
      'isSkillUploaded': _isSkillUploaded,
      'drivingLicencePath': _drivingLicencePath,
      'drivingLicenceFileName': _drivingLicenceFileName,
      'isDrivingLicenceUploaded': _isDrivingLicenceUploaded,
    });
  }

  Future<void> _pickAadhaarPdf() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (picked == null || !mounted) return;

      final name = picked.name;
      final path = picked.path;

      List<int> bytes;
      try {
        bytes = await picked.readAsBytes();
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _aadhaarError = DocumentValidationUtils.fileReadErrorMessage;
        });
        return;
      }

      final validation = DocumentValidationUtils.validateDocumentFile(
        bytes: bytes,
        fileName: name,
        pdfOnly: true,
        pdfOnlyErrorMessage: DocumentValidationUtils.invalidPdfFormatMessage,
        maxBytes: DocumentValidationUtils.maxFileSize10Mb,
      );

      if (!validation.isValid) {
        if (!mounted) return;
        setState(() {
          _aadhaarError = validation.errorMessage;
        });
        return;
      }

      setState(() {
        _aadhaarPdfPath = path;
        _aadhaarPdfName = name;
        _aadhaarPdfSizeBytes = bytes.length;
        _aadhaarError = null;
        _isAadhaarUploaded = false;
        _failedChecks.remove('IDENTITY');
        _globalError = null;
      });
      await _saveCurrentDraft();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _aadhaarError = DocumentValidationUtils.fileReadErrorMessage;
      });
    }
  }

  Future<void> _pickReferencePdf() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (picked == null || !mounted) return;

      final name = picked.name;
      final path = picked.path;

      List<int> bytes;
      try {
        bytes = await picked.readAsBytes();
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _referenceError = DocumentValidationUtils.fileReadErrorMessage;
        });
        return;
      }

      final validation = DocumentValidationUtils.validateDocumentFile(
        bytes: bytes,
        fileName: name,
        pdfOnly: true,
        pdfOnlyErrorMessage:
            'Only PDF files are accepted for Work Reference. Please select a PDF document.',
        maxBytes: DocumentValidationUtils.maxFileSize10Mb,
      );

      if (!validation.isValid) {
        if (!mounted) return;
        setState(() {
          _referenceError = validation.errorMessage;
        });
        return;
      }

      setState(() {
        _referenceLetterPath = path;
        _referenceLetterFileName = name;
        _referenceLetterSizeBytes = bytes.length;
        _referenceError = null;
        _isReferenceUploaded = false;
        _failedChecks.remove('PREVIOUS_EMPLOYMENT');
        _globalError = null;
      });
      await _saveCurrentDraft();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _referenceError = DocumentValidationUtils.fileReadErrorMessage;
      });
    }
  }

  Future<void> _pickDocumentPdf({
    required String checkType,
    required Function(String path, String name, int sizeBytes) onSelected,
  }) async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (picked == null || !mounted) return;

      final name = picked.name;
      final path = picked.path;

      List<int> bytes;
      try {
        bytes = await picked.readAsBytes();
      } catch (e) {
        if (!mounted) return;
        _showPickerError(DocumentValidationUtils.fileReadErrorMessage);
        return;
      }

      final validation = DocumentValidationUtils.validateDocumentFile(
        bytes: bytes,
        fileName: name,
        pdfOnly: true,
        pdfOnlyErrorMessage:
            'Only PDF files are accepted in PDF selection. Please choose a valid PDF.',
        maxBytes: DocumentValidationUtils.maxFileSize10Mb,
      );

      if (!validation.isValid) {
        if (!mounted) return;
        _showPickerError(
          validation.errorMessage ?? DocumentValidationUtils.invalidPdfContentMessage,
        );
        return;
      }

      setState(() {
        onSelected(path ?? '', name, bytes.length);
        _failedChecks.remove(checkType);
        _globalError = null;
      });
      await _saveCurrentDraft();
    } catch (_) {
      if (!mounted) return;
      _showPickerError(DocumentValidationUtils.fileReadErrorMessage);
    }
  }

  Future<void> _pickFile({
    required String checkType,
    required Function(String path, String name, int sizeBytes) onSelected,
    ImageSource source = ImageSource.gallery,
  }) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 88,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final validation = DocumentValidationUtils.validateDocumentFile(
        fileName: file.name,
        bytes: bytes,
        maxBytes: DocumentValidationUtils.maxFileSize10Mb,
      );

      if (!validation.isValid) {
        if (!mounted) return;
        _showPickerError(
          validation.errorMessage ?? DocumentValidationUtils.unsupportedFileFormatMessage,
        );
        return;
      }

      setState(() {
        onSelected(file.path, file.name, bytes.length);
        _failedChecks.remove(checkType);
        _globalError = null;
      });
      await _saveCurrentDraft();
    } catch (_) {
      if (!mounted) return;
      _showPickerError('Unable to access the selected image. Please try again.');
    }
  }

  void _showPickerError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
      ),
    );
  }

  bool _validateAll() {
    bool valid = true;

    // 1. Aadhaar Identity Card (mandatory, PDF only)
    final hasAadhaar = _aadhaarPdfPath != null || _isAadhaarUploaded;
    if (!hasAadhaar) {
      _aadhaarError = 'Please upload front and back of your Aadhaar Card';
      valid = false;
    } else if (_aadhaarPdfName != null &&
        !DocumentValidationUtils.isPdf(_aadhaarPdfName)) {
      _aadhaarError = DocumentValidationUtils.invalidPdfFormatMessage;
      valid = false;
    } else {
      _aadhaarError = null;
    }

    // 2. Residential Address Proof (mandatory)
    final hasAddress = _addressProofPath != null || _isAddressProofUploaded;
    if (!hasAddress) {
      _addressProofError = 'Please upload residential address proof document';
      valid = false;
    } else {
      _addressProofError = null;
    }

    // 3. Criminal Declaration Consent (mandatory)
    if (!_criminalConsentAccepted) {
      _policeError = 'You must confirm the self-declaration consent to proceed';
      valid = false;
    } else if (_hasCriminalRecord &&
        _criminalDetailsController.text.trim().isEmpty) {
      _policeError = 'Please provide details of criminal record or pending case';
      valid = false;
    } else {
      _policeError = null;
    }

    // 4. Prior Employee Reference (optional; validate if not first-time worker and details or doc provided)
    if (_isFirstTimeWorker) {
      _employerNameError = null;
      _employerMobileError = null;
      _referenceError = null;
    } else {
      final empName = _employerNameController.text.trim();
      final empMobile = _employerMobileController.text.trim();
      final hasDoc = _referenceLetterPath != null || _isReferenceUploaded;
      final hasDetails = empName.isNotEmpty || empMobile.isNotEmpty;

      if (hasDoc || hasDetails) {
        if (empName.isEmpty) {
          _employerNameError = 'Please enter supervisor or employer name';
          valid = false;
        } else {
          _employerNameError = null;
        }

        if (empMobile.isEmpty) {
          _employerMobileError = 'Please enter supervisor contact number';
          valid = false;
        } else if (!RegExp(r'^[6-9]\d{9}$').hasMatch(empMobile)) {
          _employerMobileError = 'Enter a valid 10-digit mobile number';
          valid = false;
        } else {
          final registeredMobile = ref.read(authStateProvider).session?.mobile ??
              ref.read(authStateProvider).pendingMobile ??
              ref.read(onboardingStateProvider).draftData['mobile']?.toString() ??
              ref.read(onboardingStateProvider).draftData['phone']?.toString() ??
              ref.read(onboardingStateProvider).profile?.mobile;
          if (PhoneNumberUtils.areSame(empMobile, registeredMobile)) {
            _employerMobileError =
                'Supervisor phone number cannot be the same as your registered mobile number.';
            valid = false;
          } else {
            _employerMobileError = null;
          }
        }
      } else {
        _employerNameError = null;
        _employerMobileError = null;
        _referenceError = null;
      }
    }

    // 5. Driving Licence (compulsory for Driver role)
    if (_isDriver) {
      if (_drivingLicencePath == null && !_isDrivingLicenceUploaded) {
        _drivingLicenceError = 'Driving Licence is compulsory for Driver role.';
        valid = false;
      } else {
        _drivingLicenceError = null;
      }
    } else {
      _drivingLicenceError = null;
    }

    return valid;
  }

  void _scrollToFirstError() {
    GlobalKey? target;
    if (_aadhaarError != null) {
      target = _aadhaarKey;
    } else if (_addressProofError != null) {
      target = _addressKey;
    } else if (_policeError != null) {
      target = _policeKey;
    } else if (_employerNameError != null ||
        _employerMobileError != null ||
        _referenceError != null) {
      target = _referenceKey;
    } else if (_drivingLicenceError != null) {
      target = _drivingLicenceKey;
    }

    if (target != null && target.currentContext != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Scrollable.ensureVisible(
          target!.currentContext!,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
      });
    }
  }

  String _friendlyUploadError(Object e) {
    if (e is NetworkFailure) {
      return e.code == 'TIMEOUT_ERROR'
          ? 'Upload timed out. Check your connection and tap retry — your selected files are saved.'
          : 'Network error while uploading. Check your internet connection and try again.';
    }
    if (e is UnauthorizedFailure) {
      return 'Your session has expired. Please log in again and retry.';
    }
    if (e is AccountRestrictedFailure) {
      return 'Your account cannot modify verification documents right now. Please contact support.';
    }
    if (e is ValidationFailure) {
      final code = (e.code ?? '').toUpperCase();
      if (code == 'DOCUMENT_TYPE_NOT_ALLOWED') {
        return 'This file type or document category is not accepted. Please choose a PDF, JPG, or PNG file.';
      }
      if (code == 'PROFILE_NOT_SUBMITTED' || code == 'PROFILE_INCOMPLETE') {
        return 'Please complete your profile details before uploading documents.';
      }
      final msg = e.message.trim();
      final lower = msg.toLowerCase();
      final isGeneric = msg.isEmpty ||
          lower == 'invalid request' ||
          lower == 'bad request' ||
          lower.startsWith('an error occurred');
      if (!isGeneric) {
        return PhoneNumberUtils.sanitizeErrorMessage(msg);
      }
      return 'Document upload failed. Please check the file and try again.';
    }
    if (e is ServerFailure) {
      if (e.statusCode == 413) {
        return 'Selected file is too large. Please choose a file under 10 MB and retry.';
      }
      if (e.statusCode == 409) {
        return 'This verification check is already under review or approved.';
      }
      if (e.statusCode == 503) {
        return 'Document storage is temporarily unavailable. Please try again shortly.';
      }
      return 'Document upload could not be completed due to a server issue. Your selected files are saved — please try again.';
    }
    final raw = e.toString().replaceFirst('Exception: ', '').trim();
    if (raw.contains('not found on this device') ||
        raw.contains('Selected file') ||
        raw.contains('Unsupported file') ||
        raw.contains('PDF') ||
        raw.contains('10MB') ||
        raw.contains('empty')) {
      return raw;
    }
    return 'Document upload failed. Your selected files are still saved — please try again.';
  }

  Future<bool> _uploadSingleDoc({
    required String checkType,
    required String filePath,
    String? fileName,
    required VoidCallback onSucceeded,
    bool pdfOnly = false,
  }) async {
    if (_uploadingChecks.contains(checkType)) {
      return false;
    }

    if (mounted) {
      setState(() {
        _uploadingChecks.add(checkType);
        _failedChecks.remove(checkType);
      });
    } else {
      _uploadingChecks.add(checkType);
      _failedChecks.remove(checkType);
    }

    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Selected file was not found on this device. Please select it again.');
      }
      final bytes = await file.readAsBytes();
      final resolvedName = (fileName != null && fileName.trim().isNotEmpty)
          ? fileName.trim()
          : DocumentValidationUtils.safeFileName(filePath);
      final validation = DocumentValidationUtils.validateDocumentFile(
        fileName: resolvedName,
        bytes: bytes,
        pdfOnly: pdfOnly,
        maxBytes: DocumentValidationUtils.maxFileSize10Mb,
      );
      if (!validation.isValid || validation.contentType == null) {
        throw ValidationFailure(
          message: validation.errorMessage ?? DocumentValidationUtils.invalidFileContentMessage,
          code: 'INVALID_FILE',
        );
      }

      final contentType = validation.contentType!;
      final repo = ref.read(onboardingRepositoryProvider);

      final instruction = await repo.requestDocumentUpload(
        checkType: checkType,
        contentType: contentType,
        sizeBytes: bytes.length,
      );

      if (instruction.uploadUrl.isEmpty || instruction.documentId.isEmpty) {
        throw const ServerFailure(
          message: 'Server did not return a valid upload link.',
          statusCode: 500,
        );
      }

      if (bytes.length > instruction.maxBytes) {
        throw ValidationFailure(
          message:
              'File exceeds the ${DocumentValidationUtils.formatBytesToMb(instruction.maxBytes)} upload limit.',
          code: 'FILE_TOO_LARGE',
        );
      }

      await repo.uploadDocumentFile(
        uploadUrl: instruction.uploadUrl,
        httpMethod: instruction.httpMethod,
        fileBytes: bytes,
        contentType: instruction.contentType.isNotEmpty
            ? instruction.contentType
            : contentType,
      );

      await repo.confirmDocumentUpload(instruction.documentId);

      try {
        await repo.submitCheck(checkType);
        _submittedChecks.add(checkType);
      } catch (submitErr) {
        debugPrint('[KYC] submitCheck($checkType) notice: $submitErr');
      }

      await ref.read(onboardingStateProvider.notifier).recordDocumentUpload(
        checkType: checkType,
        documentId: instruction.documentId,
        localFilePath: filePath,
        fileName: resolvedName,
        fileSizeBytes: bytes.length,
        contentType: contentType,
        status: 'UPLOADED',
        isUploaded: true,
      );

      onSucceeded();
      if (mounted) {
        setState(() {
          _uploadingChecks.remove(checkType);
          _failedChecks.remove(checkType);
        });
      } else {
        _uploadingChecks.remove(checkType);
        _failedChecks.remove(checkType);
      }
      await _saveCurrentDraft();
      return true;
    } catch (e) {
      final friendly = _friendlyUploadError(e);
      if (mounted) {
        setState(() {
          _uploadingChecks.remove(checkType);
          _failedChecks[checkType] = friendly;
        });
      } else {
        _uploadingChecks.remove(checkType);
        _failedChecks[checkType] = friendly;
      }
      await _saveCurrentDraft();
      rethrow;
    }
  }

  Future<void> _retrySingleCheck(String checkType) async {
    if (_isSubmitting || _uploadingChecks.contains(checkType)) return;
    if (mounted) {
      setState(() => _globalError = null);
    }
    try {
      switch (checkType) {
        case 'IDENTITY':
          if (_aadhaarPdfPath == null) return;
          await _uploadSingleDoc(
            checkType: 'IDENTITY',
            filePath: _aadhaarPdfPath!,
            fileName: _aadhaarPdfName,
            pdfOnly: true,
            onSucceeded: () => _isAadhaarUploaded = true,
          );
          break;
        case 'ADDRESS':
          if (_addressProofPath == null) return;
          await _uploadSingleDoc(
            checkType: 'ADDRESS',
            filePath: _addressProofPath!,
            fileName: _addressProofFileName,
            onSucceeded: () => _isAddressProofUploaded = true,
          );
          break;
        case 'POLICE_VERIFICATION':
          if (_policeCertPath == null) return;
          await _uploadSingleDoc(
            checkType: 'POLICE_VERIFICATION',
            filePath: _policeCertPath!,
            fileName: _policeCertFileName,
            onSucceeded: () => _isPoliceUploaded = true,
          );
          break;
        case 'PREVIOUS_EMPLOYMENT':
          if (_referenceLetterPath == null) return;
          await _uploadSingleDoc(
            checkType: 'PREVIOUS_EMPLOYMENT',
            filePath: _referenceLetterPath!,
            fileName: _referenceLetterFileName,
            pdfOnly: true,
            onSucceeded: () => _isReferenceUploaded = true,
          );
          break;
        case 'SKILL_CERTIFICATE':
          if (_skillCertPath == null) return;
          await _uploadSingleDoc(
            checkType: 'SKILL_CERTIFICATE',
            filePath: _skillCertPath!,
            fileName: _skillCertFileName,
            onSucceeded: () => _isSkillUploaded = true,
          );
          break;
        case 'LICENSE':
          if (_drivingLicencePath == null) return;
          await _uploadSingleDoc(
            checkType: 'LICENSE',
            filePath: _drivingLicencePath!,
            fileName: _drivingLicenceFileName,
            onSucceeded: () => _isDrivingLicenceUploaded = true,
          );
          break;
      }
      try {
        await ref.read(onboardingRepositoryProvider).getVerificationStatus();
        await ref.read(onboardingStateProvider.notifier).loadInitialProgress(silent: true);
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _globalError = _friendlyUploadError(e);
      });
    }
  }

  Future<void> _submitForVerification() async {
    if (_isSubmitting || _uploadingChecks.isNotEmpty) return;

    if (!_validateAll()) {
      setState(() {});
      _scrollToFirstError();
      return;
    }

    setState(() {
      _isSubmitting = true;
      _globalError = null;
    });

    final repo = ref.read(onboardingRepositoryProvider);

    try {
      // 1. Ensure worker profile is submitted prior to verification upload
      final obState = ref.read(onboardingStateProvider);
      final profileStatus = obState.profile?.onboardingStatus?.toUpperCase();
      if (profileStatus != 'SUBMITTED') {
        try {
          await repo.submitProfileForVerification();
        } catch (e) {
          debugPrint('[KYC] Profile submission notice: $e');
          if (e is ValidationFailure &&
              (e.code == 'PROFILE_INCOMPLETE' || e.statusCode == 422)) {
            rethrow;
          }
        }
      }

      // 2. Submit Criminal Declaration
      await repo.setCriminalDeclaration(
        hasCriminalRecord: _hasCriminalRecord,
        details: _hasCriminalRecord ? _criminalDetailsController.text.trim() : null,
        accepted: true,
      );

      // 3. Upload Aadhaar Identity Card (PDF Only)
      if (_aadhaarPdfPath != null && !_isAadhaarUploaded) {
        await _uploadSingleDoc(
          checkType: 'IDENTITY',
          filePath: _aadhaarPdfPath!,
          fileName: _aadhaarPdfName,
          pdfOnly: true,
          onSucceeded: () => _isAadhaarUploaded = true,
        );
      }

      // 4. Upload Address Proof
      if (_addressProofPath != null && !_isAddressProofUploaded) {
        await _uploadSingleDoc(
          checkType: 'ADDRESS',
          filePath: _addressProofPath!,
          fileName: _addressProofFileName,
          onSucceeded: () => _isAddressProofUploaded = true,
        );
      }

      // 5. Upload Police Clearance Certificate (optional)
      if (_policeCertPath != null && !_isPoliceUploaded) {
        await _uploadSingleDoc(
          checkType: 'POLICE_VERIFICATION',
          filePath: _policeCertPath!,
          fileName: _policeCertFileName,
          onSucceeded: () => _isPoliceUploaded = true,
        );
      } else {
        try {
          await repo.submitCheck('POLICE_VERIFICATION');
          _submittedChecks.add('POLICE_VERIFICATION');
        } catch (e) {
          debugPrint('[KYC] POLICE_VERIFICATION submitCheck note: $e');
        }
      }

      // 6. Previous Employer & Prior Reference Letter
      if (!_isFirstTimeWorker) {
        final empName = _employerNameController.text.trim();
        final empMobile = _employerMobileController.text.trim();

        if (empName.isNotEmpty && empMobile.isNotEmpty) {
          debugPrint('[KYC] Persisting previousEmployer to profile before check submission...');
          try {
            await repo.updateProfileStep({
              'previousEmployer': {'name': empName, 'mobile': empMobile},
            });
          } catch (patchErr) {
            debugPrint('[KYC] updateProfileStep for previousEmployer notice: $patchErr');
          }
        }

        if (_referenceLetterPath != null && !_isReferenceUploaded) {
          await _uploadSingleDoc(
            checkType: 'PREVIOUS_EMPLOYMENT',
            filePath: _referenceLetterPath!,
            fileName: _referenceLetterFileName,
            pdfOnly: true,
            onSucceeded: () => _isReferenceUploaded = true,
          );
        } else if (empName.isNotEmpty && empMobile.isNotEmpty) {
          try {
            debugPrint('[KYC] Submitting PREVIOUS_EMPLOYMENT check...');
            await repo.submitCheck('PREVIOUS_EMPLOYMENT');
            _submittedChecks.add('PREVIOUS_EMPLOYMENT');
          } catch (checkErr) {
            debugPrint('[KYC] PREVIOUS_EMPLOYMENT submitCheck note: $checkErr');
          }
        }
      } else {
        debugPrint('[KYC] First-time worker: skipping PREVIOUS_EMPLOYMENT submission.');
      }

      // 7. Upload Skill Certificate (optional)
      if (_skillCertPath != null && !_isSkillUploaded) {
        await _uploadSingleDoc(
          checkType: 'SKILL_CERTIFICATE',
          filePath: _skillCertPath!,
          fileName: _skillCertFileName,
          onSucceeded: () => _isSkillUploaded = true,
        );
      }

      // 7b. Upload Driving Licence (backend checkType: LICENSE)
      if (_drivingLicencePath != null && !_isDrivingLicenceUploaded) {
        await _uploadSingleDoc(
          checkType: 'LICENSE',
          filePath: _drivingLicencePath!,
          fileName: _drivingLicenceFileName,
          onSucceeded: () => _isDrivingLicenceUploaded = true,
        );
      }

      // 7c. Submit Emergency Contact check
      try {
        await repo.submitCheck('EMERGENCY_CONTACT');
        _submittedChecks.add('EMERGENCY_CONTACT');
      } catch (e) {
        debugPrint('[KYC] EMERGENCY_CONTACT submitCheck note: $e');
      }

      // 8. Refresh authoritative verification status from backend
      VerificationStatusModel? latestStatus;
      try {
        latestStatus = await repo.getVerificationStatus();
        await ref.read(onboardingStateProvider.notifier).loadInitialProgress(silent: true);
      } catch (_) {}

      // 8b. Guard against unconfirmed mandatory documents before finalizing
      final latestState = ref.read(onboardingStateProvider);
      bool isMandatoryConfirmed(String ct, bool localFlag) {
        final chk = latestStatus?.getCheck(ct);
        if (chk != null) {
          if (chk.isApproved ||
              chk.isPendingReview ||
              chk.documents.any((d) => d.status.toUpperCase() == 'UPLOADED')) {
            return true;
          }
          if (chk.isNotSubmitted || chk.isRejected) {
            return false;
          }
        }
        return localFlag && latestState.isDocumentUploaded(ct);
      }

      final identityReady = isMandatoryConfirmed('IDENTITY', _isAadhaarUploaded);
      final addressReady = isMandatoryConfirmed('ADDRESS', _isAddressProofUploaded);
      final licenceReady =
          !_isDriver || isMandatoryConfirmed('LICENSE', _isDrivingLicenceUploaded);

      if (!identityReady || !addressReady || !licenceReady) {
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
          _isAadhaarUploaded = identityReady;
          _isAddressProofUploaded = addressReady;
          if (_isDriver) _isDrivingLicenceUploaded = licenceReady;
          _globalError =
              'Mandatory document upload could not be confirmed by the server. Please retry uploading the pending documents.';
        });
        await _saveCurrentDraft();
        return;
      }

      final empName = _employerNameController.text.trim();
      final empMobile = _employerMobileController.text.trim();
      final hasEmployer = empName.isNotEmpty || empMobile.isNotEmpty;

      // 9. Persist success to draft
      await ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'kycUploaded': true,
        'isAadhaarUploaded': _isAadhaarUploaded,
        'isAddressProofUploaded': _isAddressProofUploaded,
        'isPoliceUploaded': _isPoliceUploaded,
        'isReferenceUploaded': _isReferenceUploaded,
        'isExperienceLetterUploaded': _isReferenceUploaded,
        'isSkillUploaded': _isSkillUploaded,
        'drivingLicencePath': _drivingLicencePath,
        'drivingLicenceFileName': _drivingLicenceFileName,
        'isDrivingLicenceUploaded': _isDrivingLicenceUploaded,
        'criminalSelfDeclarationConfirmed': true,
        'isFirstTimeWorker': _isFirstTimeWorker,
        'employerName': empName,
        'employerMobile': empMobile,
        'previousEmployer': _isFirstTimeWorker || !hasEmployer
            ? null
            : {'name': empName, 'mobile': empMobile},
      });

      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(RouteNames.kycSuccess);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _globalError = _friendlyUploadError(e);
      });
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.UPLOAD_CONFIRMATION_FAILED,
        message: e.toString(),
      );
    }
  }

  _CardStatusInfo _resolveCardStatus({
    required String checkType,
    required OnboardingWizardState obState,
    required bool hasLocalFile,
    required bool isLocallyUploaded,
    String? customIdleLabel,
    String? customReadyLabel,
  }) {
    final chk = obState.verificationStatus?.getCheck(checkType);
    if (chk != null && chk.isApproved) {
      return const _CardStatusInfo(
        label: 'Verified',
        color: Color(0xFF047857),
        bgColor: Color(0xFFD1FAE5),
      );
    }
    if (_uploadingChecks.contains(checkType)) {
      return const _CardStatusInfo(
        label: 'Uploading',
        color: Color(0xFF1D4ED8),
        bgColor: Color(0xFFDBEAFE),
      );
    }
    if (_failedChecks.containsKey(checkType)) {
      return _CardStatusInfo(
        label: 'Upload Failed',
        color: AppColors.danger,
        bgColor: const Color(0xFFFEE2E2),
        errorRemark: _failedChecks[checkType],
        canRetry: hasLocalFile,
      );
    }
    if (chk != null && chk.isRejected) {
      return _CardStatusInfo(
        label: 'Rejected',
        color: AppColors.danger,
        bgColor: const Color(0xFFFEE2E2),
        errorRemark: chk.effectiveRemark.isNotEmpty
            ? chk.effectiveRemark
            : 'Document was rejected. Please select a clear file and retry.',
        canRetry: hasLocalFile,
      );
    }
    final isBackendUploaded = chk != null &&
        (chk.isPendingReview ||
            chk.documents.any((d) => d.status.toUpperCase() == 'UPLOADED'));
    if (isLocallyUploaded || isBackendUploaded || _submittedChecks.contains(checkType)) {
      return const _CardStatusInfo(
        label: 'Uploaded / Submitted',
        color: Color(0xFF0F766E),
        bgColor: Color(0xFFCCFBF1),
      );
    }
    if (hasLocalFile) {
      return const _CardStatusInfo(
        label: 'Selected Locally',
        color: Color(0xFFB45309),
        bgColor: Color(0xFFFEF3C7),
      );
    }
    if (customReadyLabel != null) {
      return _CardStatusInfo(
        label: customReadyLabel,
        color: const Color(0xFF1D4ED8),
        bgColor: const Color(0xFFDBEAFE),
      );
    }
    return _CardStatusInfo(
      label: customIdleLabel ?? 'Not Selected',
      color: const Color(0xFF64748B),
      bgColor: const Color(0xFFF1F5F9),
    );
  }

  @override
  Widget build(BuildContext context) {
    final obState = ref.watch(onboardingStateProvider);
    final profile = obState.profile;
    final draft = obState.draftData;

    final categories = KycCategoryConfig.all;

    final addressSubtitle = categories[1].resolvedSubtitle(profile: profile, draft: draft);
    final refSubtitle = categories[3].resolvedSubtitle(profile: profile, draft: draft);

    final emName = profile?.emergencyContact?.name ??
        draft['emergencyName'] ??
        (draft['emergencyContact'] is Map ? (draft['emergencyContact'] as Map)['name'] : null);
    final emPhone = profile?.emergencyContact?.mobile ??
        draft['emergencyPhone'] ??
        (draft['emergencyContact'] is Map ? (draft['emergencyContact'] as Map)['mobile'] : null);
    final emRelation = draft['emergencyRelation'] ?? 'Contact';
    final hasEmergencyContact =
        (emName != null && emName.toString().trim().isNotEmpty) ||
        (emPhone != null && emPhone.toString().trim().isNotEmpty);

    final aadhaarStatus = _resolveCardStatus(
      checkType: 'IDENTITY',
      obState: obState,
      hasLocalFile: _aadhaarPdfPath != null,
      isLocallyUploaded: _isAadhaarUploaded,
    );
    final addressStatus = _resolveCardStatus(
      checkType: 'ADDRESS',
      obState: obState,
      hasLocalFile: _addressProofPath != null,
      isLocallyUploaded: _isAddressProofUploaded,
    );
    final policeStatus = _resolveCardStatus(
      checkType: 'POLICE_VERIFICATION',
      obState: obState,
      hasLocalFile: _policeCertPath != null,
      isLocallyUploaded: _isPoliceUploaded,
      customReadyLabel: _criminalConsentAccepted ? 'Declared & Agreed' : null,
    );
    final hasEmployerDetails = _employerNameController.text.trim().isNotEmpty &&
        _employerMobileController.text.trim().isNotEmpty;
    final referenceStatus = _resolveCardStatus(
      checkType: 'PREVIOUS_EMPLOYMENT',
      obState: obState,
      hasLocalFile: _referenceLetterPath != null,
      isLocallyUploaded: _isReferenceUploaded,
      customReadyLabel: _isFirstTimeWorker
          ? 'First-time worker'
          : (hasEmployerDetails ? 'Details Provided' : null),
    );
    final dlStatus = _resolveCardStatus(
      checkType: 'LICENSE',
      obState: obState,
      hasLocalFile: _drivingLicencePath != null,
      isLocallyUploaded: _isDrivingLicenceUploaded,
    );
    final skillStatus = _resolveCardStatus(
      checkType: 'SKILL_CERTIFICATE',
      obState: obState,
      hasLocalFile: _skillCertPath != null,
      isLocallyUploaded: _isSkillUploaded,
    );
    final emergencyCheck = obState.verificationStatus?.getCheck('EMERGENCY_CONTACT');
    final emergencyStatus = _resolveCardStatus(
      checkType: 'EMERGENCY_CONTACT',
      obState: obState,
      hasLocalFile: false,
      isLocallyUploaded: _submittedChecks.contains('EMERGENCY_CONTACT') ||
          (emergencyCheck?.isPendingReview ?? false),
      customReadyLabel: hasEmergencyContact ? 'Saved in Profile' : null,
    );

    final hasAadhaar = _aadhaarPdfPath != null || _isAadhaarUploaded;
    final hasAddress = _addressProofPath != null || _isAddressProofUploaded;
    final hasLicence = !_isDriver || _drivingLicencePath != null || _isDrivingLicenceUploaded;

    return OnboardingShell(
      stepId: 'kyc',
      onBack: () {
        Navigator.of(context).pushReplacementNamed(RouteNames.availability);
      },
      title: 'Documents & Verification',
      subtitle:
          'Upload required KYC documents and security declarations. Sourced directly against live SevaNest compliance checks.',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_globalError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _globalError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTheme.sans,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.danger,
                ),
              ),
            ),
          Text(
            hasAadhaar && hasAddress && hasLicence && _criminalConsentAccepted
                ? (_failedChecks.isNotEmpty
                    ? 'Some documents failed to upload. Tap Retry or Submit again.'
                    : 'All mandatory requirements selected. Tap below to upload & submit.')
                : 'Upload Aadhaar, Address Proof & confirm criminal declaration.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.sans,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          SnPrimaryButton(
            label: _failedChecks.isNotEmpty
                ? 'Retry Failed Uploads'
                : 'Submit for Verification',
            isLoading: _isSubmitting,
            enabled: !_isSubmitting && _uploadingChecks.isEmpty,
            onPressed: _submitForVerification,
          ),
        ],
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Trust & Security Notice Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.infoTint,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.security_rounded,
                    size: 20,
                    color: AppColors.navy,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your documents are encrypted and reviewed only by the authorized SevaNest compliance team.',
                      style: TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 12.5,
                        color: AppColors.textBody,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            const SnSectionLabel('Submitted Documents Checklist'),
            const SizedBox(height: 12),

            // 1. Aadhaar Identity Card (Card 1) - PDF ONLY per BUG-003
            KeyedSubtree(
              key: _aadhaarKey,
              child: _buildCategoryCard(
                icon: Icons.badge_outlined,
                title: 'Aadhaar Identity Card',
                subtitle: 'Govt. Photo Identity Document',
                isRequired: true,
                statusLabel: aadhaarStatus.label,
                statusColor: aadhaarStatus.color,
                statusBgColor: aadhaarStatus.bgColor,
                errorText: _aadhaarError ?? aadhaarStatus.errorRemark,
                onRetryUpload: aadhaarStatus.canRetry
                    ? () => _retrySingleCheck('IDENTITY')
                    : null,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    _UploadSlot(
                      label: 'Aadhaar Document (e-Aadhaar or PDF with front & back)',
                      hint: 'PDF format only (up to 10 MB)',
                      path: _aadhaarPdfPath,
                      fileName: _aadhaarPdfName,
                      fileSizeBytes: _aadhaarPdfSizeBytes,
                      isPdfOnly: true,
                      onPickPdf: _pickAadhaarPdf,
                      onRemove: () {
                        setState(() {
                          _aadhaarPdfPath = null;
                          _aadhaarPdfName = null;
                          _aadhaarPdfSizeBytes = null;
                          _isAadhaarUploaded = false;
                          _failedChecks.remove('IDENTITY');
                        });
                        _saveCurrentDraft();
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 2. Residential Address Proof (Card 2) - Mandatory per BUG-004
            KeyedSubtree(
              key: _addressKey,
              child: _buildCategoryCard(
                icon: Icons.home_outlined,
                title: 'Residential Address Proof',
                subtitle: addressSubtitle,
                isRequired: true,
                statusLabel: addressStatus.label,
                statusColor: addressStatus.color,
                statusBgColor: addressStatus.bgColor,
                errorText: _addressProofError ?? addressStatus.errorRemark,
                onRetryUpload: addressStatus.canRetry
                    ? () => _retrySingleCheck('ADDRESS')
                    : null,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    _UploadSlot(
                      label: 'Utility Bill / Rent Agreement / Address Proof',
                      hint: 'Upload PDF or clear photo (up to 10 MB)',
                      path: _addressProofPath,
                      fileName: _addressProofFileName,
                      fileSizeBytes: _addressProofSizeBytes,
                      onPickPdf: () => _pickDocumentPdf(
                        checkType: 'ADDRESS',
                        onSelected: (p, n, sz) {
                          _addressProofPath = p;
                          _addressProofFileName = n;
                          _addressProofSizeBytes = sz;
                          _addressProofError = null;
                          _isAddressProofUploaded = false;
                        },
                      ),
                      onPickCamera: () => _pickFile(
                        checkType: 'ADDRESS',
                        source: ImageSource.camera,
                        onSelected: (p, n, sz) {
                          _addressProofPath = p;
                          _addressProofFileName = n;
                          _addressProofSizeBytes = sz;
                          _addressProofError = null;
                          _isAddressProofUploaded = false;
                        },
                      ),
                      onPickGallery: () => _pickFile(
                        checkType: 'ADDRESS',
                        source: ImageSource.gallery,
                        onSelected: (p, n, sz) {
                          _addressProofPath = p;
                          _addressProofFileName = n;
                          _addressProofSizeBytes = sz;
                          _addressProofError = null;
                          _isAddressProofUploaded = false;
                        },
                      ),
                      onRemove: () {
                        setState(() {
                          _addressProofPath = null;
                          _addressProofFileName = null;
                          _addressProofSizeBytes = null;
                          _isAddressProofUploaded = false;
                          _failedChecks.remove('ADDRESS');
                        });
                        _saveCurrentDraft();
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 3. Police Clearance / Criminal Declaration (Card 3) - Mandatory per BUG-004
            KeyedSubtree(
              key: _policeKey,
              child: _buildCategoryCard(
                icon: Icons.gavel_outlined,
                title: 'Police Clearance / Criminal Declaration',
                subtitle: 'Background Verification Record',
                isRequired: true,
                statusLabel: policeStatus.label,
                statusColor: policeStatus.color,
                statusBgColor: policeStatus.bgColor,
                errorText: _policeError ?? policeStatus.errorRemark,
                onRetryUpload: policeStatus.canRetry
                    ? () => _retrySingleCheck('POLICE_VERIFICATION')
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Checkbox(
                                value: !_hasCriminalRecord,
                                onChanged: (val) {
                                  setState(() {
                                    _hasCriminalRecord = !(val ?? true);
                                    _policeError = null;
                                  });
                                  _saveCurrentDraft();
                                },
                              ),
                              const Expanded(
                                child: Text(
                                  'I declare that I have NO criminal record or pending cases.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textNavy,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_hasCriminalRecord) ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: _criminalDetailsController,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                hintText: 'Enter case details or explanation...',
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (_) => _saveCurrentDraft(),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Checkbox(
                                value: _criminalConsentAccepted,
                                onChanged: (val) {
                                  setState(() {
                                    _criminalConsentAccepted = val ?? false;
                                    _policeError = null;
                                  });
                                  _saveCurrentDraft();
                                },
                              ),
                              const Expanded(
                                child: Text(
                                  'I confirm this statement is true and consent to verification.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _UploadSlot(
                      label: 'Police Clearance Certificate (PCC) — Optional',
                      hint: 'Upload PDF or clear photo (up to 10 MB)',
                      path: _policeCertPath,
                      fileName: _policeCertFileName,
                      fileSizeBytes: _policeCertSizeBytes,
                      onPickPdf: () => _pickDocumentPdf(
                        checkType: 'POLICE_VERIFICATION',
                        onSelected: (p, n, sz) {
                          _policeCertPath = p;
                          _policeCertFileName = n;
                          _policeCertSizeBytes = sz;
                          _isPoliceUploaded = false;
                        },
                      ),
                      onPickCamera: () => _pickFile(
                        checkType: 'POLICE_VERIFICATION',
                        source: ImageSource.camera,
                        onSelected: (p, n, sz) {
                          _policeCertPath = p;
                          _policeCertFileName = n;
                          _policeCertSizeBytes = sz;
                          _isPoliceUploaded = false;
                        },
                      ),
                      onPickGallery: () => _pickFile(
                        checkType: 'POLICE_VERIFICATION',
                        source: ImageSource.gallery,
                        onSelected: (p, n, sz) {
                          _policeCertPath = p;
                          _policeCertFileName = n;
                          _policeCertSizeBytes = sz;
                          _isPoliceUploaded = false;
                        },
                      ),
                      onRemove: () {
                        setState(() {
                          _policeCertPath = null;
                          _policeCertFileName = null;
                          _policeCertSizeBytes = null;
                          _isPoliceUploaded = false;
                          _failedChecks.remove('POLICE_VERIFICATION');
                        });
                        _saveCurrentDraft();
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 4. Prior Employment Reference (Card 4) - PDF ONLY per BUG-008
            KeyedSubtree(
              key: _referenceKey,
              child: _buildCategoryCard(
                icon: Icons.work_outline_rounded,
                title: 'Prior Employment Reference',
                subtitle: refSubtitle,
                statusLabel: referenceStatus.label,
                statusColor: referenceStatus.color,
                statusBgColor: referenceStatus.bgColor,
                errorText: _referenceError ?? referenceStatus.errorRemark,
                onRetryUpload: referenceStatus.canRetry
                    ? () => _retrySingleCheck('PREVIOUS_EMPLOYMENT')
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _isFirstTimeWorker,
                            activeColor: AppColors.primary,
                            onChanged: (val) {
                              setState(() {
                                _isFirstTimeWorker = val ?? false;
                                if (_isFirstTimeWorker) {
                                  _employerNameError = null;
                                  _employerMobileError = null;
                                  _referenceError = null;
                                }
                              });
                              _saveCurrentDraft();
                            },
                          ),
                          const Expanded(
                            child: Text(
                              'I am a first-time worker / No previous employment reference',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textNavy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_isFirstTimeWorker) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Previous Employer / Supervisor Name',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _employerNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          hintText: 'e.g. Mr. Sharma or Sharma Household',
                          errorText: _employerNameError,
                          prefixIcon: const Icon(Icons.person_outline, size: 20),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onChanged: (_) {
                          if (_employerNameError != null) {
                            setState(() => _employerNameError = null);
                          }
                          _saveCurrentDraft();
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Supervisor Contact Number',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _employerMobileController,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        decoration: InputDecoration(
                          counterText: '',
                          prefixIcon: Padding(
                            padding: const EdgeInsets.only(left: 12, right: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.phone_outlined, size: 20, color: AppColors.textSecondary),
                                SizedBox(width: 8),
                                Text(
                                  '+91',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textNavy,
                                  ),
                                ),
                                SizedBox(width: 8),
                                SizedBox(
                                  height: 18,
                                  child: VerticalDivider(
                                    width: 1,
                                    thickness: 1,
                                    color: AppColors.borderLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          hintText: '9876543210',
                          errorText: _employerMobileError,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onChanged: (_) {
                          if (_employerMobileError != null) {
                            setState(() => _employerMobileError = null);
                          }
                          _saveCurrentDraft();
                        },
                      ),
                      const SizedBox(height: 14),
                      _UploadSlot(
                        label: 'Experience Certificate / Recommendation Letter (Optional)',
                        hint: 'PDF format only (up to 10 MB)',
                        path: _referenceLetterPath,
                        fileName: _referenceLetterFileName,
                        fileSizeBytes: _referenceLetterSizeBytes,
                        isPdfOnly: true,
                        onPickPdf: _pickReferencePdf,
                        onRemove: () {
                          setState(() {
                            _referenceLetterPath = null;
                            _referenceLetterFileName = null;
                            _referenceLetterSizeBytes = null;
                            _isReferenceUploaded = false;
                            _failedChecks.remove('PREVIOUS_EMPLOYMENT');
                          });
                          _saveCurrentDraft();
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 5a. Driving Licence Card (Mandatory for Driver, optional for others)
            KeyedSubtree(
              key: _drivingLicenceKey,
              child: _buildCategoryCard(
                icon: Icons.directions_car_outlined,
                title: 'Driving Licence',
                subtitle: _isDriver
                    ? 'Mandatory for Driver Role'
                    : 'Four-wheeler / Two-wheeler Licence (Optional)',
                isRequired: _isDriver,
                statusLabel: dlStatus.label,
                statusColor: dlStatus.color,
                statusBgColor: dlStatus.bgColor,
                errorText: _drivingLicenceError ?? dlStatus.errorRemark,
                onRetryUpload: dlStatus.canRetry
                    ? () => _retrySingleCheck('LICENSE')
                    : null,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    _UploadSlot(
                      label: 'Commercial or Private Driving Licence',
                      hint: 'Upload PDF or clear photo of DL (up to 10 MB)',
                      path: _drivingLicencePath,
                      fileName: _drivingLicenceFileName,
                      fileSizeBytes: _drivingLicenceSizeBytes,
                      onPickPdf: () => _pickDocumentPdf(
                        checkType: 'LICENSE',
                        onSelected: (p, n, sz) {
                          _drivingLicencePath = p;
                          _drivingLicenceFileName = n;
                          _drivingLicenceSizeBytes = sz;
                          _drivingLicenceError = null;
                          _isDrivingLicenceUploaded = false;
                        },
                      ),
                      onPickCamera: () => _pickFile(
                        checkType: 'LICENSE',
                        source: ImageSource.camera,
                        onSelected: (p, n, sz) {
                          _drivingLicencePath = p;
                          _drivingLicenceFileName = n;
                          _drivingLicenceSizeBytes = sz;
                          _drivingLicenceError = null;
                          _isDrivingLicenceUploaded = false;
                        },
                      ),
                      onPickGallery: () => _pickFile(
                        checkType: 'LICENSE',
                        source: ImageSource.gallery,
                        onSelected: (p, n, sz) {
                          _drivingLicencePath = p;
                          _drivingLicenceFileName = n;
                          _drivingLicenceSizeBytes = sz;
                          _drivingLicenceError = null;
                          _isDrivingLicenceUploaded = false;
                        },
                      ),
                      onRemove: () {
                        setState(() {
                          _drivingLicencePath = null;
                          _drivingLicenceFileName = null;
                          _drivingLicenceSizeBytes = null;
                          _isDrivingLicenceUploaded = false;
                          _failedChecks.remove('LICENSE');
                        });
                        _saveCurrentDraft();
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 5b. Skill Certificate / Diploma (Card 5) - Optional
            _buildCategoryCard(
              icon: Icons.card_membership_rounded,
              title: 'Skill Certificate / Diploma',
              subtitle: 'Professional Qualification / Trade Certificate',
              statusLabel: skillStatus.label,
              statusColor: skillStatus.color,
              statusBgColor: skillStatus.bgColor,
              errorText: skillStatus.errorRemark,
              onRetryUpload: skillStatus.canRetry
                  ? () => _retrySingleCheck('SKILL_CERTIFICATE')
                  : null,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  _UploadSlot(
                    label: 'Trade Certificate / Vocational Diploma / Training Record',
                    hint: 'Upload PDF or clear photo (up to 10 MB)',
                    path: _skillCertPath,
                    fileName: _skillCertFileName,
                    fileSizeBytes: _skillCertSizeBytes,
                    onPickPdf: () => _pickDocumentPdf(
                      checkType: 'SKILL_CERTIFICATE',
                      onSelected: (p, n, sz) {
                        _skillCertPath = p;
                        _skillCertFileName = n;
                        _skillCertSizeBytes = sz;
                        _isSkillUploaded = false;
                      },
                    ),
                    onPickCamera: () => _pickFile(
                      checkType: 'SKILL_CERTIFICATE',
                      source: ImageSource.camera,
                      onSelected: (p, n, sz) {
                        _skillCertPath = p;
                        _skillCertFileName = n;
                        _skillCertSizeBytes = sz;
                        _isSkillUploaded = false;
                      },
                    ),
                    onPickGallery: () => _pickFile(
                      checkType: 'SKILL_CERTIFICATE',
                      source: ImageSource.gallery,
                      onSelected: (p, n, sz) {
                        _skillCertPath = p;
                        _skillCertFileName = n;
                        _skillCertSizeBytes = sz;
                        _isSkillUploaded = false;
                      },
                    ),
                    onRemove: () {
                      setState(() {
                        _skillCertPath = null;
                        _skillCertFileName = null;
                        _skillCertSizeBytes = null;
                        _isSkillUploaded = false;
                        _failedChecks.remove('SKILL_CERTIFICATE');
                      });
                      _saveCurrentDraft();
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 6. Emergency Contact Verification (Card 6)
            _buildCategoryCard(
              icon: Icons.contact_phone_outlined,
              title: 'Emergency Contact Verification',
              subtitle: 'Primary Emergency Reference',
              statusLabel: emergencyStatus.label,
              statusColor: emergencyStatus.color,
              statusBgColor: emergencyStatus.bgColor,
              errorText: emergencyStatus.errorRemark,
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded,
                          size: 20, color: Color(0xFF1D4ED8)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              emName != null && emName.toString().isNotEmpty
                                  ? '$emName ($emRelation)'
                                  : 'Contact provided in Step 5',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textNavy,
                              ),
                            ),
                            if (emPhone != null && emPhone.toString().isNotEmpty)
                              Text(
                                emPhone.toString(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            const Text(
                              'Verified from emergency contact details provided in registration.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String statusLabel,
    required Color statusColor,
    required Color statusBgColor,
    bool isRequired = false,
    String? errorText,
    VoidCallback? onRetryUpload,
    Widget? child,
  }) {
    final hasError = errorText != null && errorText.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasError ? AppColors.danger : AppColors.borderLight,
          width: hasError ? 1.5 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: statusColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textNavy,
                                ),
                                softWrap: true,
                              ),
                              if (isRequired) ...[
                                const SizedBox(width: 4),
                                const Text(
                                  '*',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: statusBgColor,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: Text(
                              statusLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasError)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded,
                      size: 15, color: AppColors.danger),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      errorText,
                      style: const TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                  if (onRetryUpload != null) ...[
                    const SizedBox(width: 8),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 30),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        foregroundColor: AppColors.primary,
                      ),
                      onPressed: onRetryUpload,
                      icon: const Icon(Icons.refresh_rounded, size: 14),
                      label: const Text(
                        'Retry',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ?child,
        ],
      ),
    );
  }
}

class _CardStatusInfo {
  const _CardStatusInfo({
    required this.label,
    required this.color,
    required this.bgColor,
    this.errorRemark,
    this.canRetry = false,
  });

  final String label;
  final Color color;
  final Color bgColor;
  final String? errorRemark;
  final bool canRetry;
}

class _UploadSlot extends StatelessWidget {
  const _UploadSlot({
    required this.label,
    required this.path,
    this.fileName,
    this.fileSizeBytes,
    this.hint,
    this.onPickCamera,
    this.onPickGallery,
    this.onPickPdf,
    required this.onRemove,
    this.isPdfOnly = false,
  });

  final String label;
  final String? path;
  final String? fileName;
  final int? fileSizeBytes;
  final String? hint;
  final VoidCallback? onPickCamera;
  final VoidCallback? onPickGallery;
  final VoidCallback? onPickPdf;
  final VoidCallback onRemove;
  final bool isPdfOnly;

  @override
  Widget build(BuildContext context) {
    final hasFile = path != null && path!.isNotEmpty;

    if (hasFile) {
      final file = File(path!);
      final isPdf = path!.toLowerCase().endsWith('.pdf') || isPdfOnly;
      final isImage = path!.toLowerCase().endsWith('.png') ||
          path!.toLowerCase().endsWith('.jpg') ||
          path!.toLowerCase().endsWith('.jpeg');

      String sizeStr = '';
      if (fileSizeBytes != null) {
        final mb = fileSizeBytes! / (1024 * 1024);
        sizeStr = '${mb.toStringAsFixed(1)} MB';
      } else if (file.existsSync()) {
        final mb = file.lengthSync() / (1024 * 1024);
        sizeStr = '${mb.toStringAsFixed(1)} MB';
      }

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: isPdf
                  ? Container(
                      width: 42,
                      height: 42,
                      color: const Color(0xFFFFEBEE),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: Color(0xFFDC2626),
                        size: 24,
                      ),
                    )
                  : (isImage && file.existsSync()
                      ? Image.file(
                          file,
                          width: 42,
                          height: 42,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 42,
                            height: 42,
                            color: AppColors.infoTint,
                            child: const Icon(
                              Icons.image_outlined,
                              color: AppColors.navy,
                              size: 24,
                            ),
                          ),
                        )
                      : Container(
                          width: 42,
                          height: 42,
                          color: AppColors.infoTint,
                          child: const Icon(
                            Icons.description_outlined,
                            color: AppColors.navy,
                            size: 24,
                          ),
                        )),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName ?? DocumentValidationUtils.safeFileName(path!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textNavy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sizeStr.isNotEmpty ? '$sizeStr • $label' : label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: const EdgeInsets.all(6),
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              tooltip: 'Replace',
              onPressed: isPdfOnly ? onPickPdf : (onPickGallery ?? onPickPdf),
            ),
            IconButton(
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: const EdgeInsets.all(6),
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: AppColors.danger,
              ),
              tooltip: 'Remove',
              onPressed: onRemove,
            ),
          ],
        ),
      );
    }

    Widget buildButton({
      required VoidCallback onPressed,
      required IconData icon,
      required String labelText,
    }) {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          side: const BorderSide(color: AppColors.borderLight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          visualDensity: VisualDensity.compact,
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.navy),
            const SizedBox(width: 6),
            Text(
              labelText,
              style: const TextStyle(
                fontFamily: AppTheme.sans,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textNavy,
              ),
              softWrap: false,
              maxLines: 1,
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textNavy,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(
              hint!,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 10),
          if (isPdfOnly) ...[
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
                side: const BorderSide(color: AppColors.primary),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(
                Icons.picture_as_pdf_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              label: const Text(
                'Choose PDF',
                style: TextStyle(
                  fontFamily: AppTheme.sans,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
                softWrap: false,
                maxLines: 1,
              ),
              onPressed: onPickPdf,
            ),
          ] else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onPickPdf != null)
                  buildButton(
                    onPressed: onPickPdf!,
                    icon: Icons.picture_as_pdf_outlined,
                    labelText: 'PDF',
                  ),
                if (onPickGallery != null)
                  buildButton(
                    onPressed: onPickGallery!,
                    icon: Icons.photo_library_outlined,
                    labelText: 'Gallery',
                  ),
                if (onPickCamera != null)
                  buildButton(
                    onPressed: onPickCamera!,
                    icon: Icons.camera_alt_outlined,
                    labelText: 'Camera',
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
