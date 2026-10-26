import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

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

  void _restoreKycState() {
    final state = ref.read(onboardingStateProvider);
    final draft = state.draftData;

    // 1. Restore Aadhaar / Identity
    final aadhaarUploaded = (draft['isAadhaarUploaded'] as bool?) ?? false;
    final aadhaarStatus =
        (draft['aadhaarStatus'] as String?) ??
        (aadhaarUploaded ? 'Uploaded & Confirmed' : 'Pending upload');
    final aadhaarFileName = draft['aadhaarFileName'] as String?;
    final aadhaarFilePath = draft['aadhaarFilePath'] as String?;
    final aadhaarDocId = draft['aadhaarDocId'] as String?;

    bool verifiedAadhaarFromBackend = false;
    if (state.verificationStatus?.checks != null) {
      for (final check in state.verificationStatus!.checks) {
        final type = check.checkType.toUpperCase();
        final st = check.status.toUpperCase();
        if (type == 'IDENTITY' && (st != 'NOT_SUBMITTED' && st != 'REJECTED')) {
          verifiedAadhaarFromBackend = true;
          break;
        }
      }
    }

    _isAadhaarUploaded = aadhaarUploaded || verifiedAadhaarFromBackend;
    _aadhaarStatus = _isAadhaarUploaded ? aadhaarStatus : 'Pending upload';
    _aadhaarFileName = aadhaarFileName;
    _aadhaarFilePath = aadhaarFilePath;
    _aadhaarDocId = aadhaarDocId;

    // 2. Restore Address Proof
    final addressUploaded = (draft['isAddressProofUploaded'] as bool?) ?? false;
    final addressStatus =
        (draft['addressProofStatus'] as String?) ??
        (addressUploaded ? 'Uploaded & Confirmed' : 'Pending upload');
    final addressFileName = draft['addressProofFileName'] as String?;
    final addressFilePath = draft['addressProofFilePath'] as String?;
    final addressDocId = draft['addressProofDocId'] as String?;

    bool verifiedAddressFromBackend = false;
    if (state.verificationStatus?.checks != null) {
      for (final check in state.verificationStatus!.checks) {
        final type = check.checkType.toUpperCase();
        final st = check.status.toUpperCase();
        if (type == 'ADDRESS' && (st != 'NOT_SUBMITTED' && st != 'REJECTED')) {
          verifiedAddressFromBackend = true;
          break;
        }
      }
    }

    _isAddressProofUploaded = addressUploaded || verifiedAddressFromBackend;
    _addressProofStatus = _isAddressProofUploaded
        ? addressStatus
        : 'Pending upload';
    _addressProofFileName = addressFileName;
    _addressProofFilePath = addressFilePath;
    _addressProofDocId = addressDocId;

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

    bool verifiedPoliceFromBackend = false;
    if (state.verificationStatus?.checks != null) {
      for (final check in state.verificationStatus!.checks) {
        final type = check.checkType.toUpperCase();
        final st = check.status.toUpperCase();
        if (type == 'POLICE_VERIFICATION' &&
            (st != 'NOT_SUBMITTED' && st != 'REJECTED')) {
          verifiedPoliceFromBackend = true;
          break;
        }
      }
    }

    _isPoliceUploaded = policeUploaded || verifiedPoliceFromBackend;
    _policeStatus = _isPoliceUploaded ? policeStatus : 'Pending upload';
    _policeFileName = policeFileName;
    _policeFilePath = policeFilePath;
    _policeDocId = policeDocId;

    // 4. Restore Skill Certificate / License
    final skillUploaded = (draft['isSkillUploaded'] as bool?) ?? false;
    final skillStatus =
        (draft['skillStatus'] as String?) ??
        (skillUploaded ? 'Uploaded & Confirmed' : 'Optional upload');
    final skillFileName = draft['skillFileName'] as String?;
    final skillFilePath = draft['skillFilePath'] as String?;
    final skillDocId = draft['skillDocId'] as String?;

    bool verifiedSkillFromBackend = false;
    if (state.verificationStatus?.checks != null) {
      for (final check in state.verificationStatus!.checks) {
        final type = check.checkType.toUpperCase();
        final st = check.status.toUpperCase();
        if (type == 'SKILL_CERTIFICATE' &&
            (st != 'NOT_SUBMITTED' && st != 'REJECTED')) {
          verifiedSkillFromBackend = true;
          break;
        }
      }
    }

    _isSkillUploaded = skillUploaded || verifiedSkillFromBackend;
    _skillStatus = _isSkillUploaded ? skillStatus : 'Optional upload';
    _skillFileName = skillFileName;
    _skillFilePath = skillFilePath;
    _skillDocId = skillDocId;
  }

  Future<void> _pickAndUploadDoc(String checkType) async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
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

      final ext = file.name.toLowerCase();
      final contentType = ext.endsWith('.pdf')
          ? 'application/pdf'
          : (ext.endsWith('.png') ? 'image/png' : 'image/jpeg');

      setState(() {
        if (checkType == 'IDENTITY') {
          _aadhaarStatus = 'Uploading...';
          _aadhaarFileName = file.name;
          _aadhaarFilePath = file.path;
        } else if (checkType == 'ADDRESS') {
          _addressProofStatus = 'Uploading...';
          _addressProofFileName = file.name;
          _addressProofFilePath = file.path;
        } else if (checkType == 'POLICE_VERIFICATION') {
          _policeStatus = 'Uploading...';
          _policeFileName = file.name;
          _policeFilePath = file.path;
        } else if (checkType == 'SKILL_CERTIFICATE') {
          _skillStatus = 'Uploading...';
          _skillFileName = file.name;
          _skillFilePath = file.path;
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

      await ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'isAadhaarUploaded': _isAadhaarUploaded,
        'aadhaarStatus': _aadhaarStatus,
        'aadhaarFileName': _aadhaarFileName,
        'aadhaarFilePath': _aadhaarFilePath,
        if (_aadhaarDocId != null) 'aadhaarDocId': _aadhaarDocId,
        'isAddressProofUploaded': _isAddressProofUploaded,
        'addressProofStatus': _addressProofStatus,
        'addressProofFileName': _addressProofFileName,
        'addressProofFilePath': _addressProofFilePath,
        if (_addressProofDocId != null) 'addressProofDocId': _addressProofDocId,
        'criminalSelfDeclarationConfirmed': _criminalDeclarationConfirmed,
        'isPoliceUploaded': _isPoliceUploaded,
        'policeStatus': _policeStatus,
        'policeFileName': _policeFileName,
        'policeFilePath': _policeFilePath,
        if (_policeDocId != null) 'policeDocId': _policeDocId,
        'isSkillUploaded': _isSkillUploaded,
        'skillStatus': _skillStatus,
        'skillFileName': _skillFileName,
        'skillFilePath': _skillFilePath,
        if (_skillDocId != null) 'skillDocId': _skillDocId,
      });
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
      'aadhaarFileName': _aadhaarFileName,
      'aadhaarFilePath': _aadhaarFilePath,
      if (_aadhaarDocId != null) 'aadhaarDocId': _aadhaarDocId,
      'isAddressProofUploaded': _isAddressProofUploaded,
      'addressProofStatus': _addressProofStatus,
      'addressProofFileName': _addressProofFileName,
      'addressProofFilePath': _addressProofFilePath,
      if (_addressProofDocId != null) 'addressProofDocId': _addressProofDocId,
      'criminalSelfDeclarationConfirmed': _criminalDeclarationConfirmed,
      'isPoliceUploaded': _isPoliceUploaded,
      'policeStatus': _policeStatus,
      'policeFileName': _policeFileName,
      'policeFilePath': _policeFilePath,
      if (_policeDocId != null) 'policeDocId': _policeDocId,
      'isSkillUploaded': _isSkillUploaded,
      'skillStatus': _skillStatus,
      'skillFileName': _skillFileName,
      'skillFilePath': _skillFilePath,
      if (_skillDocId != null) 'skillDocId': _skillDocId,
    }, nextStep: 3);

    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 12,
                      color: AppColors.primaryDark,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'STEP 2 OF 6 • KYC',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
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
            subtitle: 'Front and back or e-Aadhaar PDF (Required)',
            status: _aadhaarStatus,
            isUploaded: _isAadhaarUploaded,
            fileName: _aadhaarFileName,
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
            subtitle: 'Electricity bill, Water bill, or Rental Agreement',
            status: _addressProofStatus,
            isUploaded: _isAddressProofUploaded,
            fileName: _addressProofFileName,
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
                      const Text(
                        'Criminal Record Self-Declaration',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textHeadline,
                        ),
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
            status: _policeStatus,
            isUploaded: _isPoliceUploaded,
            fileName: _policeFileName,
            onTap: () => _pickAndUploadDoc('POLICE_VERIFICATION'),
          ),
          const SizedBox(height: 16),

          // Document Tile 4: Skill Certificate / License
          _DocumentUploadCard(
            title: 'Skill Certificate / License (Optional)',
            subtitle:
                'Vocational training, trade license, or culinary certificate',
            status: _skillStatus,
            isUploaded: _isSkillUploaded,
            fileName: _skillFileName,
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
                          Text(
                            'Back',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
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
                        Text(
                          'Next',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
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
  });

  final String title;
  final String subtitle;
  final String status;
  final bool isUploaded;
  final String? fileName;
  final VoidCallback onTap;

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
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textHeadline,
                      ),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isUploaded
                      ? AppColors.successLight
                      : AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isUploaded ? AppColors.success : AppColors.textMuted,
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
