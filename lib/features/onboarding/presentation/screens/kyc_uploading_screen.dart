import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/onboarding_flow.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/core/utils/document_upload_diagnostics.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

/// Worker onboarding step 10, screen 3: secure document upload progress.
/// Ported from `SevaNest-Worker-App/src/screens/KycVerificationScreen.tsx`.
class KycUploadingScreen extends ConsumerStatefulWidget {
  const KycUploadingScreen({super.key, this.arguments});

  final Map<String, dynamic>? arguments;

  @override
  ConsumerState<KycUploadingScreen> createState() => _KycUploadingScreenState();
}

class _KycUploadingScreenState extends ConsumerState<KycUploadingScreen>
    with SingleTickerProviderStateMixin {
  static const _checklist = <String>[
    'Preparing your document photos',
    'Uploading front side',
    'Uploading back side',
    'Checking document quality',
  ];

  Timer? _timer;
  int _percent = 8;
  int _checklistIndex = 0;
  bool _failed = false;
  String _failureMessage = '';
  String? _errorCode;
  int _retryCount = 0;

  Map<String, dynamic> get _args => widget.arguments ?? const {};

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _failed = false;
      _failureMessage = '';
      _errorCode = null;
      _percent = 8;
      _checklistIndex = 0;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 420), (timer) {
      if (!mounted) return;
      setState(() {
        if (_percent < 92) _percent += 6;
        _checklistIndex = (_percent / 26).floor().clamp(0, _checklist.length - 1);
      });
    });
    _runUpload();
  }

  static String _detectContentType(String path, List<int> bytes) {
    if (bytes.length >= 4) {
      if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
        return 'image/png';
      }
      if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
        return 'image/jpeg';
      }
      if (bytes[0] == 0x25 && bytes[1] == 0x50 && bytes[2] == 0x44 && bytes[3] == 0x46) {
        return 'application/pdf';
      }
    }
    final ext = path.toLowerCase();
    if (ext.endsWith('.png')) return 'image/png';
    if (ext.endsWith('.pdf')) return 'application/pdf';
    return 'image/jpeg';
  }

  Future<String> _uploadSide(String path, String checkType, String docType) async {
    final sw = Stopwatch()..start();
    final file = File(path);
    final exists = await file.exists();
    if (!exists) {
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.FILE_VALIDATION_STARTED,
        checkType: checkType,
        documentType: docType,
        fileExistsLocally: false,
        message: 'File not found at $path',
      );
      throw Exception('Document photo not found on this device. Please select it again.');
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw Exception('Selected document photo is empty (0 bytes).');
    }
    if (bytes.length > 10 * 1024 * 1024) {
      throw Exception('Document exceeds 10MB limit. Please choose a smaller photo.');
    }

    final contentType = _detectContentType(path, bytes);
    DocumentUploadDiagnostics.instance.logStage(
      UploadDiagnosticStage.FILE_VALIDATION_SUCCESS,
      checkType: checkType,
      documentType: docType,
      fileExistsLocally: true,
      extra: {'bytes': bytes.length, 'contentType': contentType},
    );

    final repo = ref.read(onboardingRepositoryProvider);

    // Stage 5 & 6: Request Upload URL
    final instruction = await repo.requestDocumentUpload(
      checkType: checkType,
      contentType: contentType,
      sizeBytes: bytes.length,
    );

    // Stage 8 & 9: Upload to Storage
    await repo.uploadDocumentFile(
      uploadUrl: instruction.uploadUrl,
      httpMethod: instruction.httpMethod,
      fileBytes: bytes,
      contentType: instruction.contentType,
    );

    // Stage 11 & 12: Confirm Upload
    await repo.confirmDocumentUpload(instruction.documentId);

    sw.stop();
    return instruction.documentId;
  }

  Future<void> _runUpload() async {
    final docType = (_args['documentType'] ?? 'aadhaar').toString();
    final checkType = (_args['checkType'] ?? 'IDENTITY').toString().toUpperCase();
    final frontPath = (_args['frontPath'] ?? '').toString();
    final backPath = (_args['backPath'] ?? '').toString();

    DocumentUploadDiagnostics.instance.logStage(
      UploadDiagnosticStage.DOCUMENT_SELECTION_STARTED,
      checkType: checkType,
      documentType: docType,
      retryCount: _retryCount,
      extra: {'frontPath': frontPath, 'backPath': backPath},
    );

    try {
      final obNotifier = ref.read(onboardingStateProvider.notifier);
      final repo = ref.read(onboardingRepositoryProvider);

      // Stage: Profile Submission Precondition Check
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.PROFILE_SUBMISSION_STARTED,
        checkType: checkType,
        documentType: docType,
        retryCount: _retryCount,
      );

      WorkerProfileModel? profile;
      try {
        profile = await repo.getProfile();
      } catch (_) {
        profile = ref.read(onboardingStateProvider).profile;
      }

      final status = profile?.onboardingStatus?.toUpperCase();
      if (status != 'SUBMITTED') {
        debugPrint('[KYC] Profile status is $status (needs SUBMITTED). Ensuring profile is submitted to backend...');
        final submitted = await obNotifier.ensureProfileSubmitted();
        if (!submitted) {
          final obState = ref.read(onboardingStateProvider);
          final err = obState.errorMessage;
          final missing = obState.profile?.missingForSubmission;
          DocumentUploadDiagnostics.instance.logStage(
            UploadDiagnosticStage.PROFILE_SUBMISSION_FAILED,
            checkType: checkType,
            documentType: docType,
            errorCode: 'PROFILE_INCOMPLETE',
            message: err,
            extra: {'missing': missing},
          );
          throw ValidationFailure(
            message: err ?? 'Please complete required profile information before uploading documents.',
            code: 'PROFILE_INCOMPLETE',
          );
        }

        // Verify status changed to SUBMITTED
        final refreshed = await repo.getProfile();
        if (refreshed?.onboardingStatus?.toUpperCase() != 'SUBMITTED') {
          DocumentUploadDiagnostics.instance.logStage(
            UploadDiagnosticStage.PROFILE_STATUS_VERIFICATION_FAILED,
            checkType: checkType,
            documentType: docType,
            message: 'Profile status did not transition to SUBMITTED after submission call.',
          );
          throw ValidationFailure(
            message: 'Profile submission could not be verified by backend. Status: ${refreshed?.onboardingStatus}',
            code: 'PROFILE_SUBMISSION_UNVERIFIED',
          );
        }
      }

      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.PROFILE_SUBMISSION_SUCCESS,
        checkType: checkType,
        documentType: docType,
        retryCount: _retryCount,
      );
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.PROFILE_STATUS_VERIFIED,
        checkType: checkType,
        documentType: docType,
        retryCount: _retryCount,
      );

      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.DOCUMENT_SELECTED,
        checkType: checkType,
        documentType: docType,
        retryCount: _retryCount,
      );

      String? lastDocId;
      if (frontPath.isNotEmpty && File(frontPath).existsSync()) {
        lastDocId = await _uploadSide(frontPath, checkType, docType);
      }
      if (backPath.isNotEmpty && File(backPath).existsSync()) {
        final backDocId = await _uploadSide(backPath, checkType, docType);
        lastDocId ??= backDocId;
      }

      final docId = lastDocId ?? 'uploaded_${DateTime.now().millisecondsSinceEpoch}';

      // 2. Persist independent document state
      await ref.read(onboardingStateProvider.notifier).recordDocumentUpload(
        checkType: checkType,
        documentId: docId,
        documentType: docType,
        localFilePath: frontPath,
        localBackPath: backPath,
        fileName: '${docType}_identity.jpg',
        contentType: 'image/jpeg',
        status: 'UPLOADED',
        isUploaded: true,
      );

      // 3. Submit check to backend
      try {
        await ref.read(onboardingRepositoryProvider).submitCheck(checkType);
      } catch (submitErr) {
        debugPrint('[KYC] Notice on check submit: $submitErr');
      }

      // 4. Refresh verification status from backend
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.DOCUMENT_REFRESH_STARTED,
        checkType: checkType,
      );
      try {
        await ref.read(onboardingRepositoryProvider).getVerificationStatus();
        DocumentUploadDiagnostics.instance.logStage(
          UploadDiagnosticStage.DOCUMENT_REFRESH_SUCCESS,
          checkType: checkType,
        );
      } catch (e) {
        DocumentUploadDiagnostics.instance.logStage(
          UploadDiagnosticStage.DOCUMENT_REFRESH_FAILED,
          checkType: checkType,
          message: e.toString(),
        );
      }

      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.DOCUMENT_UPLOAD_COMPLETED,
        checkType: checkType,
        documentType: docType,
        extra: {'documentId': docId},
      );

      _timer?.cancel();
      if (!mounted) return;
      setState(() => _percent = 100);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      await Navigator.of(context).pushReplacementNamed(RouteNames.kycSuccess);
    } catch (e) {
      _timer?.cancel();
      if (!mounted) return;

      String displayMessage = 'We could not upload your documents right now. Check your connection and try again.';
      String? code;

      if (e is ValidationFailure) {
        code = e.code;
        displayMessage = e.message;
      } else if (e is ServerFailure) {
        code = 'SERVER_ERROR_${e.statusCode}';
        displayMessage = e.message;
      } else if (e is NetworkFailure) {
        code = 'NETWORK_ERROR';
        displayMessage = 'Network connection issue. Please check your internet and tap Retry upload.';
      } else if (e is Exception) {
        displayMessage = e.toString().replaceFirst('Exception: ', '');
      }

      setState(() {
        _failed = true;
        _failureMessage = displayMessage;
        _errorCode = code;
      });
    }
  }

  void _handleRetry() {
    setState(() => _retryCount++);
    _start();
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingShell(
      stepId: 'kyc',
      onBack: () => Navigator.of(context).pushReplacementNamed(RouteNames.kycUpload),
      title: _failed ? 'Upload could not be completed' : 'Uploading documents',
      subtitle: _failed
          ? 'Your selected documents are still saved on this device.'
          : 'Preparing your document photos for verification review.',
      footer: _failed
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SnPrimaryButton(
                  label: _errorCode == 'PROFILE_INCOMPLETE'
                      ? 'Complete required profile info'
                      : 'Retry upload',
                  onPressed: () {
                    if (_errorCode == 'PROFILE_INCOMPLETE') {
                      final obState = ref.read(onboardingStateProvider);
                      final route = OnboardingFlow.resumeRoute(
                        obState.draftData,
                        obState.profile,
                      );
                      Navigator.of(context).pushReplacementNamed(route);
                    } else {
                      _handleRetry();
                    }
                  },
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.of(context)
                      .pushReplacementNamed(RouteNames.kycUpload),
                  child: const Text('Review or replace documents'),
                ),
              ],
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: AppColors.infoTint,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Icon(
                _failed
                    ? Icons.cloud_off_rounded
                    : Icons.cloud_upload_outlined,
                size: 58,
                color: _failed ? AppColors.danger : AppColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 22),
          if (_failed) ...[
            Text(
              _failureMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.sans,
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            if (_errorCode != null && _errorCode!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.borderLight.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Ref: $_errorCode',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ] else ...[
            Row(
              children: [
                const Text(
                  'Upload progress',
                  style: TextStyle(
                    fontFamily: AppTheme.sans,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const Spacer(),
                Text(
                  '$_percent%',
                  style: const TextStyle(
                    fontFamily: AppTheme.sans,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.tealInk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: _percent / 100.0,
                minHeight: 8,
                backgroundColor: AppColors.infoTint,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.tealInk,
                ),
              ),
            ),
            const SizedBox(height: 24),
            ...List.generate(_checklist.length, (i) {
              final done = i < _checklistIndex;
              final current = i == _checklistIndex;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: done
                            ? AppColors.tealInk
                            : (current ? AppColors.infoTint : Colors.white),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: done || current
                              ? AppColors.tealInk
                              : AppColors.borderLight,
                        ),
                      ),
                      child: done
                          ? const Icon(
                              Icons.check,
                              size: 14,
                              color: Colors.white,
                            )
                          : (current
                              ? const Center(
                                  child: SizedBox(
                                    width: 10,
                                    height: 10,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                            AppColors.tealInk,
                                          ),
                                    ),
                                  ),
                                )
                              : null),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _checklist[i],
                      style: TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 13,
                        fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                        color: current
                            ? AppColors.navy
                            : (done
                                ? AppColors.navy
                                : AppColors.textMuted),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
