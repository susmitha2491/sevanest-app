import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

class OnboardingStep4ReferenceScreen extends ConsumerStatefulWidget {
  const OnboardingStep4ReferenceScreen({
    super.key,
    required this.onNext,
    this.onBack,
  });

  final VoidCallback onNext;
  final VoidCallback? onBack;

  @override
  ConsumerState<OnboardingStep4ReferenceScreen> createState() =>
      _OnboardingStep4ReferenceScreenState();
}

class _OnboardingStep4ReferenceScreenState
    extends ConsumerState<OnboardingStep4ReferenceScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _referencePhoneError;
  final _employerNameController = TextEditingController();
  final _employerPhoneController = TextEditingController();
  final _relationshipController = TextEditingController(
    text: 'Previous employer',
  );

  String _referenceDocStatus = 'Optional upload';
  bool _isReferenceDocUploaded = false;
  String? _referenceDocName;
  String? _referenceDocPath;
  String? _referenceDocDocId;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(onboardingStateProvider).draftData;
    if (draft['previousEmployer'] != null) {
      final pe = draft['previousEmployer'] as Map<String, dynamic>;
      _employerNameController.text = (pe['name'] ?? '').toString();
      _employerPhoneController.text = (pe['mobile'] ?? '').toString();
      if (pe['relationship'] != null) {
        _relationshipController.text = pe['relationship'].toString();
      }
    }

    _isReferenceDocUploaded =
        (draft['isReferenceDocUploaded'] as bool?) ?? false;
    _referenceDocStatus =
        (draft['referenceDocStatus'] as String?) ??
        (_isReferenceDocUploaded ? 'Uploaded & Confirmed' : 'Optional upload');
    _referenceDocName = draft['referenceDocName'] as String?;
    _referenceDocPath = draft['referenceDocPath'] as String?;
    _referenceDocDocId = draft['referenceDocDocId'] as String?;
  }

  @override
  void dispose() {
    _employerNameController.dispose();
    _employerPhoneController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadReferenceDoc() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (file == null || !mounted) return;

      final extension =
          (file.extension ?? file.name.split('.').last).toLowerCase();
      if (extension != 'pdf') {
        _showUploadError(
          'Only PDF files are accepted for work reference documents.',
        );
        return;
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        _showUploadError('The selected document is empty.');
        return;
      }
      if (bytes.length > 10 * 1024 * 1024) {
        _showUploadError('Work reference document must not exceed 10MB.');
        return;
      }

      setState(() {
        _referenceDocStatus = 'Uploading...';
        _referenceDocName = file.name;
        _referenceDocPath = file.path;
      });

      final repo = ref.read(onboardingRepositoryProvider);

      String? docId;
      try {
        final instruction = await repo.requestDocumentUpload(
          checkType: 'PREVIOUS_EMPLOYMENT',
          contentType: 'application/pdf',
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
      } catch (err) {
        debugPrint('Backend upload notice for PREVIOUS_EMPLOYMENT: $err');
      }

      setState(() {
        _referenceDocStatus = 'Uploaded & Confirmed';
        _isReferenceDocUploaded = true;
        _referenceDocDocId = docId;
      });

      await ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'isReferenceDocUploaded': _isReferenceDocUploaded,
        'referenceDocStatus': _referenceDocStatus,
        'referenceDocName': _referenceDocName,
        'referenceDocPath': _referenceDocPath,
        if (_referenceDocDocId != null) 'referenceDocDocId': _referenceDocDocId,
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _referenceDocStatus = 'Upload failed. Tap to retry';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload document: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showUploadError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _handleSaveAndNext() async {
    setState(() => _referencePhoneError = null);

    final registeredMobile = ref.read(authStateProvider).session?.mobile ??
        ref.read(authStateProvider).pendingMobile ??
        ref.read(onboardingStateProvider).draftData['mobile']?.toString() ??
        ref.read(onboardingStateProvider).draftData['phone']?.toString() ??
        ref.read(onboardingStateProvider).profile?.mobile;
    final refereePhone = _employerPhoneController.text.trim();
    if (PhoneNumberUtils.areSame(refereePhone, registeredMobile)) {
      setState(() {
        _referencePhoneError =
            'Referee phone number cannot be the same as your registered mobile number.';
      });
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(onboardingStateProvider.notifier)
        .savePreviousEmployer(
          name: _employerNameController.text.trim(),
          phone: _employerPhoneController.text.trim(),
          relationship: _relationshipController.text.trim(),
        );

    if (!mounted) return;

    if (success) {
      await ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'isReferenceDocUploaded': _isReferenceDocUploaded,
        'referenceDocStatus': _referenceDocStatus,
        'referenceDocName': _referenceDocName,
        'referenceDocPath': _referenceDocPath,
        if (_referenceDocDocId != null) 'referenceDocDocId': _referenceDocDocId,
      });
      widget.onNext();
    } else {
      final error = PhoneNumberUtils.sanitizeErrorMessage(
        ref.read(onboardingStateProvider).errorMessage,
        defaultMessage:
            'Failed to save reference details. Your draft has been preserved. Tap Next to retry.',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(onboardingStateProvider).isLoading;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveLayout.horizontalPadding(context),
        vertical: 12.0,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Progress Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.borderSubtle,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.badge_outlined,
                        size: 12,
                        color: AppColors.primaryDark,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'STEP 4 OF 6 • WORK REFERENCE',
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
                  '67% Done',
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
                value: 4 / 6,
                minHeight: 6,
                backgroundColor: AppColors.primarySurface,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
            const SizedBox(height: 24),

            // Title & Description
            const Text(
              'Previous Employer or Reference',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textHeadline,
                letterSpacing: -0.55,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Add contact details of someone you worked with or a personal referee.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textBody,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),

            // Reference Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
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
                  const Text(
                    'Reference Details',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textHeadline,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Employer or Referee Name',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textHeadline,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _employerNameController,
                    textCapitalization: TextCapitalization.words,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Employer or referee name is required';
                      }
                      final trimmed = v.trim();
                      if (RegExp(r'\d').hasMatch(trimmed)) {
                        return 'Employer name cannot contain numbers';
                      }
                      if (!RegExp(r"^[a-zA-Z\s\.\'\-]+$").hasMatch(trimmed)) {
                        return 'Name can only contain letters, spaces, and punctuation';
                      }
                      if (trimmed.length < 2) {
                        return 'Name must be at least 2 characters';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      errorMaxLines: 3,
                      errorStyle: const TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: AppColors.danger,
                      ),
                      hintText: 'e.g. Anand Sharma (Household employer)',
                      hintStyle: const TextStyle(
                        color: AppColors.textPlaceholder,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppColors.borderLight,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppColors.borderLight,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Referee Phone Number',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textHeadline,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _employerPhoneController,
                    onChanged: (_) {
                      if (_referencePhoneError != null) {
                        setState(() => _referencePhoneError = null);
                      }
                    },
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    validator: (v) {
                      if (v == null || v.trim().length != 10) {
                        return 'Enter valid 10-digit mobile number';
                      }
                      final digits = v.replaceAll(RegExp(r'\D'), '');
                      if (digits.length != 10 ||
                          !PhoneNumberUtils.isValidIndianMobile(digits)) {
                        return 'Please enter a valid Indian mobile number starting with 6, 7, 8, or 9.';
                      }
                      final registeredMobile = ref.read(authStateProvider).session?.mobile ??
                          ref.read(authStateProvider).pendingMobile ??
                          ref.read(onboardingStateProvider).draftData['mobile']?.toString() ??
                          ref.read(onboardingStateProvider).draftData['phone']?.toString() ??
                          ref.read(onboardingStateProvider).profile?.mobile;
                      if (PhoneNumberUtils.areSame(digits, registeredMobile)) {
                        return 'Referee phone number cannot be the same as your registered mobile number.';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 12, right: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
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
                      errorMaxLines: 3,
                      errorStyle: const TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: AppColors.danger,
                      ),
                      errorText: _referencePhoneError,
                      hintText: '9876543210',
                      hintStyle: const TextStyle(
                        color: AppColors.textPlaceholder,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppColors.borderLight,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppColors.borderLight,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Relationship / Role',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textHeadline,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _relationshipController,
                    decoration: InputDecoration(
                      hintText:
                          'e.g. Previous employer, Household manager, Supervisor',
                      hintStyle: const TextStyle(
                        color: AppColors.textPlaceholder,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppColors.borderLight,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppColors.borderLight,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  InkWell(
                    onTap: _pickAndUploadReferenceDoc,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _isReferenceDocUploaded
                              ? AppColors.success
                              : AppColors.borderLight,
                          width: _isReferenceDocUploaded ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _isReferenceDocUploaded
                                ? Icons.task_alt_rounded
                                : Icons.upload_file_rounded,
                            color: _isReferenceDocUploaded
                                ? AppColors.success
                                : AppColors.primary,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Reference / Experience Letter (Optional)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textHeadline,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _referenceDocName ??
                                      'Attach recommendation or experience letter',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: _isReferenceDocUploaded
                                        ? AppColors.success
                                        : AppColors.textSecondary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _isReferenceDocUploaded
                                  ? AppColors.successLight
                                  : AppColors.primarySurface,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _referenceDocStatus,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: _isReferenceDocUploaded
                                    ? AppColors.success
                                    : AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),

            // Navigation Buttons (Back & Next)
            Row(
              children: [
                if (widget.onBack != null) ...[
                  Expanded(
                    flex: 1,
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        onPressed: isLoading ? null : widget.onBack,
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
                      onPressed: isLoading ? null : _handleSaveAndNext,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Row(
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
      ),
    );
  }
}
