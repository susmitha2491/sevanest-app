import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/utils/document_validation_utils.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

class OnboardingStep2KycScreen extends ConsumerStatefulWidget {
  const OnboardingStep2KycScreen({
    super.key,
    required this.onNext,
    this.onBack,
  });

  final VoidCallback onNext;
  final VoidCallback? onBack;

  @override
  ConsumerState<OnboardingStep2KycScreen> createState() =>
      _OnboardingStep2KycScreenState();
}

class _OnboardingStep2KycScreenState
    extends ConsumerState<OnboardingStep2KycScreen> {
  final ImagePicker _picker = ImagePicker();

  // 1. Identity Proof (Aadhaar / Gov ID)
  String _aadhaarStatus = 'Pending upload';
  bool _isAadhaarUploaded = false;
  String? _aadhaarFileName;
  String? _aadhaarFilePath;
  String? _aadhaarDocId;
  String? _aadhaarError;

  // 2. Residential Address Proof
  String _addressProofStatus = 'Pending upload';
  bool _isAddressProofUploaded = false;
  String? _addressProofFileName;
  String? _addressProofFilePath;
  String? _addressProofDocId;

  // 3. Criminal Self-Declaration & Police Clearance
  bool _criminalDeclarationConfirmed = false;
  String? _criminalDeclarationError;
  String _policeStatus = 'Pending upload';
  bool _isPoliceUploaded = false;
  String? _policeFileName;
  String? _policeFilePath;
  String? _policeDocId;

  // 4. Skill Certificate / Trade License
  String _skillStatus = 'Optional upload';
  bool _isSkillUploaded = false;
  String? _skillFileName;
  String? _skillFilePath;
  String? _skillDocId;

  @override
  void initState() {
    super.initState();
    _restoreKycState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(onboardingStateProvider).profile == null) {
        ref
            .read(onboardingRepositoryProvider)
            .createProfile(name: 'Worker')
            .catchError((_) {});
      }
    });
  }

  bool _backendHasUploadedDoc(String checkType) {
    final state = ref.read(onboardingStateProvider);
    final chk = state.verificationStatus?.getCheck(checkType);
    if (chk == null) return false;
    if (chk.documents.any((d) => d.status.toUpperCase() == 'UPLOADED')) {
      return true;
    }
    final st = chk.status.toUpperCase();
    if (st == 'APPROVED' || st == 'SUBMITTED' || st == 'IN_REVIEW') return true;
    return false;
  }

  void _restoreKycState() {
    final state = ref.read(onboardingStateProvider);
    final draft = state.draftData;

    final idDoc = state.getDocument('IDENTITY');
    final addrDoc = state.getDocument('ADDRESS');
    final polDoc = state.getDocument('POLICE_VERIFICATION');
    final sklDoc = state.getDocument('SKILL_CERTIFICATE');

    // 1. Restore Aadhaar / Identity
    final aadhaarUploaded = (draft['isAadhaarUploaded'] as bool?) ?? false;
    final aadhaarStatus =
        (draft['aadhaarStatus'] as String?) ??
        (aadhaarUploaded ? 'Uploaded & Confirmed' : 'Pending upload');
    final aadhaarFileName = draft['aadhaarFileName'] as String?;
    final aadhaarFilePath = draft['aadhaarFilePath'] as String?;
    final aadhaarDocId = draft['aadhaarDocId'] as String?;

    final verifiedAadhaar = idDoc?.isUploaded == true ||
        _backendHasUploadedDoc('IDENTITY') ||
        aadhaarUploaded;
    _isAadhaarUploaded = verifiedAadhaar;
    _aadhaarStatus = _isAadhaarUploaded
        ? (idDoc?.status == 'PENDING_SUBMIT'
            ? 'Selected & Ready'
            : (aadhaarStatus.contains('failed')
                ? 'Uploaded & Confirmed'
                : aadhaarStatus))
        : 'Pending upload';
    _aadhaarFileName = idDoc?.fileName ?? aadhaarFileName;
    _aadhaarFilePath = idDoc?.localFilePath ?? aadhaarFilePath;
    _aadhaarDocId = idDoc?.documentId ?? aadhaarDocId;

    // 2. Restore Address Proof
    final addressUploaded = (draft['isAddressProofUploaded'] as bool?) ?? false;
    final addressStatus =
        (draft['addressProofStatus'] as String?) ??
        (addressUploaded ? 'Uploaded & Confirmed' : 'Pending upload');
    final addressFileName = draft['addressProofFileName'] as String?;
    final addressFilePath = draft['addressProofFilePath'] as String?;
    final addressDocId = draft['addressProofDocId'] as String?;

    final verifiedAddress = addrDoc?.isUploaded == true ||
        _backendHasUploadedDoc('ADDRESS') ||
        addressUploaded;
    _isAddressProofUploaded = verifiedAddress;
    _addressProofStatus = _isAddressProofUploaded
        ? (addrDoc?.status == 'PENDING_SUBMIT'
            ? 'Selected & Ready'
            : (addressStatus.contains('failed')
                ? 'Uploaded & Confirmed'
                : addressStatus))
        : 'Pending upload';
    _addressProofFileName = addrDoc?.fileName ?? addressFileName;
    _addressProofFilePath = addrDoc?.localFilePath ?? addressFilePath;
    _addressProofDocId = addrDoc?.documentId ?? addressDocId;

    // 3. Restore Criminal Self-Declaration & Police Verification
    _criminalDeclarationConfirmed =
        (draft['criminalSelfDeclarationConfirmed'] as bool?) ?? false;
    final policeUploaded = (draft['isPoliceUploaded'] as bool?) ?? false;
    final policeStatus =
        (draft['policeStatus'] as String?) ??
        (policeUploaded ? 'Uploaded & Confirmed' : 'Pending upload');
    final policeFileName = draft['policeFileName'] as String?;
    final policeFilePath = draft['policeFilePath'] as String?;
    final policeDocId = draft['policeDocId'] as String?;

    final verifiedPolice = polDoc?.isUploaded == true ||
        _backendHasUploadedDoc('POLICE_VERIFICATION') ||
        policeUploaded;
    _isPoliceUploaded = verifiedPolice;
    _policeStatus = _isPoliceUploaded
        ? (polDoc?.status == 'PENDING_SUBMIT'
            ? 'Selected & Ready'
            : (policeStatus.contains('failed')
                ? 'Uploaded & Confirmed'
                : policeStatus))
        : 'Pending upload';
    _policeFileName = polDoc?.fileName ?? policeFileName;
    _policeFilePath = polDoc?.localFilePath ?? policeFilePath;
    _policeDocId = polDoc?.documentId ?? policeDocId;

    // 4. Restore Skill Certificate / License
    final skillUploaded = (draft['isSkillUploaded'] as bool?) ?? false;
    final skillStatus =
        (draft['skillStatus'] as String?) ??
        (skillUploaded ? 'Uploaded & Confirmed' : 'Optional upload');
    final skillFileName = draft['skillFileName'] as String?;
    final skillFilePath = draft['skillFilePath'] as String?;
    final skillDocId = draft['skillDocId'] as String?;

    final verifiedSkill = sklDoc?.isUploaded == true ||
        _backendHasUploadedDoc('SKILL_CERTIFICATE') ||
        skillUploaded;
    _isSkillUploaded = verifiedSkill;
    _skillStatus = _isSkillUploaded
        ? (sklDoc?.status == 'PENDING_SUBMIT'
            ? 'Selected & Ready'
            : (skillStatus.contains('failed')
                ? 'Uploaded & Confirmed'
                : skillStatus))
        : 'Optional upload';
    _skillFileName = sklDoc?.fileName ?? skillFileName;
    _skillFilePath = sklDoc?.localFilePath ?? skillFilePath;
    _skillDocId = sklDoc?.documentId ?? skillDocId;
  }

  Future<void> _pickAndUploadDoc(String checkType) async {
    try {
      String filePath;
      String fileName;
      List<int> bytes;

      if (checkType == 'IDENTITY') {
        final result = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
        );
        if (result == null || !mounted) return;

        List<int> fileBytes;
        try {
          fileBytes = await result.readAsBytes();
        } catch (e) {
          if (!mounted) return;
          setState(() {
            _aadhaarError = DocumentValidationUtils.fileReadErrorMessage;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(DocumentValidationUtils.fileReadErrorMessage),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }

        if (!mounted) return;

        final validation = DocumentValidationUtils.validateAadhaarPdf(
          fileName: result.name,
          bytes: fileBytes,
          maxBytes: DocumentValidationUtils.maxFileSize5Mb,
        );

        if (!validation.isValid) {
          setState(() {
            _aadhaarError = validation.errorMessage;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(validation.errorMessage!),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }

        filePath = result.path ?? '';
        fileName = result.name;
        bytes = fileBytes;
      } else {
        final file = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 85,
        );
        if (file == null || !mounted) return;
        filePath = file.path;
        fileName = file.name;
        bytes = await file.readAsBytes();
      }

      if (bytes.length > 5 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'File size exceeds 5MB limit. Please choose a smaller photo or document.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      final ext = fileName.toLowerCase();
      final contentType = ext.endsWith('.pdf')
          ? 'application/pdf'
          : (ext.endsWith('.png') ? 'image/png' : 'image/jpeg');

      setState(() {
        if (checkType == 'IDENTITY') {
          _aadhaarStatus = 'Uploading...';
          _aadhaarFileName = fileName;
          _aadhaarFilePath = filePath;
        } else if (checkType == 'ADDRESS') {
          _addressProofStatus = 'Uploading...';
          _addressProofFileName = fileName;
          _addressProofFilePath = filePath;
        } else if (checkType == 'POLICE_VERIFICATION') {
          _policeStatus = 'Uploading...';
          _policeFileName = fileName;
          _policeFilePath = filePath;
        } else if (checkType == 'SKILL_CERTIFICATE') {
          _skillStatus = 'Uploading...';
          _skillFileName = fileName;
          _skillFilePath = filePath;
        }
      });

      final repo = ref.read(onboardingRepositoryProvider);
      String? docId;
      bool isDeferred = false;

      try {
        final instruction = await repo.requestDocumentUpload(
          checkType: checkType,
          contentType: contentType,
          sizeBytes: bytes.length,
        );
        docId = instruction.documentId;

        await repo.uploadDocumentFile(
          uploadUrl: instruction.uploadUrl,
          httpMethod: instruction.httpMethod,
          fileBytes: bytes,
          contentType: instruction.contentType,
        );
        await repo.confirmDocumentUpload(instruction.documentId);
      } catch (uploadErr) {
        final errText = uploadErr.toString().toLowerCase();
        final isProfileSubmitPrecondition =
            errText.contains('submit your profile') ||
            errText.contains('starting verification') ||
            (uploadErr is Failure &&
                uploadErr.message.toLowerCase().contains(
                  'submit your profile',
                ));

        if (!isProfileSubmitPrecondition) {
          rethrow;
        }

        isDeferred = true;
        debugPrint(
          '[KYC] Document $checkType saved in draft. Backend requires profile submission first, will upload upon final submit: $uploadErr',
        );
      }

      final statusText = isDeferred
          ? 'Selected & Ready'
          : 'Uploaded & Confirmed';

      setState(() {
        if (checkType == 'IDENTITY') {
          _aadhaarStatus = statusText;
          _isAadhaarUploaded = true;
          _aadhaarDocId = docId;
          _aadhaarError = null;
        } else if (checkType == 'ADDRESS') {
          _addressProofStatus = statusText;
          _isAddressProofUploaded = true;
          _addressProofDocId = docId;
        } else if (checkType == 'POLICE_VERIFICATION') {
          _policeStatus = statusText;
          _isPoliceUploaded = true;
          _policeDocId = docId;
        } else if (checkType == 'SKILL_CERTIFICATE') {
          _skillStatus = statusText;
          _isSkillUploaded = true;
          _skillDocId = docId;
        }
      });

      if (isDeferred && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Document selected and saved. It will be verified when you complete onboarding.',
            ),
            backgroundColor: AppColors.primaryDark,
            duration: Duration(seconds: 3),
          ),
        );
      }

      // Record independently in unified state without wiping other documents
      await ref.read(onboardingStateProvider.notifier).recordDocumentUpload(
        checkType: checkType,
        documentId: docId ?? 'draft_${DateTime.now().millisecondsSinceEpoch}',
        localFilePath: filePath,
        fileName: fileName,
        fileSizeBytes: bytes.length,
        contentType: contentType,
        status: isDeferred ? 'PENDING_SUBMIT' : 'UPLOADED',
        isUploaded: true,
        isDeferred: isDeferred,
      );
    } catch (e) {
      setState(() {
        if (checkType == 'IDENTITY') {
          _aadhaarStatus = 'Upload failed. Tap to retry';
          _isAadhaarUploaded = false;
        } else if (checkType == 'ADDRESS') {
          _addressProofStatus = 'Upload failed. Tap to retry';
          _isAddressProofUploaded = false;
        } else if (checkType == 'POLICE_VERIFICATION') {
          _policeStatus = 'Upload failed. Tap to retry';
          _isPoliceUploaded = false;
        } else if (checkType == 'SKILL_CERTIFICATE') {
          _skillStatus = 'Upload failed. Tap to retry';
          _isSkillUploaded = false;
        }
      });
      if (mounted) {
        final errorMsg = e is Failure ? e.message : e.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload document: $errorMsg'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleContinue() async {
    bool hasError = false;

    if (!_isAadhaarUploaded) {
      setState(() {
        _aadhaarError =
            'Please upload at least your Identity (Aadhaar / Gov ID) document to continue.';
      });
      hasError = true;
    } else if (_aadhaarFileName != null &&
        !DocumentValidationUtils.isPdf(_aadhaarFileName)) {
      setState(() {
        _aadhaarError = DocumentValidationUtils.invalidPdfFormatMessage;
      });
      hasError = true;
    }

    if (!_criminalDeclarationConfirmed) {
      setState(() {
        _criminalDeclarationError =
            'Please check the box to confirm your Criminal Record Self-Declaration.';
      });
      hasError = true;
    }

    if (hasError) return;

    if (_criminalDeclarationConfirmed) {
      try {
        await ref
            .read(onboardingRepositoryProvider)
            .setCriminalDeclaration(hasCriminalRecord: false, accepted: true);
      } catch (e) {
        debugPrint('[KYC] Notice on criminal declaration backend sync: $e');
      }
    }

    ref.read(onboardingStateProvider.notifier).saveStepDraft({
      'kycCompleted': true,
      'isAadhaarUploaded': _isAadhaarUploaded,
      'aadhaarStatus': _aadhaarStatus,
      if (_aadhaarFileName != null) 'aadhaarFileName': _aadhaarFileName,
      if (_aadhaarFilePath != null) 'aadhaarFilePath': _aadhaarFilePath,
      if (_aadhaarDocId != null) 'aadhaarDocId': _aadhaarDocId,
      'isAddressProofUploaded': _isAddressProofUploaded,
      'addressProofStatus': _addressProofStatus,
      if (_addressProofFileName != null)
        'addressProofFileName': _addressProofFileName,
      if (_addressProofFilePath != null)
        'addressProofFilePath': _addressProofFilePath,
      if (_addressProofDocId != null) 'addressProofDocId': _addressProofDocId,
      'criminalSelfDeclarationConfirmed': _criminalDeclarationConfirmed,
      'isPoliceUploaded': _isPoliceUploaded,
      'policeStatus': _policeStatus,
      if (_policeFileName != null) 'policeFileName': _policeFileName,
      if (_policeFilePath != null) 'policeFilePath': _policeFilePath,
      if (_policeDocId != null) 'policeDocId': _policeDocId,
      'isSkillUploaded': _isSkillUploaded,
      'skillStatus': _skillStatus,
      if (_skillFileName != null) 'skillFileName': _skillFileName,
      if (_skillFilePath != null) 'skillFilePath': _skillFilePath,
      if (_skillDocId != null) 'skillDocId': _skillDocId,
    }, nextStep: 3);

    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final obState = ref.watch(onboardingStateProvider);
    final idDoc = obState.getDocument('IDENTITY');
    final addrDoc = obState.getDocument('ADDRESS');
    final polDoc = obState.getDocument('POLICE_VERIFICATION');
    final sklDoc = obState.getDocument('SKILL_CERTIFICATE');

    final bool isAadhaarDone = idDoc?.isUploaded == true ||
        _backendHasUploadedDoc('IDENTITY') ||
        _isAadhaarUploaded;
    final bool isAddressDone = addrDoc?.isUploaded == true ||
        _backendHasUploadedDoc('ADDRESS') ||
        _isAddressProofUploaded;
    final bool isPoliceDone = polDoc?.isUploaded == true ||
        _backendHasUploadedDoc('POLICE_VERIFICATION') ||
        _isPoliceUploaded;
    final bool isSkillDone = sklDoc?.isUploaded == true ||
        _backendHasUploadedDoc('SKILL_CERTIFICATE') ||
        _isSkillUploaded;

    final String currentAadhaarStatus = isAadhaarDone
        ? (idDoc?.status == 'PENDING_SUBMIT'
            ? 'Selected & Ready'
            : (_aadhaarStatus.contains('failed')
                ? _aadhaarStatus
                : 'Uploaded & Confirmed'))
        : _aadhaarStatus;
    final String currentAddressStatus = isAddressDone
        ? (addrDoc?.status == 'PENDING_SUBMIT'
            ? 'Selected & Ready'
            : (_addressProofStatus.contains('failed')
                ? _addressProofStatus
                : 'Uploaded & Confirmed'))
        : _addressProofStatus;
    final String currentPoliceStatus = isPoliceDone
        ? (polDoc?.status == 'PENDING_SUBMIT'
            ? 'Selected & Ready'
            : (_policeStatus.contains('failed')
                ? _policeStatus
                : 'Uploaded & Confirmed'))
        : _policeStatus;
    final String currentSkillStatus = isSkillDone
        ? (sklDoc?.status == 'PENDING_SUBMIT'
            ? 'Selected & Ready'
            : (_skillStatus.contains('failed')
                ? _skillStatus
                : 'Uploaded & Confirmed'))
        : _skillStatus;

    final String? resolvedAadhaarFileName = idDoc?.fileName ?? _aadhaarFileName;
    final String? resolvedAddressFileName =
        addrDoc?.fileName ?? _addressProofFileName;
    final String? resolvedPoliceFileName =
        polDoc?.fileName ?? _policeFileName;
    final String? resolvedSkillFileName = sklDoc?.fileName ?? _skillFileName;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveLayout.horizontalPadding(context),
        vertical: 12.0,
      ),
      child: ResponsiveContentContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Step Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 12,
                          color: AppColors.primaryDark,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'STEP 2 OF 6 • KYC',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const Text(
                '33% Done',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(9999),
            child: const LinearProgressIndicator(
              value: 2 / 6,
              minHeight: 6,
              backgroundColor: AppColors.primarySurface,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 24),

          // Title & Description
          const Text(
            'Verify your identity',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textHeadline,
              letterSpacing: -0.55,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Upload the documents requested to complete your verification review.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textBody,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),

          // Encrypted & Confidential Reassurance Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primaryBgTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.lock_rounded,
                  size: 24,
                  color: AppColors.primaryDark,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Encrypted & Confidential',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textHeadline,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Your government documents are stored with bank-grade security and only used for identity verification.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textBody,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Document Tile 1: Aadhaar / Identity Proof
          _DocumentUploadCard(
            title: 'Identity Proof (Aadhaar / Gov ID)',
            subtitle: 'Front and back or e-Aadhaar PDF *',
            status: currentAadhaarStatus,
            isUploaded: isAadhaarDone,
            fileName: resolvedAadhaarFileName,
            isRequired: true,
            onTap: () => _pickAndUploadDoc('IDENTITY'),
          ),
          if (_aadhaarError != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.error.withAlpha(80)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _aadhaarError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),

          // Document Tile 2: Residential Address Proof
          _DocumentUploadCard(
            title: 'Residential Address Proof',
            subtitle: 'Electricity bill, Water bill, or Rental Agreement *',
            status: currentAddressStatus,
            isUploaded: isAddressDone,
            fileName: resolvedAddressFileName,
            isRequired: true,
            onTap: () => _pickAndUploadDoc('ADDRESS'),
          ),
          const SizedBox(height: 16),

          // Section 3: Criminal Record Self-Declaration & Police Verification
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _criminalDeclarationConfirmed
                    ? AppColors.primary
                    : AppColors.borderLight,
                width: _criminalDeclarationConfirmed ? 1.5 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  key: const Key('criminalDeclarationCheckbox'),
                  value: _criminalDeclarationConfirmed,
                  activeColor: AppColors.primary,
                  onChanged: (val) {
                    setState(() {
                      _criminalDeclarationConfirmed = val ?? false;
                      if (_criminalDeclarationConfirmed) {
                        _criminalDeclarationError = null;
                      }
                    });
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Flexible(
                            child: Text(
                              'Criminal Record Self-Declaration',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textHeadline,
                              ),
                            ),
                          ),
                          SizedBox(width: 4),
                          Text(
                            '*',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'I declare that I have no criminal record, active FIR, or pending criminal court cases against me.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textBody,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_criminalDeclarationError != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.error.withAlpha(80)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _criminalDeclarationError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          _DocumentUploadCard(
            title: 'Police Clearance Certificate (PCC) / Declaration',
            subtitle: 'Upload official PCC or background clearance document',
            status: currentPoliceStatus,
            isUploaded: isPoliceDone,
            fileName: resolvedPoliceFileName,
            onTap: () => _pickAndUploadDoc('POLICE_VERIFICATION'),
          ),
          const SizedBox(height: 16),

          // Document Tile 4: Skill Certificate / License
          _DocumentUploadCard(
            title: 'Skill Certificate / License (Optional)',
            subtitle:
                'Vocational training, trade license, or culinary certificate',
            status: currentSkillStatus,
            isUploaded: isSkillDone,
            fileName: resolvedSkillFileName,
            onTap: () => _pickAndUploadDoc('SKILL_CERTIFICATE'),
          ),
          const SizedBox(height: 32),

          // Navigation Buttons (Back & Next)
          Row(
            children: [
              if (widget.onBack != null) ...[
                Expanded(
                  flex: 1,
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: widget.onBack,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textNavy,
                        side: const BorderSide(color: AppColors.borderLight),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.arrow_back_rounded, size: 16),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Back',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _handleContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            'Next',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        ),
      ),
    );
  }
}

class _DocumentUploadCard extends StatelessWidget {
  const _DocumentUploadCard({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.isUploaded,
    this.fileName,
    required this.onTap,
    this.isRequired = false,
  });

  final String title;
  final String subtitle;
  final String status;
  final bool isUploaded;
  final String? fileName;
  final VoidCallback onTap;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isUploaded ? AppColors.success : AppColors.borderLight,
          width: isUploaded ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textHeadline,
                            ),
                          ),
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
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isUploaded
                        ? AppColors.successLight
                        : AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    status,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isUploaded ? AppColors.success : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (isUploaded && fileName != null && fileName!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.insert_drive_file_outlined,
                    size: 15,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      fileName!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textNavy,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: AppColors.success,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onTap,
              icon: Icon(
                isUploaded ? Icons.refresh_rounded : Icons.upload_file_rounded,
                size: 16,
              ),
              label: Text(isUploaded ? 'Replace Document' : 'Upload Document'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
