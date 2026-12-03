import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/utils/age_validation_utils.dart';
import 'package:sevanest_worker_app/core/utils/charge_basis.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

final onboardingRepositoryProvider = Provider<OnboardingRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final draftStorage = ref.watch(draftStorageProvider);
  return OnboardingRepositoryImpl(
    apiClient: apiClient,
    draftStorage: draftStorage,
  );
});

class OnboardingWizardState {
  const OnboardingWizardState({
    this.currentStep = 1,
    this.isLoading = false,
    this.isSubmittingVerification = false,
    this.isInitialLoading = false,
    this.isUploadingDocument = false,
    this.profile,
    this.verificationStatus,
    this.draftData = const {},
    this.photoPath,
    this.photoUrl,
    this.errorMessage,
    this.fieldErrors = const {},
    this.uploadProgress = 0.0,
    this.documents = const {},
  });

  final int currentStep; // 1: Photo, 2: KYC, 3: Address & Emergency, 4: References, 5: Roles & Languages, 6: Preferences, 7: Submitted
  final bool isLoading;
  final bool isSubmittingVerification;
  final bool isInitialLoading;
  final bool isUploadingDocument;
  final WorkerProfileModel? profile;
  final VerificationStatusModel? verificationStatus;
  final Map<String, dynamic> draftData;
  final String? photoPath;
  final String? photoUrl;
  final String? errorMessage;
  final Map<String, String> fieldErrors;
  final double uploadProgress;

  /// Strongly-typed map of independent document states, keyed by checkType
  /// ('IDENTITY', 'ADDRESS', 'POLICE_VERIFICATION', 'SKILL_CERTIFICATE', 'LICENSE', 'PREVIOUS_EMPLOYMENT').
  final Map<String, KycDocumentItemModel> documents;

  KycDocumentItemModel? getDocument(String checkType) =>
      documents[checkType.toUpperCase()];

  bool isDocumentUploaded(String checkType) {
    final ct = checkType.toUpperCase();
    final doc = documents[ct];
    if (doc != null && doc.isUploaded && doc.documentId != null && doc.documentId!.isNotEmpty) {
      return true;
    }
    // Also check verificationStatus directly from backend
    final chk = verificationStatus?.getCheck(ct);
    if (chk != null) {
      if (chk.isRejected || chk.isReverificationRequested) {
        return false;
      }
      if (chk.documents.any((d) => d.isUploadedOrSubmitted)) {
        return true;
      }
      final st = chk.status.toUpperCase();
      if (st == 'APPROVED' ||
          st == 'VERIFIED' ||
          st == 'SUBMITTED' ||
          st == 'IN_REVIEW') {
        return true;
      }
    }
    return false;
  }

  OnboardingWizardState copyWith({
    int? currentStep,
    bool? isLoading,
    bool? isSubmittingVerification,
    bool? isInitialLoading,
    bool? isUploadingDocument,
    WorkerProfileModel? profile,
    VerificationStatusModel? verificationStatus,
    Map<String, dynamic>? draftData,
    String? photoPath,
    String? photoUrl,
    String? errorMessage,
    Map<String, String>? fieldErrors,
    double? uploadProgress,
    Map<String, KycDocumentItemModel>? documents,
    bool clearError = false,
    bool clearFieldErrors = false,
    bool clearPhotoPath = false,
    bool clearPhotoUrl = false,
  }) {
    return OnboardingWizardState(
      currentStep: currentStep ?? this.currentStep,
      isLoading: isLoading ?? this.isLoading,
      isSubmittingVerification:
          isSubmittingVerification ?? this.isSubmittingVerification,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isUploadingDocument: isUploadingDocument ?? this.isUploadingDocument,
      profile: profile ?? this.profile,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      draftData: draftData ?? this.draftData,
      photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fieldErrors: clearFieldErrors ? const {} : (fieldErrors ?? this.fieldErrors),
      uploadProgress: uploadProgress ?? this.uploadProgress,
      documents: documents ?? this.documents,
    );
  }
}

class OnboardingNotifier extends Notifier<OnboardingWizardState> {
  Future<bool>? _inFlightSubmission;
  Future<void>? _inFlightInitialLoad;

  @override
  OnboardingWizardState build() {
    return const OnboardingWizardState();
  }

  void clearFieldError(String field) {
    if (!state.fieldErrors.containsKey(field)) return;
    final updated = Map<String, String>.from(state.fieldErrors)..remove(field);
    state = state.copyWith(fieldErrors: updated);
  }

  void clearErrors() {
    state = state.copyWith(errorMessage: null, clearError: true, clearFieldErrors: true);
  }

  void setFieldErrors(Map<String, String> errors) {
    state = state.copyWith(fieldErrors: errors);
  }

  Future<void> loadInitialProgress({bool silent = false}) async {
    if (_inFlightInitialLoad != null) {
      debugPrint('[ONBOARDING] loadInitialProgress already in-flight. Joining active future...');
      await _inFlightInitialLoad;
      return;
    }
    final future = _executeLoadInitialProgress(silent: silent);
    _inFlightInitialLoad = future;
    try {
      await future;
    } finally {
      _inFlightInitialLoad = null;
    }
  }

