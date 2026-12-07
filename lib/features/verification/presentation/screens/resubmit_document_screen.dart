import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/utils/document_validation_utils.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/presentation/widgets/document_preview_helper.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

class ResubmitDocumentScreen extends ConsumerStatefulWidget {
  const ResubmitDocumentScreen({
    super.key,
    required this.checkType,
    required this.checkTitle,
    this.reviewerRemarks,
    this.rejectionCode,
    this.isTerminal = false,
    this.isInitialUpload = false,
  });

  final String checkType; // 'IDENTITY', 'ADDRESS', 'PREVIOUS_EMPLOYMENT', 'LICENSE', 'POLICE_VERIFICATION', 'SKILL_CERTIFICATE'
  final String checkTitle;
  final String? reviewerRemarks;
  final String? rejectionCode;
  final bool isTerminal;
  final bool isInitialUpload;

  @override
  ConsumerState<ResubmitDocumentScreen> createState() =>
      _ResubmitDocumentScreenState();
}

class _ResubmitDocumentScreenState
    extends ConsumerState<ResubmitDocumentScreen> {
  final _picker = ImagePicker();

  String? _selectedFilePath;
  String? _selectedFileName;
  int? _selectedFileSize;
  Uint8List? _selectedFileBytes;
  bool _isPdfSelected = false;

  bool _isUploading = false;
  bool _isRefreshingStatus = false;
  double _uploadProgress = 0.0;
  String? _uploadStageLabel;
  String? _uploadError;
  String? _uploadedDocumentId;
  bool _isStorageUploaded = false;
  bool _isUploadConfirmed = false;

  late final TextEditingController _docNumberController;
  late final TextEditingController _expiresOnController;
  String? _expiresOnError;
  late bool _isTerminalLocal;

  void _resetPendingUploadProgress() {
    _uploadedDocumentId = null;
    _isStorageUploaded = false;
    _isUploadConfirmed = false;
  }

  bool get _isAadhaarCheck {
    final ct = widget.checkType.toUpperCase();
    return ct == 'IDENTITY' || ct.contains('AADHAAR');
  }

  bool get _requiresExpiryDate {
    final ct = widget.checkType.toUpperCase();
    return ct.contains('LICENSE') || ct.contains('POLICE');
  }

  @override
  void initState() {
    super.initState();
    _isTerminalLocal = widget.isTerminal;
    _docNumberController = TextEditingController();
    _expiresOnController = TextEditingController();
  }

  @override
  void dispose() {
    _docNumberController.dispose();
    _expiresOnController.dispose();
    super.dispose();
  }

  bool get _isLockedOnCurrentCheck {
    final liveCheck = ref
        .read(onboardingStateProvider)
        .verificationStatus
        ?.getCheck(widget.checkType);
    return liveCheck != null && !liveCheck.isActionable;
  }

  Future<void> _refreshCheckStatus() async {
    if (_isRefreshingStatus || _isUploading) return;
    setState(() => _isRefreshingStatus = true);
    try {
      await ref.read(onboardingStateProvider.notifier).loadInitialProgress();
      if (!mounted) return;
      final refreshedCheck = ref
          .read(onboardingStateProvider)
          .verificationStatus
          ?.getCheck(widget.checkType);
      setState(() {
        if (refreshedCheck?.terminal == true) {
          _isTerminalLocal = true;
        }
        if (refreshedCheck != null && refreshedCheck.isActionable) {
          _uploadError = null;
        }
      });
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isRefreshingStatus = false);
      }
    }
  }

  Future<void> _pickPdf() async {
    if (_isTerminalLocal || _isUploading || _isLockedOnCurrentCheck) return;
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
          _uploadError = DocumentValidationUtils.fileReadErrorMessage;
        });
        return;
      }

      final validation = DocumentValidationUtils.validateDocumentFile(
        fileName: name,
        bytes: bytes,
        pdfOnly: true,
        maxBytes: DocumentValidationUtils.maxFileSize10Mb,
      );

      if (!validation.isValid) {
        if (!mounted) return;
        setState(() {
          _uploadError = validation.errorMessage;
          _selectedFilePath = null;
          _selectedFileName = null;
          _selectedFileSize = null;
          _selectedFileBytes = null;
          _isPdfSelected = false;
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _resetPendingUploadProgress();
        _selectedFilePath = path;
        _selectedFileName = name;
        _selectedFileSize = bytes.length;
        _selectedFileBytes = Uint8List.fromList(bytes);
        _isPdfSelected = true;
        _uploadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploadError = DocumentValidationUtils.fileReadErrorMessage;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isTerminalLocal || _isUploading || _isLockedOnCurrentCheck) return;
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        final validation = DocumentValidationUtils.validateDocumentFile(
          fileName: picked.name,
          bytes: bytes,
          maxBytes: DocumentValidationUtils.maxFileSize10Mb,
        );
        if (!validation.isValid) {
          if (!mounted) return;
          setState(() {
            _uploadError = validation.errorMessage ??
                DocumentValidationUtils.invalidFileContentMessage;
          });
          return;
        }
        if (!mounted) return;
        setState(() {
          _resetPendingUploadProgress();
          _selectedFilePath = picked.path;
          _selectedFileName = picked.name;
          _selectedFileSize = bytes.length;
          _selectedFileBytes = bytes;
          _isPdfSelected = false;
          _uploadError = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not access camera/gallery: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final initial = now.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 25)),
    );
    if (picked != null) {
      final yyyy = picked.year.toString().padLeft(4, '0');
      final mm = picked.month.toString().padLeft(2, '0');
      final dd = picked.day.toString().padLeft(2, '0');
      setState(() {
        _expiresOnController.text = '$yyyy-$mm-$dd';
        _expiresOnError = null;
      });
    }
  }

  Future<void> _handleUploadAndSubmit() async {
    if (_isUploading || _isTerminalLocal) return;

    final currentLiveCheck = ref
        .read(onboardingStateProvider)
        .verificationStatus
        ?.getCheck(widget.checkType);
    if (currentLiveCheck != null && !currentLiveCheck.isActionable) {
      setState(() {
        _uploadError = currentLiveCheck.isPendingReview
            ? 'This check is currently under review and cannot be edited until Operations transitions it to an editable re-verification state.'
            : 'This check is already approved and does not allow replacement uploads.';
      });
      return;
    }

    if (_selectedFileBytes == null || _selectedFileName == null) {
      setState(() {
        _uploadError = 'Upload the required document.';
      });
      return;
    }

    if (_isAadhaarCheck) {
      final validation = DocumentValidationUtils.validateAadhaarPdf(
        fileName: _selectedFileName,
        bytes: _selectedFileBytes,
        maxBytes: DocumentValidationUtils.maxFileSize5Mb,
      );
      if (!validation.isValid) {
        setState(() {
          _uploadError = validation.errorMessage;
        });
        return;
      }
    }

    String? expiresOn;
    final expText = _expiresOnController.text.trim();
    if (expText.isNotEmpty) {
      final dateReg = RegExp(r'^\d{4}-\d{2}-\d{2}$');
      if (!dateReg.hasMatch(expText)) {
        setState(() {
          _expiresOnError = 'Format must be YYYY-MM-DD (e.g. 2028-12-31)';
        });
        return;
      }
      final parsed = DateTime.tryParse(expText);
      if (parsed == null || !parsed.isAfter(DateTime.now())) {
        setState(() {
          _expiresOnError = 'Expiry date must be in the future.';
        });
        return;
      }
      expiresOn = expText;
    } else if (_requiresExpiryDate) {
      setState(() {
        _expiresOnError =
            'Expiry date is required for license and police clearance.';
      });
      return;
    }

    final docNumText = _docNumberController.text.trim();
    final String? documentNumber = docNumText.isNotEmpty ? docNumText : null;

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.15;
      _uploadStageLabel = 'Preparing upload...';
      _uploadError = null;
      _expiresOnError = null;
    });

    final repo = ref.read(onboardingRepositoryProvider);
    try {
      final bytes = _selectedFileBytes!;
      final validation = DocumentValidationUtils.validateDocumentFile(
        fileName: _selectedFileName,
        bytes: bytes,
        pdfOnly: _isAadhaarCheck,
        maxBytes: DocumentValidationUtils.maxFileSize10Mb,
      );
      if (!validation.isValid || validation.contentType == null) {
        if (!mounted) return;
        setState(() {
          _isUploading = false;
          _uploadProgress = 0.0;
          _uploadStageLabel = null;
          _uploadError = validation.errorMessage ??
              DocumentValidationUtils.invalidFileContentMessage;
        });
        return;
      }
      final contentType = validation.contentType!;

      if (_uploadedDocumentId == null || !_isStorageUploaded) {
        if (mounted) {
          setState(() {
            _uploadProgress = 0.30;
            _uploadStageLabel = 'Requesting upload slot...';
          });
        }
        final instruction = await repo.requestDocumentUpload(
          checkType: widget.checkType,
          contentType: contentType,
          sizeBytes: bytes.length,
        );
        _uploadedDocumentId = instruction.documentId;
        if (mounted) {
          setState(() {
            _uploadProgress = 0.55;
            _uploadStageLabel = 'Uploading document...';
          });
        }
        await repo.uploadDocumentFile(
          uploadUrl: instruction.uploadUrl,
          httpMethod: instruction.httpMethod,
          fileBytes: bytes,
          contentType: instruction.contentType.isNotEmpty
              ? instruction.contentType
              : contentType,
        );
        _isStorageUploaded = true;
      }

      final docId = _uploadedDocumentId!;
      if (!_isUploadConfirmed) {
        if (mounted) {
          setState(() {
            _uploadProgress = 0.78;
            _uploadStageLabel = 'Confirming upload...';
          });
        }
        await repo.confirmDocumentUpload(docId);
        _isUploadConfirmed = true;
      }

      await ref.read(onboardingStateProvider.notifier).recordDocumentUpload(
        checkType: widget.checkType,
        documentId: docId,
        localFilePath: _selectedFilePath ?? '',
        fileName: _selectedFileName!,
        fileSizeBytes: bytes.length,
        contentType: contentType,
        status: 'UPLOADED',
        isUploaded: true,
      );

      if (widget.checkType.toUpperCase() == 'PREVIOUS_EMPLOYMENT') {
        final obState = ref.read(onboardingStateProvider);
        if (obState.profile?.previousEmployer == null) {
          final draftEmp =
              obState.draftData['previousEmployer'] as Map<String, dynamic>?;
          final empName = draftEmp?['name']?.toString().trim() ?? '';
          final empMobile = draftEmp?['mobile']?.toString().trim() ?? '';
          if (empName.isNotEmpty && empMobile.isNotEmpty) {
            try {
              await repo.updateProfileStep({
                'previousEmployer': {'name': empName, 'mobile': empMobile},
              });
            } catch (_) {}
          }
        }
      }

      if (mounted) {
        setState(() {
          _uploadProgress = 0.92;
          _uploadStageLabel = 'Submitting for admin review...';
        });
      }
      await repo.submitCheck(
        widget.checkType,
        documentNumber: documentNumber,
        expiresOn: expiresOn,
      );

      await ref.read(onboardingStateProvider.notifier).loadInitialProgress();

      if (!mounted) return;
      setState(() {
        _resetPendingUploadProgress();
        _isUploading = false;
        _uploadProgress = 1.0;
        _uploadStageLabel = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isInitialUpload
                ? '${widget.checkTitle} uploaded and sent for review.'
                : '${widget.checkTitle} re-uploaded and sent for review.',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final failure = e is Failure ? e : null;
      final code = failure?.code?.toUpperCase();
      final statusCode = failure?.statusCode;
      final errStr = e.toString();
      final lowerErr = errStr.toLowerCase();

      final isDisqualified =
          code == 'CHECK_DISQUALIFIED' || errStr.contains('CHECK_DISQUALIFIED');
      final isLocked = !isDisqualified &&
          (code == 'CHECK_NOT_EDITABLE' ||
              statusCode == 409 ||
              errStr.contains('CHECK_NOT_EDITABLE') ||
              lowerErr.contains('not editable') ||
              lowerErr.contains('cannot be changed'));

      if (isDisqualified) {
        _resetPendingUploadProgress();
        setState(() {
          _isUploading = false;
          _isTerminalLocal = true;
          _uploadError =
              'This check has been disqualified (409 CHECK_DISQUALIFIED). Resubmission is not permitted.';
        });
        return;
      }

      if (isLocked) {
        _resetPendingUploadProgress();
        unawaited(
          ref
              .read(onboardingStateProvider.notifier)
              .loadInitialProgress(silent: true),
        );
        setState(() {
          _isUploading = false;
          _uploadError =
              'This check cannot be edited right now (409 CHECK_NOT_EDITABLE). It is currently under review or approved until Operations reopens it for re-verification.';
        });
        return;
      }

      if (statusCode == 404 || code == 'DOCUMENT_NOT_FOUND') {
        _resetPendingUploadProgress();
      }

      final cleanErr = PhoneNumberUtils.sanitizeErrorMessage(
        failure?.message ?? errStr,
        defaultMessage:
            'Document upload failed. Please check the file and try again.',
      );
      final isCheckNotReady =
          _isUploadConfirmed &&
          (cleanErr.toLowerCase().contains('cannot be submitted') ||
              lowerErr.contains('cannot be submitted'));
      if (isCheckNotReady) {
        unawaited(
          ref
              .read(onboardingStateProvider.notifier)
              .loadInitialProgress(silent: true),
        );
      }
      setState(() {
        _isUploading = false;
        _uploadError = isCheckNotReady
            ? (widget.checkType.toUpperCase() == 'PREVIOUS_EMPLOYMENT'
                  ? 'Document uploaded, but this check cannot be submitted without previous employer details.'
                  : 'Document uploaded, but $cleanErr')
            : '$cleanErr Tap Retry to try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final obState = ref.watch(onboardingStateProvider);
    final liveCheck = obState.verificationStatus?.getCheck(widget.checkType);
    final latestDoc = liveCheck?.latestDocument;
    final storedDoc = obState.getDocument(widget.checkType);
    final effectiveRemarks =
        (liveCheck != null && liveCheck.effectiveRemark.isNotEmpty)
            ? liveCheck.effectiveRemark
            : widget.reviewerRemarks;
    final hasRemarks =
        effectiveRemarks != null && effectiveRemarks.trim().isNotEmpty;
    final effectiveRejectionCode = liveCheck?.rejectionCode ?? widget.rejectionCode;
    final isLockedByServer =
        liveCheck != null && (liveCheck.isPendingReview || liveCheck.isApproved);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isInitialUpload
              ? 'Upload ${widget.checkTitle}'
              : 'Resubmit ${widget.checkTitle}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textHeadline,
        elevation: 0,
        actions: [
          IconButton(
            key: const Key('refreshCheckStatusAppBarButton'),
            onPressed: _isRefreshingStatus || _isUploading
                ? null
                : _refreshCheckStatus,
            tooltip: 'Refresh Status',
            icon: _isRefreshingStatus
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.borderLight, height: 1),
        ),
      ),
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 409 CHECK_DISQUALIFIED Terminal Banner
              if (_isTerminalLocal) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFEF4444),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.block_rounded,
                        color: Color(0xFFDC2626),
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Resubmission Closed',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF991B1B),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'This verification has been disqualified or closed permanently (${effectiveRejectionCode != null ? CheckViewModel.formatRejectionCode(effectiveRejectionCode) : 'Disqualified'}). Contact SevaNest support for assistance.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF7F1D1D),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Non-editable Check Status Banner (IN_REVIEW / SUBMITTED / APPROVED)
              if (!_isTerminalLocal && isLockedByServer) ...[
                Container(
                  key: const Key('checkNotEditableBanner'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFF59E0B),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            liveCheck.isApproved
                                ? Icons.verified_rounded
                                : Icons.hourglass_top_rounded,
                            color: const Color(0xFFB45309),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              liveCheck.isApproved
                                  ? 'Document Approved — Editing Locked'
                                  : (liveCheck.status.toUpperCase() ==
                                            'SUBMITTED'
                                        ? 'Submitted — Pending Review'
                                        : 'In Review — Waiting for Re-upload Window'),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        liveCheck.isApproved
                            ? 'This document is currently approved by SevaNest Operations.'
                            : (liveCheck.status.toUpperCase() == 'SUBMITTED'
                                  ? 'Your updated document has been submitted and is in the Operations review queue.'
                                  : 'This check is currently IN_REVIEW and is not yet editable. Refresh status after Operations transitions it to an editable re-verification state.'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF78350F),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('refreshCheckStatusButton'),
                        onPressed:
                            _isRefreshingStatus ? null : _refreshCheckStatus,
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: Text(
                          _isRefreshingStatus
                              ? 'Refreshing Status...'
                              : 'Refresh Status',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF92400E),
                          side: const BorderSide(color: Color(0xFFF59E0B)),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Reviewer Remarks Banner
              if (hasRemarks && !_isTerminalLocal) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFFDE68A),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: Color(0xFFB45309),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Action Needed: Reviewer Remark',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ),
                          if (effectiveRejectionCode != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                CheckViewModel.formatRejectionCode(
                                  effectiveRejectionCode,
                                ),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        effectiveRemarks,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF78350F),
                          height: 1.4,
                        ),
                      ),
                      if (liveCheck?.formattedRecheckDate != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Requested on: ${liveCheck!.formattedRecheckDate}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              if (!_isTerminalLocal &&
                  (latestDoc != null ||
                      (storedDoc != null && storedDoc.isUploaded))) ...[
                Container(
                  key: const Key('latestSubmittedDocumentCard'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isLockedByServer
                          ? AppColors.primary.withAlpha(80)
                          : AppColors.borderLight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isLockedByServer
                                ? Icons.verified_outlined
                                : Icons.history_rounded,
                            size: 18,
                            color: isLockedByServer
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isLockedByServer
                                  ? 'Active Submitted Document'
                                  : 'Previous Submission (Replace Below)',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textHeadline,
                              ),
                            ),
                          ),
                          if (latestDoc?.fileUrl != null &&
                              latestDoc!.fileUrl!.trim().isNotEmpty)
                            TextButton.icon(
                              key: const Key('previewLatestDocButton'),
                              onPressed: () => DocumentPreviewHelper.openPreview(
                                context,
                                title: widget.checkTitle,
                                doc: latestDoc,
                              ),
                              icon: const Icon(Icons.visibility_outlined, size: 16),
                              label: const Text('View'),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        latestDoc != null
                            ? DocumentPreviewHelper.formatSummary(latestDoc)
                            : '${storedDoc!.fileName ?? 'Uploaded Document'} • ${storedDoc.status}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (!_isTerminalLocal) ...[
                // Document Details (Optional documentNumber, Conditional expiresOn)
                Text(
                  '${widget.checkTitle} Details',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textHeadline,
                  ),
                ),
                const SizedBox(height: 12),

                // Document Number Field
                TextField(
                  controller: _docNumberController,
                  decoration: InputDecoration(
                    labelText: 'Document Number (Optional)',
                    hintText: 'e.g. 1234 5678 9012',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppColors.borderLight),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppColors.borderLight),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Expiry Date Field (Required for License, Skill, Police)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _expiresOnController,
                      readOnly: true,
                      onTap: _pickExpiryDate,
                      decoration: InputDecoration(
                        labelText: _requiresExpiryDate
                            ? 'Expiry Date (YYYY-MM-DD) *'
                            : 'Expiry Date (Optional, YYYY-MM-DD)',
                        hintText: 'Select future date',
                        filled: true,
                        fillColor: Colors.white,
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.calendar_today_rounded, size: 20),
                          onPressed: _pickExpiryDate,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: _expiresOnError != null
                                ? AppColors.error
                                : AppColors.borderLight,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: _expiresOnError != null
                                ? AppColors.error
                                : AppColors.borderLight,
                          ),
                        ),
                      ),
                    ),
                    if (_expiresOnError != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _expiresOnError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 24),

                // Upload Box
                if (_isAadhaarCheck) ...[
                  // PDF-Only Section for Aadhaar / Identity Proof
                  const Text(
                    'Upload Replacement Document',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textHeadline,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select your Aadhaar document in PDF format (e-Aadhaar or scanned PDF).',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_selectedFileBytes != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.success,
                          width: 1.5,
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
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.primarySurface,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.picture_as_pdf_rounded,
                                  size: 26,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _selectedFileName ?? 'Aadhaar.pdf',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textHeadline,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      DocumentValidationUtils.formatBytesToMb(
                                          _selectedFileSize ?? 0),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withAlpha(24),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 13,
                                      color: AppColors.success,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'PDF Selected',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: _pickPdf,
                                icon: const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text('Change PDF'),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.primaryDark,
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _resetPendingUploadProgress();
                                    _selectedFilePath = null;
                                    _selectedFileName = null;
                                    _selectedFileSize = null;
                                    _selectedFileBytes = null;
                                    _isPdfSelected = false;
                                    _uploadError = null;
                                  });
                                },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 16,
                                  color: AppColors.error,
                                ),
                                label: const Text(
                                  'Remove',
                                  style: TextStyle(color: AppColors.error),
                                ),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else
                    InkWell(
                      onTap: _pickPdf,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 180),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _uploadError != null
                                ? AppColors.error
                                : AppColors.borderLight,
                            width: _uploadError != null ? 1.5 : 1,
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
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                color: AppColors.primarySurface,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.picture_as_pdf_rounded,
                                size: 28,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Choose Aadhaar PDF',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textHeadline,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'PDF format only (up to 5 MB)',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ] else ...[
                  // Framing Guide & Capture Box for non-Aadhaar checks (Address, License, Reference, Skill, Police)
                  Text(
                    widget.isInitialUpload
                        ? 'Select or Capture Document'
                        : 'Capture Replacement Document',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textHeadline,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Position your original document within the frame. Ensure good lighting and legible text.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  GestureDetector(
                    onTap: () => _pickImage(ImageSource.camera),
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 200),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _uploadError != null
                              ? AppColors.error
                              : AppColors.borderLight,
                          width: _uploadError != null ? 1.5 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(6),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: _selectedFileBytes != null && !_isPdfSelected
                          ? SizedBox(
                              height: 220,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    _selectedFilePath != null &&
                                            File(_selectedFilePath!).existsSync()
                                        ? Image.file(
                                            File(_selectedFilePath!),
                                            fit: BoxFit.cover,
                                          )
                                        : Image.memory(
                                            _selectedFileBytes!,
                                            fit: BoxFit.cover,
                                          ),
                                    Positioned(
                                      bottom: 12,
                                      right: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withAlpha(160),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.check_circle_rounded,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                            SizedBox(width: 4),
                                            Text(
                                              'Photo Selected',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primarySurface,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 28,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Tap to Capture with Camera',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textHeadline,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'JPG or PNG up to 5 MB',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 12),
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 16),
                          label: const Text('Or choose from photo gallery'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryDark,
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('pickOptionalPdfButton'),
                          onPressed: _pickPdf,
                          icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                          label: const Text('Or choose a PDF document'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isPdfSelected && _selectedFileName != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primaryLight),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.picture_as_pdf_rounded, color: AppColors.primaryDark, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${_selectedFileName!} (${DocumentValidationUtils.formatBytesToMb(_selectedFileSize ?? 0)})',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textHeadline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],

                if (_uploadError != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2.0),
                        child: Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.error,
                          size: 14,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _uploadError!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                if (_isUploading && _uploadStageLabel != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    key: const Key('uploadProgressIndicator'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBgTint,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primaryAccentPill),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _uploadStageLabel!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textNavy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(9999),
                          child: LinearProgressIndicator(
                            value: _uploadProgress > 0 ? _uploadProgress : null,
                            minHeight: 6,
                            backgroundColor: const Color(0xFFD3E4FE),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Submit Button
                ResponsiveButtonBox(
                  minHeight: 50,
                  child: ElevatedButton(
                    onPressed: (_isUploading || isLockedByServer)
                        ? null
                        : _handleUploadAndSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(64, 50),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isUploading
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  'Uploading & Submitting...',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Text(
                            widget.isInitialUpload
                                ? 'Upload & Submit'
                                : 'Upload & Resubmit',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ] else ...[
                // Resubmission blocked for terminal checks
                ResponsiveButtonBox(
                  minHeight: 50,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textNavy,
                      minimumSize: const Size(64, 50),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      side: const BorderSide(color: AppColors.borderLight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: const Text(
                      'Back to Verification Status',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