  Future<void> _executeLoadInitialProgress({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(
        isLoading: true,
        isInitialLoading: true,
        clearError: true,
      );
    }
    final repo = ref.read(onboardingRepositoryProvider);
    try {
      final draft = await repo.getDraft();

      WorkerProfileModel? profile;
      try {
        profile = await repo.getProfile();
      } on NotFoundFailure catch (e) {
        // Documented backend contract: new worker without a profile row yet (404 WORKER_PROFILE_NOT_FOUND).
        if (e.code == 'WORKER_PROFILE_NOT_FOUND' ||
            e.message.toLowerCase().contains('profile') ||
            e.message.toLowerCase().contains('worker') ||
            e.code == null) {
          profile = null;
        } else {
          rethrow;
        }
      } catch (e) {
        if (e.toString().contains('WORKER_PROFILE_NOT_FOUND')) {
          profile = null;
        } else {
          rethrow;
        }
      }

      VerificationStatusModel? status;
      try {
        status = await repo.getVerificationStatus();
      } catch (_) {
        status = null;
      }

      // Restore and synchronize all independent document records
      final Map<String, KycDocumentItemModel> docs = {};

      // 1. From draft['documents'] map if present
      if (draft != null && draft['documents'] is Map) {
        final rawDocs = draft['documents'] as Map;
        for (final entry in rawDocs.entries) {
          if (entry.value is Map) {
            final map = Map<String, dynamic>.from(entry.value as Map);
            final rawKey = entry.key.toString().toUpperCase();
            final normalizedKey =
                rawKey == 'DRIVING_LICENSE' ? 'LICENSE' : rawKey;
            docs[normalizedKey] = KycDocumentItemModel.fromJson({
              ...map,
              'checkType': normalizedKey,
            });
          }
        }
      }

      // 2. Migrate legacy single-key draft fields if not already in docs map
      // IDENTITY
      final aadhaarDocId = draft?['aadhaarDocId'] as String?;
      final aadhaarUploaded = (draft?['isAadhaarUploaded'] as bool?) ??
          (draft?['kycUploaded'] as bool?) ??
          false;
      final aadhaarFilePath = (draft?['aadhaarFilePath'] as String?) ??
          (draft?['kycFrontPath'] as String?);
      final aadhaarBackPath = draft?['kycBackPath'] as String?;
      final aadhaarFileName = draft?['aadhaarFileName'] as String?;
      final kycDocType = (draft?['kycDocumentType'] as String?) ?? 'aadhaar';
      if (!docs.containsKey('IDENTITY') &&
          (aadhaarUploaded || aadhaarDocId != null || aadhaarFilePath != null)) {
        docs['IDENTITY'] = KycDocumentItemModel(
          checkType: 'IDENTITY',
          documentType: kycDocType,
          documentId: (aadhaarDocId != null && aadhaarDocId != 'uploaded')
              ? aadhaarDocId
              : null,
          localFilePath: aadhaarFilePath,
          localBackPath: aadhaarBackPath,
          fileName: aadhaarFileName,
          status: aadhaarUploaded ? 'UPLOADED' : 'PENDING_UPLOAD',
          isUploaded: aadhaarUploaded,
        );
      }

      // ADDRESS
      final addressDocId = draft?['addressProofDocId'] as String?;
      final addressUploaded =
          (draft?['isAddressProofUploaded'] as bool?) ?? false;
      final addressFilePath = draft?['addressProofFilePath'] as String?;
      final addressFileName = draft?['addressProofFileName'] as String?;
      if (!docs.containsKey('ADDRESS') &&
          (addressUploaded || addressDocId != null || addressFilePath != null)) {
        docs['ADDRESS'] = KycDocumentItemModel(
          checkType: 'ADDRESS',
          documentId: addressDocId,
          localFilePath: addressFilePath,
          fileName: addressFileName,
          status: addressUploaded ? 'UPLOADED' : 'PENDING_UPLOAD',
          isUploaded: addressUploaded,
        );
      }

      // POLICE_VERIFICATION
      final policeDocId = draft?['policeDocId'] as String?;
      final policeUploaded = (draft?['isPoliceUploaded'] as bool?) ?? false;
      final policeFilePath = draft?['policeFilePath'] as String?;
      final policeFileName = draft?['policeFileName'] as String?;
      if (!docs.containsKey('POLICE_VERIFICATION') &&
          (policeUploaded || policeDocId != null || policeFilePath != null)) {
        docs['POLICE_VERIFICATION'] = KycDocumentItemModel(
          checkType: 'POLICE_VERIFICATION',
          documentId: policeDocId,
          localFilePath: policeFilePath,
          fileName: policeFileName,
          status: policeUploaded ? 'UPLOADED' : 'PENDING_UPLOAD',
          isUploaded: policeUploaded,
        );
      }

      // SKILL_CERTIFICATE
      final skillDocId = draft?['skillDocId'] as String?;
      final skillUploaded = (draft?['isSkillUploaded'] as bool?) ?? false;
      final skillFilePath = draft?['skillFilePath'] as String?;
      final skillFileName = draft?['skillFileName'] as String?;
      if (!docs.containsKey('SKILL_CERTIFICATE') &&
          (skillUploaded || skillDocId != null || skillFilePath != null)) {
        docs['SKILL_CERTIFICATE'] = KycDocumentItemModel(
          checkType: 'SKILL_CERTIFICATE',
          documentId: skillDocId,
          localFilePath: skillFilePath,
          fileName: skillFileName,
          status: skillUploaded ? 'UPLOADED' : 'PENDING_UPLOAD',
          isUploaded: skillUploaded,
        );
      }

      // PREVIOUS_EMPLOYMENT
      final refDocId = draft?['referenceDocDocId'] as String?;
      final refUploaded = (draft?['isReferenceDocUploaded'] as bool?) ?? false;
      final refFilePath = draft?['referenceDocPath'] as String?;
      final refFileName = draft?['referenceDocName'] as String?;
      if (!docs.containsKey('PREVIOUS_EMPLOYMENT') &&
          (refUploaded || refDocId != null || refFilePath != null)) {
        docs['PREVIOUS_EMPLOYMENT'] = KycDocumentItemModel(
          checkType: 'PREVIOUS_EMPLOYMENT',
          documentId: refDocId,
          localFilePath: refFilePath,
          fileName: refFileName,
          status: refUploaded ? 'UPLOADED' : 'PENDING_UPLOAD',
          isUploaded: refUploaded,
        );
      }

      // LICENSE (Driving Licence)
      final dlDocId = draft?['drivingLicenceDocId'] as String?;
      final dlUploaded = (draft?['isDrivingLicenceUploaded'] as bool?) ?? false;
      final dlFilePath = draft?['drivingLicencePath'] as String?;
      final dlFileName = draft?['drivingLicenceFileName'] as String?;
      if (!docs.containsKey('LICENSE') &&
          (dlUploaded || dlDocId != null || dlFilePath != null)) {
        docs['LICENSE'] = KycDocumentItemModel(
          checkType: 'LICENSE',
          documentId: dlDocId,
          localFilePath: dlFilePath,
          fileName: dlFileName,
          status: dlUploaded ? 'UPLOADED' : 'PENDING_UPLOAD',
          isUploaded: dlUploaded,
        );
      }

      // 3. Truthful synchronization with live backend verification status
      if (status != null && status.checks.isNotEmpty) {
        for (final chk in status.checks) {
          final ct = chk.checkType.toUpperCase();
          final latestDoc = chk.latestDocument;
          final isCheckActive = chk.isApproved || chk.isPendingReview;
          final existing = docs[ct];
          final sameDocId =
              latestDoc != null &&
              existing?.documentId != null &&
              latestDoc.id == existing!.documentId;
          final resolvedLocalPath = (latestDoc == null || sameDocId)
              ? existing?.localFilePath
              : null;
          final resolvedLocalBackPath = (latestDoc == null || sameDocId)
              ? existing?.localBackPath
              : null;
          final resolvedFileName =
              (latestDoc?.fileName != null &&
                  latestDoc!.fileName!.trim().isNotEmpty)
              ? latestDoc.fileName!.trim()
              : ((latestDoc == null || sameDocId) ? existing?.fileName : null);

          if (chk.isRejected || chk.isReverificationRequested) {
            docs[ct] = KycDocumentItemModel(
              checkType: ct,
              documentType: latestDoc?.documentType ?? existing?.documentType,
              documentId: latestDoc?.id ?? existing?.documentId,
              localFilePath: resolvedLocalPath,
              localBackPath: resolvedLocalBackPath,
              fileName: resolvedFileName,
              fileSizeBytes: latestDoc?.sizeBytes ??
                  (sameDocId ? existing.fileSizeBytes : null),
              contentType: latestDoc?.contentType ??
                  (sameDocId ? existing.contentType : null),
              status: chk.status.toUpperCase(),
              isUploaded: false,
              isDeferred: false,
              errorMessage: chk.effectiveRemark,
              documentNumber:
                  chk.maskedDocumentNumber ?? existing?.documentNumber,
              expiresOn: chk.documentExpiresOn ?? existing?.expiresOn,
              updatedAt:
                  latestDoc?.createdAt?.toIso8601String() ?? existing?.updatedAt,
            );
          } else if (latestDoc != null || isCheckActive) {
            docs[ct] = KycDocumentItemModel(
              checkType: ct,
              documentType: latestDoc?.documentType ?? existing?.documentType,
              documentId: latestDoc?.id ?? existing?.documentId,
              localFilePath: resolvedLocalPath,
              localBackPath: resolvedLocalBackPath,
              fileName: resolvedFileName,
              fileSizeBytes: latestDoc?.sizeBytes ??
                  (sameDocId ? existing.fileSizeBytes : null),
              contentType: latestDoc?.contentType ??
                  (sameDocId ? existing.contentType : null),
              status: isCheckActive ? chk.status.toUpperCase() : 'UPLOADED',
              isUploaded: true,
              isDeferred: false,
              documentNumber:
                  chk.maskedDocumentNumber ?? existing?.documentNumber,
              expiresOn: chk.documentExpiresOn ?? existing?.expiresOn,
              updatedAt:
                  latestDoc?.createdAt?.toIso8601String() ?? existing?.updatedAt,
            );
          } else if (existing != null) {
            // Backend reports NOT_SUBMITTED and no confirmed document exists
            docs[ct] = KycDocumentItemModel(
              checkType: ct,
              documentType: existing.documentType,
              documentId: null,
              localFilePath: existing.localFilePath,
              localBackPath: existing.localBackPath,
              fileName: existing.fileName,
              fileSizeBytes: existing.fileSizeBytes,
              contentType: existing.contentType,
              status: 'PENDING_UPLOAD',
              isUploaded: false,
              isDeferred: existing.isDeferred,
              errorMessage: existing.errorMessage,
              documentNumber: existing.documentNumber,
              expiresOn: existing.expiresOn,
            );
          }
        }
      }

      int calculatedStep = 1;
      if (profile?.onboardingStatus == 'SUBMITTED') {
        calculatedStep = 7;
      } else if (draft != null && draft['step'] != null) {
        calculatedStep = draft['step'] as int;
      } else if (profile != null) {
        if (profile.address == null) {
          calculatedStep = 3;
        } else if (profile.previousEmployer == null) {
          calculatedStep = 4;
        } else if (profile.languages.isEmpty) {
          calculatedStep = 5;
        } else {
          calculatedStep = 6;
        }
      }

      final mergedDraft = Map<String, dynamic>.from(draft ?? {});
      mergedDraft['documents'] =
          docs.map((k, v) => MapEntry(k, v.toJson()));
      _syncLegacyDraftDocFields(mergedDraft, docs);
      if (draft != null && status != null && status.checks.isNotEmpty) {
        await repo.saveDraft(mergedDraft);
      }

      String? remotePhotoUrl;
      try {
        remotePhotoUrl = await repo.getPhotoUrl();
      } catch (_) {}

      // Hydrate missing availability/preferences from live backend on fresh devices
      if (repo is OnboardingRepositoryImpl) {
        try {
          final backendAvail = await repo.fetchAvailability();
          if (backendAvail != null) {
            final eng = backendAvail['engagementPreference']?.toString();
            if (eng != null &&
                eng.isNotEmpty &&
                (mergedDraft['engagementPreference'] == null ||
                    mergedDraft['engagementPreference'].toString().isEmpty)) {
              mergedDraft['engagementPreference'] = eng;
            }
            if ((mergedDraft['areaIds'] as List?)?.isNotEmpty != true &&
                backendAvail['areas'] is List) {
              final rawAreas = backendAvail['areas'] as List;
              final ids = <String>[];
              final names = <String>[];
              for (final a in rawAreas) {
                if (a is Map) {
                  final id = (a['id'] ?? a['areaId'] ?? '').toString();
                  final name = (a['name'] ?? a['areaName'] ?? id).toString();
                  if (id.isNotEmpty) {
                    ids.add(id);
                    names.add(name);
                  }
                } else if (a != null) {
                  ids.add(a.toString());
                }
              }
              if (ids.isNotEmpty) {
                mergedDraft['areaIds'] = ids;
                if (names.isNotEmpty) mergedDraft['areas'] = names;
              }
            }
            if ((mergedDraft['timeWindows'] as List?)?.isNotEmpty != true &&
                backendAvail['timeWindows'] is List &&
                (backendAvail['timeWindows'] as List).isNotEmpty) {
              mergedDraft['timeWindows'] = backendAvail['timeWindows'];
            }
          }
        } catch (_) {}
      }

      // Hydrate profile-backed fields so a second device pre-populates reliably
      if (profile != null) {
        if ((profile.hasProfilePhoto ||
                (remotePhotoUrl != null && remotePhotoUrl.isNotEmpty)) &&
            mergedDraft['profilePhotoConfirmed'] != true) {
          mergedDraft['profilePhotoConfirmed'] = true;
        }
        if (remotePhotoUrl != null &&
            remotePhotoUrl.isNotEmpty &&
            mergedDraft['profilePhotoUrl'] == null) {
          mergedDraft['profilePhotoUrl'] = remotePhotoUrl;
        }
        if ((mergedDraft['name'] == null ||
                mergedDraft['name'].toString().trim().isEmpty) &&
            profile.name.trim().isNotEmpty &&
            profile.name.toLowerCase() != 'worker') {
          mergedDraft['name'] = profile.name.trim();
        }
        if (mergedDraft['dateOfBirth'] == null &&
            profile.dateOfBirth != null &&
            profile.dateOfBirth!.isNotEmpty) {
          mergedDraft['dateOfBirth'] = profile.dateOfBirth;
        }
        if (mergedDraft['gender'] == null &&
            profile.gender != null &&
            profile.gender!.isNotEmpty) {
          mergedDraft['gender'] = profile.gender;
        }
        if (mergedDraft['address'] == null && profile.address != null) {
          mergedDraft['address'] = profile.address!.toJson();
        }
        if (mergedDraft['emergencyContact'] == null &&
            profile.emergencyContact != null) {
          mergedDraft['emergencyContact'] = profile.emergencyContact!.toJson();
        }
        if (mergedDraft['previousEmployer'] == null &&
            profile.previousEmployer != null) {
          mergedDraft['previousEmployer'] = profile.previousEmployer!.toJson();
        }
        if ((mergedDraft['roleCategoryIds'] as List?)?.isNotEmpty != true &&
            profile.categoryIds.isNotEmpty) {
          mergedDraft['roleCategoryIds'] = profile.categoryIds;
        }
        if ((mergedDraft['languages'] as List?)?.isNotEmpty != true &&
            profile.languages.isNotEmpty) {
          mergedDraft['languages'] = profile.languages;
        }
        if (mergedDraft['experienceYears'] == null &&
            profile.experienceMonths != null) {
          mergedDraft['experienceYears'] = (profile.experienceMonths! / 12)
              .round();
        }
        if (mergedDraft['expectedSalary'] == null &&
            profile.expectedSalary != null) {
          mergedDraft['expectedSalary'] = profile.expectedSalary;
        }
        if (mergedDraft['salaryPeriod'] == null &&
            profile.salaryPeriod != null) {
          mergedDraft['salaryPeriod'] = profile.salaryPeriod;
          mergedDraft['salaryCadence'] =
              profile.chargeBasis?.cadenceLabel ?? profile.salaryPeriod;
        } else if (mergedDraft['salaryPeriod'] == null &&
            mergedDraft['salaryCadence'] != null) {
          final parsedBasis = ChargeBasis.tryParse(mergedDraft['salaryCadence']);
          if (parsedBasis != null) {
            mergedDraft['salaryPeriod'] = parsedBasis.apiValue;
          }
        }
      }

      final draftPhotoUrl = mergedDraft['profilePhotoUrl'] as String?;

      state = state.copyWith(
        profile: profile,
        verificationStatus: status,
        draftData: mergedDraft,
        photoPath: mergedDraft['profilePhotoPath'] as String?,
        photoUrl: remotePhotoUrl ?? draftPhotoUrl ?? state.photoUrl,
        currentStep: calculatedStep,
        documents: docs,
      );
    } catch (e) {
      state = state.copyWith(
        errorMessage: _userFriendlyErrorMessage(e),
      );
    } finally {
      state = state.copyWith(
        isLoading: false,
        isInitialLoading: false,
      );
    }
  }

  /// Keeps legacy top-level draft document keys aligned with synchronized server records
  /// so stale filenames/IDs from older submissions never resurface on refresh.
  void _syncLegacyDraftDocFields(
    Map<String, dynamic> draft,
    Map<String, KycDocumentItemModel> docs,
  ) {
    void syncKey(
      String checkType, {
      required String uploadedKey,
      required String docIdKey,
      required String nameKey,
      required String pathKey,
    }) {
      final item = docs[checkType];
      if (item == null) return;
      draft[uploadedKey] = item.isUploaded;
      if (item.documentId != null && item.documentId!.isNotEmpty) {
        draft[docIdKey] = item.documentId;
      } else {
        draft.remove(docIdKey);
      }
      if (item.fileName != null && item.fileName!.isNotEmpty) {
        draft[nameKey] = item.fileName;
      } else {
        draft.remove(nameKey);
      }
      if (item.localFilePath != null && item.localFilePath!.isNotEmpty) {
        draft[pathKey] = item.localFilePath;
      } else {
        draft.remove(pathKey);
      }
    }

    syncKey(
      'IDENTITY',
      uploadedKey: 'isAadhaarUploaded',
      docIdKey: 'aadhaarDocId',
      nameKey: 'aadhaarFileName',
      pathKey: 'aadhaarFilePath',
    );
    syncKey(
      'ADDRESS',
      uploadedKey: 'isAddressProofUploaded',
      docIdKey: 'addressProofDocId',
      nameKey: 'addressProofFileName',
      pathKey: 'addressProofFilePath',
    );
    syncKey(
      'POLICE_VERIFICATION',
      uploadedKey: 'isPoliceUploaded',
      docIdKey: 'policeDocId',
      nameKey: 'policeFileName',
      pathKey: 'policeFilePath',
    );
    syncKey(
      'SKILL_CERTIFICATE',
      uploadedKey: 'isSkillUploaded',
      docIdKey: 'skillDocId',
      nameKey: 'skillFileName',
      pathKey: 'skillFilePath',
    );
    syncKey(
      'PREVIOUS_EMPLOYMENT',
      uploadedKey: 'isReferenceDocUploaded',
      docIdKey: 'referenceDocDocId',
      nameKey: 'referenceDocName',
      pathKey: 'referenceDocPath',
    );
    syncKey(
      'LICENSE',
      uploadedKey: 'isDrivingLicenceUploaded',
      docIdKey: 'drivingLicenceDocId',
      nameKey: 'drivingLicenceFileName',
      pathKey: 'drivingLicencePath',
    );
  }

  /// Records an independent document upload and persists it to local draft
  /// without clearing or modifying any other document's state.
  Future<void> recordDocumentUpload({
    required String checkType,
    required String documentId,
    String? documentType,
    String? localFilePath,
    String? localBackPath,
    String? fileName,
    int? fileSizeBytes,
    String? contentType,
    String status = 'UPLOADED',
    bool isUploaded = true,
    bool isDeferred = false,
  }) async {
    final ct = checkType.toUpperCase();
    final existing = state.documents[ct];
    final updatedItem = KycDocumentItemModel(
      checkType: ct,
      documentType: documentType ?? existing?.documentType,
      documentId: documentId,
      localFilePath: localFilePath ?? existing?.localFilePath,
      localBackPath: localBackPath ?? existing?.localBackPath,
      fileName: fileName ?? existing?.fileName,
      fileSizeBytes: fileSizeBytes ?? existing?.fileSizeBytes,
      contentType: contentType ?? existing?.contentType,
      status: status,
      isUploaded: isUploaded,
      isDeferred: isDeferred,
      documentNumber: existing?.documentNumber,
      expiresOn: existing?.expiresOn,
      updatedAt: DateTime.now().toIso8601String(),
    );

    final updatedDocs = Map<String, KycDocumentItemModel>.from(state.documents);
    updatedDocs[ct] = updatedItem;

    final draftUpdates = <String, dynamic>{
      'documents': updatedDocs.map((k, v) => MapEntry(k, v.toJson())),
    };

    if (ct == 'IDENTITY') {
      draftUpdates['isAadhaarUploaded'] = isUploaded;
      draftUpdates['aadhaarStatus'] =
          isUploaded ? 'Uploaded & Confirmed' : status;
      draftUpdates['aadhaarDocId'] = documentId;
      if (fileName != null) draftUpdates['aadhaarFileName'] = fileName;
      if (localFilePath != null) {
        draftUpdates['aadhaarFilePath'] = localFilePath;
      }
      if (documentType != null) {
        draftUpdates['kycDocumentType'] = documentType;
      }
      draftUpdates['kycUploaded'] = isUploaded;
      if (localFilePath != null) {
        draftUpdates['kycFrontPath'] = localFilePath;
      }
      if (localBackPath != null) {
        draftUpdates['kycBackPath'] = localBackPath;
      }
    } else if (ct == 'ADDRESS') {
      draftUpdates['isAddressProofUploaded'] = isUploaded;
      draftUpdates['addressProofStatus'] =
          isUploaded ? 'Uploaded & Confirmed' : status;
      draftUpdates['addressProofDocId'] = documentId;
      if (fileName != null) draftUpdates['addressProofFileName'] = fileName;
      if (localFilePath != null) {
        draftUpdates['addressProofFilePath'] = localFilePath;
      }
    } else if (ct == 'POLICE_VERIFICATION') {
      draftUpdates['isPoliceUploaded'] = isUploaded;
      draftUpdates['policeStatus'] =
          isUploaded ? 'Uploaded & Confirmed' : status;
      draftUpdates['policeDocId'] = documentId;
      if (fileName != null) draftUpdates['policeFileName'] = fileName;
      if (localFilePath != null) {
        draftUpdates['policeFilePath'] = localFilePath;
      }
    } else if (ct == 'SKILL_CERTIFICATE') {
      draftUpdates['isSkillUploaded'] = isUploaded;
      draftUpdates['skillStatus'] =
          isUploaded ? 'Uploaded & Confirmed' : status;
      draftUpdates['skillDocId'] = documentId;
      if (fileName != null) draftUpdates['skillFileName'] = fileName;
      if (localFilePath != null) {
        draftUpdates['skillFilePath'] = localFilePath;
      }
    } else if (ct == 'PREVIOUS_EMPLOYMENT') {
      draftUpdates['isReferenceDocUploaded'] = isUploaded;
      draftUpdates['referenceDocStatus'] =
          isUploaded ? 'Uploaded & Confirmed' : status;
      draftUpdates['referenceDocDocId'] = documentId;
      if (fileName != null) draftUpdates['referenceDocName'] = fileName;
      if (localFilePath != null) {
        draftUpdates['referenceDocPath'] = localFilePath;
      }
    } else if (ct == 'LICENSE') {
      draftUpdates['isDrivingLicenceUploaded'] = isUploaded;
      draftUpdates['drivingLicenceStatus'] =
          isUploaded ? 'Uploaded & Confirmed' : status;
      draftUpdates['drivingLicenceDocId'] = documentId;
      if (fileName != null) draftUpdates['drivingLicenceFileName'] = fileName;
      if (localFilePath != null) {
        draftUpdates['drivingLicencePath'] = localFilePath;
      }
    }

    final mergedDraft = Map<String, dynamic>.from(state.draftData)
      ..addAll(draftUpdates);
    state = state.copyWith(
      documents: updatedDocs,
      draftData: mergedDraft,
    );
    final repo = ref.read(onboardingRepositoryProvider);
    await repo.saveDraft(mergedDraft);
  }

  /// High-level upload and confirmation pipeline. Reads bytes, uploads to
  /// presigned storage, confirms upload with backend, and stores isolated state.
  Future<KycDocumentItemModel> uploadDocumentFile({
    required String checkType,
    required String filePath,
    String? documentType,
    String? fileName,
    String? backPath,
  }) async {
    final ct = checkType.toUpperCase();
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('Selected file does not exist on device.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      throw Exception(
        'File size exceeds 5MB limit. Please choose a smaller photo or document.',
      );
    }

    final resolvedFileName = fileName ?? file.uri.pathSegments.last;
    final ext = resolvedFileName.toLowerCase();
    final contentType = ext.endsWith('.pdf')
        ? 'application/pdf'
        : (ext.endsWith('.png') ? 'image/png' : 'image/jpeg');

    final repo = ref.read(onboardingRepositoryProvider);
    String? docId;
    bool isDeferred = false;

    try {
      final instruction = await repo.requestDocumentUpload(
        checkType: ct,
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
                  uploadErr.message
                      .toLowerCase()
                      .contains('submit your profile'));

      if (!isProfileSubmitPrecondition) {
        rethrow;
      }

      isDeferred = true;
      debugPrint(
        '[KYC] Document $ct saved locally. Backend requires profile submission first, will upload on submit: $uploadErr',
      );
    }

    await recordDocumentUpload(
      checkType: ct,
      documentId: docId ?? 'draft_${DateTime.now().millisecondsSinceEpoch}',
      documentType: documentType,
      localFilePath: filePath,
      localBackPath: backPath,
      fileName: resolvedFileName,
      fileSizeBytes: bytes.length,
      contentType: contentType,
      status: isDeferred ? 'PENDING_SUBMIT' : 'UPLOADED',
      isUploaded: true,
      isDeferred: isDeferred,
    );

    return state.documents[ct]!;
  }

  void goToStep(int step) {
    state = state.copyWith(currentStep: step);
    _saveDraftStep(step);
  }

  Future<void> saveStepDraft(
    Map<String, dynamic> stepData, {
    int? nextStep,
  }) async {
    final merged = Map<String, dynamic>.from(state.draftData)..addAll(stepData);
    if (nextStep != null) {
      merged['step'] = nextStep;
    }
    final nextPhotoPath = stepData.containsKey('profilePhotoPath')
        ? stepData['profilePhotoPath'] as String?
        : state.photoPath;
    final nextPhotoUrl = stepData.containsKey('profilePhotoUrl')
        ? stepData['profilePhotoUrl'] as String?
        : state.photoUrl;
    state = state.copyWith(
      draftData: merged,
      photoPath: nextPhotoPath,
      clearPhotoPath:
          stepData.containsKey('profilePhotoPath') &&
          (nextPhotoPath == null || nextPhotoPath.trim().isEmpty),
      photoUrl: nextPhotoUrl,
      clearPhotoUrl:
          stepData.containsKey('profilePhotoUrl') &&
          (nextPhotoUrl == null || nextPhotoUrl.trim().isEmpty),
      currentStep: nextStep ?? state.currentStep,
    );
    final repo = ref.read(onboardingRepositoryProvider);
    await repo.saveDraft(merged);
  }

  Future<void> _saveDraftStep(int step) async {
    final merged = Map<String, dynamic>.from(state.draftData);
    merged['step'] = step;
    final repo = ref.read(onboardingRepositoryProvider);
    await repo.saveDraft(merged);
  }

  /// Persists the personal-details step. Name is a documented backend field;
  static String mapGenderToBackend(String raw) {
    final clean = raw.trim().toUpperCase().replaceAll(' ', '_');
    switch (clean) {
      case 'FEMALE':
        return 'FEMALE';
      case 'MALE':
        return 'MALE';
      case 'OTHER':
        return 'OTHER';
      case 'PREFER_NOT_TO_SAY':
        return 'PREFER_NOT_TO_SAY';
      default:
        return clean;
    }
  }

  static String mapGenderFromBackend(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final clean = raw.trim().toUpperCase().replaceAll(' ', '_');
    switch (clean) {
      case 'FEMALE':
        return 'Female';
      case 'MALE':
        return 'Male';
      case 'OTHER':
        return 'Other';
      case 'PREFER_NOT_TO_SAY':
        return 'Prefer not to say';
      default:
        return raw;
    }
  }

  /// Saves Date of Birth, Gender, and Full Name to backend and local draft.
  Future<bool> savePersonalDetails({
    required String fullName,
    required String dateOfBirth,
    required String gender,
  }) async {
    if (state.isLoading) return false;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearFieldErrors: true,
    );

    final backendGender = mapGenderToBackend(gender);
    final trimmedDob = dateOfBirth.trim();
    final trimmedName = fullName.trim();

    final dobError = AgeValidationUtils.validateDateOfBirthString(trimmedDob);
    if (dobError != null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: dobError,
        fieldErrors: {'dateOfBirth': dobError},
      );
      return false;
    }

    final stepData = <String, dynamic>{
      'name': trimmedName,
      'dateOfBirth': trimmedDob,
      'gender': backendGender,
    };
    await saveStepDraft(stepData, nextStep: 4);

    final repo = ref.read(onboardingRepositoryProvider);
    try {
      if (state.profile == null) {
        await repo.createProfile(
          name: trimmedName,
          dateOfBirth: trimmedDob,
          gender: backendGender,
        );
      }
      await repo.updateProfileStep(
        stepData,
        defaultName: trimmedName,
      );
      final updatedProfile = await repo.getProfile();
      final effectiveProfile = updatedProfile ??
          (state.profile != null
              ? state.profile!.copyWith(
                  name: trimmedName,
                  dateOfBirth: trimmedDob,
                  gender: backendGender,
                )
              : WorkerProfileModel(
                  name: trimmedName,
                  dateOfBirth: trimmedDob,
                  gender: backendGender,
                ));
      state = state.copyWith(
        isLoading: false,
        profile: effectiveProfile,
        currentStep: 4,
      );
      return true;
    } catch (e) {
      final fieldErrors =
          e is ValidationFailure ? e.fieldErrors : const <String, String>{};
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
        fieldErrors: fieldErrors,
      );
      return false;
    }
  }

  Future<bool> saveAddressAndEmergencyContact({
    String? fullName,
    required String line,
    required String area,
    required String city,
    required String pincode,
    required String emergencyName,
    required String emergencyPhone,
  }) async {
    if (state.isLoading) return false;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearFieldErrors: true,
    );

    // Preserve entered form values locally first so user input is never lost
    final addressMap = {
      'line': line,
      'area': area,
      'city': city,
      'pincode': pincode,
    };
    final emergencyMap = {'name': emergencyName, 'mobile': emergencyPhone};
    final stepData = <String, dynamic>{
      if (fullName != null && fullName.trim().isNotEmpty)
        'name': fullName.trim(),
      'address': addressMap,
      'emergencyContact': emergencyMap,
    };
    await saveStepDraft(stepData);

    final repo = ref.read(onboardingRepositoryProvider);
    try {
      final resolvedName = (fullName != null && fullName.trim().isNotEmpty)
          ? fullName.trim()
          : (state.draftData['name'] as String?)?.trim().isNotEmpty == true
          ? (state.draftData['name'] as String).trim()
          : (state.profile?.name.trim().isNotEmpty == true
                ? state.profile!.name.trim()
                : 'Worker');

      // If the profile does not exist yet on backend, initialize it via documented POST endpoint
      if (state.profile == null) {
        await repo.createProfile(name: resolvedName);
      }

      await repo.updateProfileStep(stepData, defaultName: resolvedName);

      final updatedProfile = await repo.getProfile();

      await saveStepDraft(stepData, nextStep: 4);

      state = state.copyWith(
        isLoading: false,
        profile: updatedProfile ?? state.profile,
        currentStep: 4,
      );
      return true;
    } catch (e) {
      final fieldErrors =
          e is ValidationFailure ? e.fieldErrors : const <String, String>{};
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
        fieldErrors: fieldErrors,
      );
      return false;
    }
  }

  Future<bool> updateEmergencyContact({
    required String name,
    required String mobile,
  }) async {
    final cleanName = name.trim();
    final cleanMobile = PhoneNumberUtils.normalize(mobile);
    state = state.copyWith(clearError: true);
    final repo = ref.read(onboardingRepositoryProvider);
    try {
      await repo.updateProfileStep({
        'emergencyContact': {'name': cleanName, 'mobile': cleanMobile},
      });
      await saveStepDraft({
        'emergencyName': cleanName,
        'emergencyMobile': cleanMobile,
        'emergencyContact': {'name': cleanName, 'mobile': cleanMobile},
      });
      final updatedProfile = await repo.getProfile();
      if (!ref.mounted) return false;
      if (updatedProfile != null) {
        state = state.copyWith(profile: updatedProfile);
      }
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(errorMessage: _userFriendlyErrorMessage(e));
      return false;
    }
  }

  Future<bool> savePreviousEmployer({
    required String name,
    required String phone,
    String? relationship,
  }) async {
    if (state.isLoading) return false;

    final rel = relationship ?? 'Previous employer';
    await saveStepDraft({
      'previousEmployer': {'name': name, 'mobile': phone, 'relationship': rel},
    });

    state = state.copyWith(isLoading: true, clearError: true);
    final repo = ref.read(onboardingRepositoryProvider);
    try {
      await repo.updateProfileStep({
        'previousEmployer': {'name': name, 'mobile': phone},
      });

      try {
        await repo.setReferences([
          {'name': name, 'mobile': phone, 'relationship': rel},
        ]);
      } catch (refErr) {
        debugPrint('[ONBOARDING] References endpoint sync notice: $refErr');
      }

      await saveStepDraft({
        'previousEmployer': {
          'name': name,
          'mobile': phone,
          'relationship': rel,
        },
      }, nextStep: 5);

      final updatedProfile = await repo.getProfile();

      state = state.copyWith(
        isLoading: false,
        profile: updatedProfile ?? state.profile,
        currentStep: 5,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> saveRolesAndLanguages({
    required List<String> roleCategoryIds,
    required List<String> languageCodes,
    required int experienceYears,
    String? preferredLanguageCode,
  }) async {
    if (state.isLoading) return false;

    await saveStepDraft({
      'roleCategoryIds': roleCategoryIds,
      'languages': languageCodes,
      'preferredLanguage':
          preferredLanguageCode ??
          (languageCodes.isNotEmpty ? languageCodes.first : 'hi'),
      'experienceYears': experienceYears,
    });

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearFieldErrors: true,
    );
    final repo = ref.read(onboardingRepositoryProvider);
    try {
      final preferred =
          preferredLanguageCode ??
          (languageCodes.isNotEmpty ? languageCodes.first : 'hi');
      await repo.updateProfileStep({
        'experienceMonths': experienceYears * 12,
        'languages': languageCodes,
        'preferredLanguage': preferred,
      });

      final validRoleCategoryIds = roleCategoryIds
          .where((id) =>
              RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(id) ||
              RegExp(r'^cat-\d+$').hasMatch(id) ||
              !id.startsWith('cat-'))
          .toList();
      if (validRoleCategoryIds.isNotEmpty) {
        await repo.updateRoles(validRoleCategoryIds);
      }

      await saveStepDraft({
        'roleCategoryIds': roleCategoryIds,
        'languages': languageCodes,
        'preferredLanguage': preferred,
        'experienceYears': experienceYears,
      }, nextStep: 6);

      final updatedProfile = await repo.getProfile();

      state = state.copyWith(
        isLoading: false,
        profile: updatedProfile ?? state.profile,
        currentStep: 6,
      );
      return true;
    } catch (e) {
      final fieldErrors =
          e is ValidationFailure ? e.fieldErrors : const <String, String>{};
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
        fieldErrors: fieldErrors,
      );
      return false;
    }
  }

  /// Step: work-profile. Persists service categories only.
  Future<bool> saveServiceRoles({
    required List<String> roleCategoryIds,
    required List<String> roleNames,
  }) async {
    if (state.isLoading) return false;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearFieldErrors: true,
    );
    await saveStepDraft({
      'roles': roleNames,
      'roleCategoryIds': roleCategoryIds,
    });

    final repo = ref.read(onboardingRepositoryProvider);
    try {
      await repo.updateRoles(roleCategoryIds);
      final updatedProfile = await repo.getProfile();
      state = state.copyWith(
        isLoading: false,
        profile: updatedProfile ?? state.profile,
      );
      return true;
    } catch (e) {
      final fieldErrors =
          e is ValidationFailure ? e.fieldErrors : const <String, String>{};
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
        fieldErrors: fieldErrors,
      );
      return false;
    }
  }

  /// Step: work-experience. Persists experience months and languages.
  Future<bool> saveExperienceAndLanguages({
    required List<String> languageCodes,
    required int experienceYears,
    String? preferredLanguageCode,
  }) async {
    if (state.isLoading) return false;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearFieldErrors: true,
    );
    final preferred = preferredLanguageCode ??
        (languageCodes.isNotEmpty ? languageCodes.first : 'en');
    await saveStepDraft({
      'languages': languageCodes,
      'preferredLanguage': preferred,
      'experienceYears': experienceYears,
    });

    final repo = ref.read(onboardingRepositoryProvider);
    try {
      await repo.updateProfileStep({
        'experienceMonths': experienceYears * 12,
        'languages': languageCodes.isEmpty ? ['en'] : languageCodes,
        'preferredLanguage': preferred,
      });
      final updatedProfile = await repo.getProfile();
      state = state.copyWith(
        isLoading: false,
        profile: updatedProfile ?? state.profile,
      );
      return true;
    } catch (e) {
      final fieldErrors =
          e is ValidationFailure ? e.fieldErrors : const <String, String>{};
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
        fieldErrors: fieldErrors,
      );
      return false;
    }
  }

  /// Step: work-preferences. Persists engagement preference and areas.
  Future<bool> saveWorkPreferences({
    required String engagementPreference,
    required List<String> areaIds,
    required List<String> areaNames,
  }) async {
    if (state.isLoading) return false;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearFieldErrors: true,
    );
    await saveStepDraft({
      'engagementPreference': engagementPreference,
      'areaIds': areaIds,
      'areas': areaNames,
    });

    final repo = ref.read(onboardingRepositoryProvider);
    try {
      await repo.updateAvailability(
        engagementPreference: engagementPreference,
        areaIds: areaIds.isNotEmpty ? areaIds : null,
      );
      final updatedProfile = await repo.getProfile();
      state = state.copyWith(
        isLoading: false,
        profile: updatedProfile ?? state.profile,
      );
      return true;
    } catch (e) {
      final fieldErrors =
          e is ValidationFailure ? e.fieldErrors : const <String, String>{};
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
        fieldErrors: fieldErrors,
      );
      return false;
    }
  }

  /// Step: availability. Persists shifts, working days and expected payout.
  Future<bool> saveAvailability({
    required List<String> shifts,
    required List<String> days,
    required String salaryCadence,
    required int expectedSalary,
    required List<Map<String, dynamic>> timeWindows,
  }) async {
    if (state.isLoading) return false;

    final basis = ChargeBasis.tryParse(salaryCadence);
    if (basis == null || expectedSalary <= 0) {
      state = state.copyWith(
        errorMessage: basis == null
            ? 'Please select Daily, Hourly, or Monthly charge basis.'
            : 'Please enter a valid positive charge amount in ₹.',
        fieldErrors: {
          if (basis == null)
            'salaryPeriod': 'Select Daily, Hourly, or Monthly basis',
          if (expectedSalary <= 0)
            'expectedSalary': 'Enter a positive amount in ₹',
        },
      );
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearFieldErrors: true,
    );
    await saveStepDraft({
      'shifts': shifts,
      'days': days,
      'salaryCadence': basis.cadenceLabel,
      'salaryPeriod': basis.apiValue,
      'expectedSalary': expectedSalary,
      'timeWindows': timeWindows,
    });

    final repo = ref.read(onboardingRepositoryProvider);
    try {
      await repo.updateProfileStep({'expectedSalary': expectedSalary});
      await repo.updateAvailability(timeWindows: timeWindows);
      final updatedProfile = await repo.getProfile();
      state = state.copyWith(
        isLoading: false,
        profile: updatedProfile ?? state.profile,
      );
      return true;
    } catch (e) {
      final fieldErrors =
          e is ValidationFailure ? e.fieldErrors : const <String, String>{};
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
        fieldErrors: fieldErrors,
      );
      return false;
    }
  }

  Future<bool> savePreferences({
    required String engagementPreference,
    required int expectedSalary,
    required List<String> areaIds,
    List<String>? areaNames,
    List<Map<String, dynamic>>? timeWindows,
    String? salaryPeriod,
  }) async {
    if (state.isLoading) return false;
    if (expectedSalary <= 0) {
      state = state.copyWith(
        errorMessage: 'Please enter a valid positive charge amount in ₹.',
        fieldErrors: const {'expectedSalary': 'Enter a positive amount in ₹'},
      );
      return false;
    }

    final basis = ChargeBasis.tryParse(salaryPeriod);

    debugPrint(
      '[ONBOARDING] savePreferences started: engagement=$engagementPreference, salary=$expectedSalary, basis=${basis?.apiValue}, areas=${areaIds.length}',
    );

    final resolvedWindows =
        timeWindows ??
        [
          {'start': '08:00', 'end': '18:00'},
        ];

    await saveStepDraft({
      'engagementPreference': engagementPreference,
      'expectedSalary': expectedSalary,
      if (basis != null) ...{
        'salaryPeriod': basis.apiValue,
        'salaryCadence': basis.cadenceLabel,
      },
      'areaIds': areaIds,
      if (areaNames != null) ...{'areas': areaNames},
      'timeWindows': resolvedWindows,
    });

    state = state.copyWith(isLoading: true, clearError: true);
    final repo = ref.read(onboardingRepositoryProvider);
    try {
      debugPrint(
        '[ONBOARDING] savePreferences: updating profile expectedSalary...',
      );
      await repo.updateProfileStep({'expectedSalary': expectedSalary});

      debugPrint('[ONBOARDING] savePreferences: updating availability...');
      await repo.updateAvailability(
        engagementPreference: engagementPreference,
        areaIds: areaIds.isNotEmpty ? areaIds : null,
        timeWindows: resolvedWindows,
      );

      final updatedProfile = await repo.getProfile();

      state = state.copyWith(
        isLoading: false,
        profile: updatedProfile ?? state.profile,
      );
      debugPrint('[ONBOARDING] savePreferences completed successfully');
      return true;
    } catch (e) {
      debugPrint('[ONBOARDING] savePreferences failed: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
      );
      return false;
    }
  }

  /// Ensures that the worker's profile is in SUBMITTED state on the backend.
  /// Uses a shared in-flight Future to prevent duplicate submissions and concurrency conflicts.
  Future<bool> ensureProfileSubmitted() async {
    if (_inFlightSubmission != null) {
      debugPrint('[ONBOARDING] ensureProfileSubmitted: submission already in-flight. Joining active future...');
      return await _inFlightSubmission!;
    }
    if (_inFlightInitialLoad != null) {
      debugPrint('[ONBOARDING] ensureProfileSubmitted: initial progress load in-flight. Awaiting...');
      try {
        await _inFlightInitialLoad;
      } catch (_) {}
    }

    final future = _executeEnsureProfileSubmitted();
    _inFlightSubmission = future;
    try {
      return await future;
    } finally {
      _inFlightSubmission = null;
    }
  }

  Future<bool> _executeEnsureProfileSubmitted() async {
    state = state.copyWith(
      isLoading: true,
      isSubmittingVerification: true,
      clearError: true,
    );
    final repo = ref.read(onboardingRepositoryProvider);

    try {
      // 1. Inspect truthful backend profile status first
      WorkerProfileModel? currentProfile;
      try {
        currentProfile = await repo.getProfile();
      } catch (_) {
        currentProfile = state.profile;
      }

      if (currentProfile?.onboardingStatus?.toUpperCase() == 'SUBMITTED') {
        debugPrint('[ONBOARDING] ensureProfileSubmitted: Profile is ALREADY SUBMITTED on backend.');
        state = state.copyWith(
          profile: currentProfile,
          currentStep: 7,
        );
        return true;
      }

      // 2. Resolve prerequisites from draft
      final draft = state.draftData;

      // Validate dateOfBirth and minimum age 18 before submission
      final effectiveDob = (draft['dateOfBirth'] as String?)?.trim() ??
          currentProfile?.dateOfBirth?.trim();
      final dobError = AgeValidationUtils.validateDateOfBirthString(
        effectiveDob,
        isRequired: true,
      );
      if (dobError != null) {
        debugPrint(
          '[ONBOARDING] ensureProfileSubmitted: Age validation blocked submission: $dobError',
        );
        state = state.copyWith(
          errorMessage: dobError,
          fieldErrors: {'dateOfBirth': dobError},
        );
        return false;
      }

      // 2a. Basic worker profile with name
      if (currentProfile == null) {
        final workerName = (draft['name'] as String?)?.trim().isNotEmpty == true
            ? (draft['name'] as String).trim()
            : 'Worker';
        debugPrint('[ONBOARDING] ensureProfileSubmitted: createProfile name=$workerName');
        await repo.createProfile(name: workerName);
        try {
          currentProfile = await repo.getProfile();
        } catch (_) {}
      }

      // 2b. Address & Emergency Contact
      if (draft['address'] != null || draft['emergencyContact'] != null) {
        final profilePatch = <String, dynamic>{};
        if (draft['name'] != null) profilePatch['name'] = draft['name'];
        if (draft['address'] != null) profilePatch['address'] = draft['address'];
        if (draft['emergencyContact'] != null) {
          profilePatch['emergencyContact'] = draft['emergencyContact'];
        }
        if (draft['previousEmployer'] != null) {
          profilePatch['previousEmployer'] = draft['previousEmployer'];
        }
        if (profilePatch.isNotEmpty) {
          try {
            await repo.updateProfileStep(profilePatch);
          } catch (e) {
            debugPrint('[ONBOARDING] address/emergencyContact sync note: $e');
          }
        }
      }

      // 2c. Service Categories
      final draftCategories = draft['roleCategoryIds'];
      List<String> categoryIds = [];
      if (draftCategories is List && draftCategories.isNotEmpty) {
        categoryIds = draftCategories.map((e) => e.toString()).toList();
      }
      if (categoryIds.isEmpty && currentProfile != null && currentProfile.categoryIds.isNotEmpty) {
        categoryIds = currentProfile.categoryIds;
      }
      var validCategoryIds = categoryIds
          .where((id) => RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(id))
          .toList();
      if (validCategoryIds.isEmpty) {
        try {
          final categories = await repo.getServiceCategories();
          if (categories.isNotEmpty) {
            validCategoryIds = categories
                .map((c) => c['id']?.toString() ?? '')
                .where((id) => RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(id))
                .toList();
          }
        } catch (e) {
          debugPrint('[ONBOARDING] getServiceCategories note: $e');
        }
      }

      if (validCategoryIds.isNotEmpty) {
        await repo.updateRoles(validCategoryIds);
      }

      // 2d. Availability Areas and Time Windows
      final draftAreas = draft['areaIds'];
      List<String> areaIdsList = [];
      if (draftAreas is List && draftAreas.isNotEmpty) {
        areaIdsList = draftAreas.map((e) => e.toString()).toList();
      }
      if (areaIdsList.isEmpty) {
        try {
          final availableAreas = await repo.getServiceAreas();
          if (availableAreas.isNotEmpty) {
            areaIdsList = availableAreas
                .map((a) => a['id']?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toList();
          }
        } catch (e) {
          debugPrint('[ONBOARDING] getServiceAreas note: $e');
        }
      }

      if (areaIdsList.isEmpty) {
        throw Exception(
          'Service areas are required for submission but could not be resolved. Please re-select your service areas.',
        );
      }

      final draftWindows = draft['timeWindows'];
      List<Map<String, dynamic>> timeWindows = [
        {'start': '08:00', 'end': '18:00'},
      ];
      if (draftWindows is List && draftWindows.isNotEmpty) {
        timeWindows = draftWindows.cast<Map<String, dynamic>>();
      }

      final engagement = draft['engagementPreference'] as String? ?? 'FULL_TIME';

      await repo.updateAvailability(
        engagementPreference: engagement,
        areaIds: areaIdsList,
        timeWindows: timeWindows,
      );

      // 2e. Profile Experience & Languages
      final draftExp = draft['experienceYears'] ?? 3;
      final expYears = (draftExp is num) ? draftExp.toInt() : 3;
      final expMonths = expYears * 12;

      final draftSalary = draft['expectedSalary'];
      final parsedDraftSalary = (draftSalary is num)
          ? draftSalary.toInt()
          : int.tryParse(draftSalary?.toString() ?? '');
      final rawProfileSalary = currentProfile?.expectedSalary;
      final parsedProfileSalary = (rawProfileSalary is num)
          ? rawProfileSalary.toInt()
          : int.tryParse(rawProfileSalary?.toString() ?? '');
      final int? salaryVal = (parsedDraftSalary != null && parsedDraftSalary > 0)
          ? parsedDraftSalary
          : ((parsedProfileSalary != null && parsedProfileSalary > 0)
              ? parsedProfileSalary
              : null);

      final profilePatch = <String, dynamic>{
        'experience': expMonths,
        'experienceMonths': expMonths,
        'experienceYears': expYears,
        'languages': ['en'],
        'preferredLanguage': 'en',
        'expectedSalary': ?salaryVal,
        'engagementPreference': engagement,
      };

      try {
        await repo.updateProfileStep(profilePatch);
      } catch (e) {
        debugPrint('[ONBOARDING] profile patch note: $e');
      }

      // 3. Submit profile for verification
      final submissionPayload = <String, dynamic>{
        if (categoryIds.isNotEmpty) ...{
          'categories': categoryIds,
          'categoryIds': categoryIds,
        },
        'languages': ['en'],
        'preferredLanguage': 'en',
        'experience': expMonths,
        'experienceMonths': expMonths,
        'experienceYears': expYears,
        if (areaIdsList.isNotEmpty) ...{
          'areas': areaIdsList,
          'areaIds': areaIdsList,
        },
        'timeWindows': timeWindows,
        'expectedSalary': ?salaryVal,
        'engagementPreference': engagement,
      };

      debugPrint('[ONBOARDING] Submitting profile to POST /api/v1/workers/me/submit...');
      await repo.submitProfileForVerification(submissionPayload);

      // 4. Refresh profile state
      WorkerProfileModel? verifiedProfile;
      try {
        verifiedProfile = await repo.getProfile();
      } catch (_) {}

      final effectiveProfile = (verifiedProfile != null)
          ? (verifiedProfile.onboardingStatus == 'DRAFT'
              ? verifiedProfile.copyWith(onboardingStatus: 'SUBMITTED')
              : verifiedProfile)
          : currentProfile?.copyWith(onboardingStatus: 'SUBMITTED');

      state = state.copyWith(
        profile: effectiveProfile ?? currentProfile,
        currentStep: 7,
      );

      return true;
    } catch (e) {
      debugPrint('[ONBOARDING] ensureProfileSubmitted caught exception: $e');
      state = state.copyWith(
        errorMessage: _userFriendlyErrorMessage(e),
      );
      return false;
    } finally {
      state = state.copyWith(
        isLoading: false,
        isSubmittingVerification: false,
      );
    }
  }

  /// High-level onboarding and verification check submission pipeline.
  /// Awaits any in-flight submission to prevent duplicate requests or skipped submissions.
  Future<bool> submitVerification() async {
    if (_inFlightSubmission != null) {
      debugPrint('[ONBOARDING] submitVerification already in-flight. Awaiting shared future...');
      return await _inFlightSubmission!;
    }
    if (_inFlightInitialLoad != null) {
      debugPrint('[ONBOARDING] submitVerification: initial load in-flight. Awaiting...');
      try {
        await _inFlightInitialLoad;
      } catch (_) {}
    }

    final future = _executeSubmitVerification();
    _inFlightSubmission = future;
    try {
      return await future;
    } finally {
      _inFlightSubmission = null;
    }
  }

  Future<bool> _executeSubmitVerification() async {
    debugPrint('[ONBOARDING] submitVerification started');
    state = state.copyWith(
      isLoading: true,
      isSubmittingVerification: true,
      clearError: true,
    );
    final repo = ref.read(onboardingRepositoryProvider);

    try {
      // 1. Ensure profile is submitted first
      final profileSubmitted = await _executeEnsureProfileSubmitted();
      if (!profileSubmitted) {
        debugPrint('[ONBOARDING] submitVerification: Profile submission precondition failed.');
        return false;
      }

      final draft = state.draftData;

      // 2. Upload any deferred draft documents now that profile is officially SUBMITTED
      Future<void> uploadDeferredDocIfNeeded(
        String checkType,
        String? filePath,
        String? fileName,
        String? docId,
      ) async {
        if (docId != null && docId.isNotEmpty) return;
        if (filePath == null || filePath.isEmpty) return;
        try {
          if (!kIsWeb) {
            final file = File(filePath);
            if (!await file.exists()) return;
            final bytes = await file.readAsBytes();
            final ext = (fileName ?? filePath).toLowerCase();
            final contentType = ext.endsWith('.pdf')
                ? 'application/pdf'
                : (ext.endsWith('.png') ? 'image/png' : 'image/jpeg');

            final instruction = await repo.requestDocumentUpload(
              checkType: checkType,
              contentType: contentType,
              sizeBytes: bytes.length,
            );
            await repo.uploadDocumentFile(
              uploadUrl: instruction.uploadUrl,
              httpMethod: instruction.httpMethod,
              fileBytes: bytes,
              contentType: instruction.contentType,
            );
            await repo.confirmDocumentUpload(instruction.documentId);
            debugPrint(
              '[ONBOARDING] Uploaded deferred $checkType document: ${instruction.documentId}',
            );
          }
        } catch (e) {
          debugPrint('[ONBOARDING] Notice on deferred $checkType upload: $e');
        }
      }

      await uploadDeferredDocIfNeeded(
        'IDENTITY',
        state.documents['IDENTITY']?.localFilePath ??
            draft['aadhaarFilePath'] as String?,
        state.documents['IDENTITY']?.fileName ??
            draft['aadhaarFileName'] as String?,
        state.documents['IDENTITY']?.documentId ??
            draft['aadhaarDocId'] as String?,
      );
      await uploadDeferredDocIfNeeded(
        'ADDRESS',
        state.documents['ADDRESS']?.localFilePath ??
            draft['addressProofFilePath'] as String?,
        state.documents['ADDRESS']?.fileName ??
            draft['addressProofFileName'] as String?,
        state.documents['ADDRESS']?.documentId ??
            draft['addressProofDocId'] as String?,
      );
      await uploadDeferredDocIfNeeded(
        'POLICE_VERIFICATION',
        state.documents['POLICE_VERIFICATION']?.localFilePath ??
            draft['policeFilePath'] as String?,
        state.documents['POLICE_VERIFICATION']?.fileName ??
            draft['policeFileName'] as String?,
        state.documents['POLICE_VERIFICATION']?.documentId ??
            draft['policeDocId'] as String?,
      );
      await uploadDeferredDocIfNeeded(
        'SKILL_CERTIFICATE',
        state.documents['SKILL_CERTIFICATE']?.localFilePath ??
            draft['skillFilePath'] as String?,
        state.documents['SKILL_CERTIFICATE']?.fileName ??
            draft['skillFileName'] as String?,
        state.documents['SKILL_CERTIFICATE']?.documentId ??
            draft['skillDocId'] as String?,
      );

      // 3. Now submit verification checks
      if (state.isDocumentUploaded('IDENTITY') ||
          draft['isAadhaarUploaded'] == true ||
          draft['aadhaarDocId'] != null ||
          draft['aadhaarFilePath'] != null) {
        try {
          debugPrint('[ONBOARDING] Submitting IDENTITY check...');
          await repo.submitCheck('IDENTITY');
        } catch (e) {
          debugPrint('[ONBOARDING] IDENTITY submitCheck note: $e');
        }
      }

      if (state.isDocumentUploaded('ADDRESS') ||
          draft['isAddressProofUploaded'] == true ||
          draft['addressProofDocId'] != null) {
        try {
          debugPrint('[ONBOARDING] Submitting ADDRESS check...');
          await repo.submitCheck('ADDRESS');
        } catch (e) {
          debugPrint('[ONBOARDING] ADDRESS submitCheck note: $e');
        }
      }

      if (state.isDocumentUploaded('POLICE_VERIFICATION') ||
          draft['isPoliceUploaded'] == true ||
          draft['criminalSelfDeclarationConfirmed'] == true ||
          draft['policeDocId'] != null) {
        try {
          debugPrint('[ONBOARDING] Submitting POLICE_VERIFICATION check...');
          await repo.submitCheck('POLICE_VERIFICATION');
        } catch (e) {
          debugPrint('[ONBOARDING] POLICE_VERIFICATION submitCheck note: $e');
        }
      }

      try {
        debugPrint('[ONBOARDING] Submitting EMERGENCY_CONTACT check...');
        await repo.submitCheck('EMERGENCY_CONTACT');
      } catch (e) {
        debugPrint('[ONBOARDING] EMERGENCY_CONTACT submitCheck note: $e');
      }

      final prevEmp = state.profile?.previousEmployer;
      final draftPrevEmp = draft['previousEmployer'] as Map<String, dynamic>?;
      final empName = (prevEmp?.name.trim().isNotEmpty == true
              ? prevEmp!.name.trim()
              : (draftPrevEmp?['name']?.toString().trim() ??
                  draft['employerName']?.toString().trim())) ??
          '';
      final empMobile = (prevEmp?.mobile.trim().isNotEmpty == true
              ? prevEmp!.mobile.trim()
              : (draftPrevEmp?['mobile']?.toString().trim() ??
                  draft['employerMobile']?.toString().trim())) ??
          '';
      final isFirstTime = draft['isFirstTimeWorker'] == true;

      if (!isFirstTime && empName.isNotEmpty && empMobile.isNotEmpty) {
        if (prevEmp == null ||
            prevEmp.name.trim() != empName ||
            prevEmp.mobile.trim() != empMobile) {
          try {
            debugPrint('[ONBOARDING] Persisting previousEmployer to profile before check...');
            await repo.updateProfileStep({
              'previousEmployer': {'name': empName, 'mobile': empMobile},
            });
          } catch (e) {
            debugPrint('[ONBOARDING] previousEmployer updateProfileStep note: $e');
          }
        }
        try {
          debugPrint('[ONBOARDING] Submitting PREVIOUS_EMPLOYMENT check...');
          await repo.submitCheck('PREVIOUS_EMPLOYMENT');
        } catch (e) {
          debugPrint('[ONBOARDING] PREVIOUS_EMPLOYMENT submitCheck note: $e');
        }
      } else {
        debugPrint(
          '[ONBOARDING] Skipping PREVIOUS_EMPLOYMENT check: '
          '${isFirstTime ? 'first-time worker' : 'no previous employer details provided'}',
        );
      }

      if (state.isDocumentUploaded('SKILL_CERTIFICATE') ||
          draft['isSkillUploaded'] == true ||
          draft['skillDocId'] != null) {
        try {
          debugPrint('[ONBOARDING] Submitting SKILL_CERTIFICATE check...');
          await repo.submitCheck('SKILL_CERTIFICATE');
        } catch (e) {
          debugPrint('[ONBOARDING] SKILL_CERTIFICATE submitCheck note: $e');
        }
      }

      if (state.isDocumentUploaded('LICENSE') ||
          draft['isDrivingLicenceUploaded'] == true ||
          draft['drivingLicenceDocId'] != null) {
        try {
          debugPrint('[ONBOARDING] Submitting LICENSE check...');
          await repo.submitCheck('LICENSE');
        } catch (e) {
          debugPrint('[ONBOARDING] LICENSE submitCheck note: $e');
        }
      }

      final status = await repo.getVerificationStatus();
      state = state.copyWith(
        verificationStatus: status,
        currentStep: 7,
      );
      return true;
    } catch (e) {
      debugPrint('[ONBOARDING] submitVerification caught exception: $e');
      state = state.copyWith(
        errorMessage: _userFriendlyErrorMessage(e),
      );
      return false;
    } finally {
      state = state.copyWith(
        isLoading: false,
        isSubmittingVerification: false,
      );
    }
  }

  void reset() {
    state = const OnboardingWizardState();
  }

  void setPhotoUrl(String? url) {
    if (url == null || url.trim().isEmpty) {
      state = state.copyWith(clearPhotoUrl: true);
    } else {
      state = state.copyWith(photoUrl: url.trim());
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  String _userFriendlyErrorMessage(Object e) {
    if (e is NetworkFailure) {
      return 'No internet connection. Please check your network and try again.';
    }
    if (e is UnauthorizedFailure) {
      return 'Your session has expired. Please log in again.';
    }
    if (e is NotFoundFailure) {
      if (e.code == 'WORKER_PROFILE_NOT_FOUND') {
        return 'Could not initialize your worker profile on the server. Your entered details are saved. Tap Next to retry.';
      }
      return PhoneNumberUtils.sanitizeErrorMessage(
        e.message.isNotEmpty ? e.message : 'Requested resource was not found.',
      );
    }
    if (e is ValidationFailure) {
      return PhoneNumberUtils.sanitizeErrorMessage(
        e.message.isNotEmpty
            ? e.message
            : 'Please check your entered details and try again.',
      );
    }
    if (e is ServerFailure) {
      return PhoneNumberUtils.sanitizeErrorMessage(
        e.message.isNotEmpty
            ? e.message
            : 'Server is temporarily unavailable. Please try again.',
      );
    }
    final raw = e.toString().replaceFirst('Exception: ', '');
    return PhoneNumberUtils.sanitizeErrorMessage(raw);
  }
}

final onboardingStateProvider =
    NotifierProvider<OnboardingNotifier, OnboardingWizardState>(
      OnboardingNotifier.new,
    );
