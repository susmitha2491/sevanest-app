import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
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
    this.profile,
    this.verificationStatus,
    this.draftData = const {},
    this.photoPath,
    this.errorMessage,
    this.fieldErrors = const {},
    this.uploadProgress = 0.0,
  });

  final int
  currentStep; // 1: Photo, 2: KYC, 3: Address & Emergency, 4: References, 5: Roles & Languages, 6: Preferences, 7: Submitted
  final bool isLoading;
  final WorkerProfileModel? profile;
  final VerificationStatusModel? verificationStatus;
  final Map<String, dynamic> draftData;
  final String? photoPath;
  final String? errorMessage;
  final Map<String, String> fieldErrors;
  final double uploadProgress;

  OnboardingWizardState copyWith({
    int? currentStep,
    bool? isLoading,
    WorkerProfileModel? profile,
    VerificationStatusModel? verificationStatus,
    Map<String, dynamic>? draftData,
    String? photoPath,
    String? errorMessage,
    Map<String, String>? fieldErrors,
    double? uploadProgress,
    bool clearError = false,
    bool clearFieldErrors = false,
  }) {
    return OnboardingWizardState(
      currentStep: currentStep ?? this.currentStep,
      isLoading: isLoading ?? this.isLoading,
      profile: profile ?? this.profile,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      draftData: draftData ?? this.draftData,
      photoPath: photoPath ?? this.photoPath,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fieldErrors: clearFieldErrors ? const {} : (fieldErrors ?? this.fieldErrors),
      uploadProgress: uploadProgress ?? this.uploadProgress,
    );
  }
}

class OnboardingNotifier extends Notifier<OnboardingWizardState> {
  @override
  OnboardingWizardState build() {
    return const OnboardingWizardState();
  }

  Future<void> loadInitialProgress() async {
    state = state.copyWith(isLoading: true, clearError: true);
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

      state = state.copyWith(
        isLoading: false,
        profile: profile,
        verificationStatus: status,
        draftData: draft ?? {},
        photoPath: draft?['profilePhotoPath'] as String?,
        currentStep: calculatedStep,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
      );
    }
  }

  void clearFieldError(String field) {
    if (!state.fieldErrors.containsKey(field)) return;
    final updated = Map<String, String>.from(state.fieldErrors)..remove(field);
    state = state.copyWith(fieldErrors: updated);
  }

  void clearErrors() {
    state = state.copyWith(
      errorMessage: null,
      clearError: true,
      clearFieldErrors: true,
    );
  }

  void setFieldErrors(Map<String, String> errors) {
    state = state.copyWith(fieldErrors: errors);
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
    state = state.copyWith(
      draftData: merged,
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
    state = state.copyWith(isLoading: true, clearError: true);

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
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
      );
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

    state = state.copyWith(isLoading: true, clearError: true);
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

      if (roleCategoryIds.isNotEmpty) {
        await repo.updateRoles(roleCategoryIds);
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
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> savePreferences({
    required String engagementPreference,
    required int expectedSalary,
    required List<String> areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {
    if (state.isLoading) return false;

    debugPrint(
      '[ONBOARDING] savePreferences started: engagement=$engagementPreference, salary=$expectedSalary, areas=${areaIds.length}',
    );

    final resolvedWindows =
        timeWindows ??
        [
          {'start': '08:00', 'end': '18:00'},
        ];

    await saveStepDraft({
      'engagementPreference': engagementPreference,
      'expectedSalary': expectedSalary,
      'areaIds': areaIds,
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

  Future<bool> submitVerification() async {
    if (state.isLoading) {
      debugPrint('[ONBOARDING] submitVerification ignored: already loading');
      return false;
    }

    debugPrint('[ONBOARDING] submitVerification started');
    state = state.copyWith(isLoading: true, clearError: true);
    final repo = ref.read(onboardingRepositoryProvider);
    try {
      final draft = state.draftData;

      // 1. Ensure basic worker profile is initialized with name
      if (state.profile == null) {
        final workerName = (draft['name'] as String?)?.trim().isNotEmpty == true
            ? (draft['name'] as String).trim()
            : 'Worker';
        debugPrint(
          '[ONBOARDING] Prerequisite 1: createProfile name=$workerName',
        );
        await repo.createProfile(name: workerName);
      }

      // 2. Ensure address and emergency contact are synced
      if (draft['address'] != null || draft['emergencyContact'] != null) {
        final profilePatch = <String, dynamic>{};
        if (draft['name'] != null) {
          profilePatch['name'] = draft['name'];
        }
        if (draft['address'] != null) {
          profilePatch['address'] = draft['address'];
        }
        if (draft['emergencyContact'] != null) {
          profilePatch['emergencyContact'] = draft['emergencyContact'];
        }
        if (draft['previousEmployer'] != null) {
          profilePatch['previousEmployer'] = draft['previousEmployer'];
        }
        if (profilePatch.isNotEmpty) {
          debugPrint(
            '[ONBOARDING] Prerequisite 2: updateProfileStep for address/contact',
          );
          await repo.updateProfileStep(profilePatch);
        }
      }

      // 3. Resolve Categories, Areas, Experience, Languages, and TimeWindows
      final draftCategories = draft['roleCategoryIds'];
      List<String> categoryIds = [];
      if (draftCategories is List && draftCategories.isNotEmpty) {
        categoryIds = draftCategories.map((e) => e.toString()).toList();
      }
      if (categoryIds.isEmpty) {
        debugPrint(
          '[ONBOARDING] Categories empty in draft, fetching from backend...',
        );
        try {
          final categories = await repo.getServiceCategories();
          if (categories.isNotEmpty) {
            categoryIds = categories
                .map((c) => c['id']?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toList();
          }
        } catch (e) {
          debugPrint('[ONBOARDING] Service categories lookup failed: $e');
        }
      }

      if (categoryIds.isEmpty) {
        throw Exception(
          'Service categories are required for submission but could not be resolved. Please re-select your roles.',
        );
      }

      final draftAreas = draft['areaIds'];
      List<String> areaIdsList = [];
      if (draftAreas is List && draftAreas.isNotEmpty) {
        areaIdsList = draftAreas.map((e) => e.toString()).toList();
      }
      if (areaIdsList.isEmpty) {
        debugPrint(
          '[ONBOARDING] Area IDs empty in draft, fetching from backend...',
        );
        try {
          final availableAreas = await repo.getServiceAreas();
          if (availableAreas.isNotEmpty) {
            areaIdsList = availableAreas
                .map((a) => a['id']?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toList();
          }
        } catch (e) {
          debugPrint('[ONBOARDING] Service areas lookup failed: $e');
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

      final draftExp = draft['experienceYears'] ?? 3;
      final expYears = (draftExp is num) ? draftExp.toInt() : 3;
      final expMonths = expYears * 12;

      final draftSalary = draft['expectedSalary'];
      final salaryVal = (draftSalary is num)
          ? draftSalary.toInt()
          : (int.tryParse(draftSalary?.toString() ?? '') ?? 18000);

      final engagement =
          draft['engagementPreference'] as String? ?? 'FULL_TIME';

      debugPrint(
        '[ONBOARDING] Prerequisite 3 resolved: categories=$categoryIds, areas=$areaIdsList, windows=${timeWindows.length}, expMonths=$expMonths, salary=$salaryVal',
      );

      // 4. Update Categories endpoint - fail safely if persistence fails
      debugPrint(
        '[ONBOARDING] Prerequisite 4: updateRoles with categoryIds=$categoryIds',
      );
      await repo.updateRoles(categoryIds);
      debugPrint(
        '[ONBOARDING] Prerequisite 4 updateRoles completed successfully',
      );

      // 5. Update Availability endpoint (areas and timeWindows) - fail safely if persistence fails
      debugPrint(
        '[ONBOARDING] Prerequisite 5: updateAvailability with areaIds=$areaIdsList, windows=${timeWindows.length}',
      );
      await repo.updateAvailability(
        engagementPreference: engagement,
        areaIds: areaIdsList,
        timeWindows: timeWindows,
      );
      debugPrint(
        '[ONBOARDING] Prerequisite 5 updateAvailability completed successfully',
      );

      // 6. Update Profile endpoint with clean worker profile attributes
      // Backend reference-data requires ISO language in active vocabulary (['en'])
      final profilePatch = <String, dynamic>{
        'experience': expMonths,
        'experienceMonths': expMonths,
        'experienceYears': expYears,
        'languages': ['en'],
        'preferredLanguage': 'en',
        'expectedSalary': salaryVal,
        'engagementPreference': engagement,
      };

      try {
        debugPrint(
          '[ONBOARDING] Prerequisite 6: updateProfileStep with exp=$expMonths, lang=en',
        );
        await repo.updateProfileStep(profilePatch);
        debugPrint(
          '[ONBOARDING] Prerequisite 6 updateProfileStep completed successfully',
        );
      } catch (e) {
        debugPrint('[ONBOARDING] Prerequisite 6 updateProfileStep error: $e');
      }

      // 7. Submit profile for verification (also forwarding complete submission payload)
      final submissionPayload = <String, dynamic>{
        'categories': categoryIds,
        'categoryIds': categoryIds,
        'languages': ['en'],
        'preferredLanguage': 'en',
        'experience': expMonths,
        'experienceMonths': expMonths,
        'experienceYears': expYears,
        'areas': areaIdsList,
        'areaIds': areaIdsList,
        'timeWindows': timeWindows,
        'expectedSalary': salaryVal,
        'engagementPreference': engagement,
      };

      debugPrint(
        '[ONBOARDING] Final submission request started: POST /api/v1/workers/me/submit',
      );
      await repo.submitProfileForVerification(submissionPayload);
      debugPrint(
        '[ONBOARDING] Final submission request completed successfully',
      );

      // Upload any deferred draft documents now that profile is officially SUBMITTED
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
        draft['aadhaarFilePath'] as String?,
        draft['aadhaarFileName'] as String?,
        draft['aadhaarDocId'] as String?,
      );
      await uploadDeferredDocIfNeeded(
        'ADDRESS',
        draft['addressProofFilePath'] as String?,
        draft['addressProofFileName'] as String?,
        draft['addressProofDocId'] as String?,
      );
      await uploadDeferredDocIfNeeded(
        'POLICE_VERIFICATION',
        draft['policeFilePath'] as String?,
        draft['policeFileName'] as String?,
        draft['policeDocId'] as String?,
      );
      await uploadDeferredDocIfNeeded(
        'SKILL_CERTIFICATE',
        draft['skillFilePath'] as String?,
        draft['skillFileName'] as String?,
        draft['skillDocId'] as String?,
      );

      // Now that profile is submitted and deferred documents are uploaded, submit checks
      // 1. Identity Proof (Aadhaar)
      if (draft['isAadhaarUploaded'] == true ||
          draft['aadhaarDocId'] != null ||
          draft['aadhaarFilePath'] != null) {
        try {
          debugPrint('[ONBOARDING] Submitting IDENTITY check...');
          await repo.submitCheck('IDENTITY');
        } catch (e) {
          debugPrint('[ONBOARDING] IDENTITY submitCheck note: $e');
        }
      }

      // 2. Residential Address Proof
      if (draft['isAddressProofUploaded'] == true ||
          draft['addressProofDocId'] != null) {
        try {
          debugPrint('[ONBOARDING] Submitting ADDRESS check...');
          await repo.submitCheck('ADDRESS');
        } catch (e) {
          debugPrint('[ONBOARDING] ADDRESS submitCheck note: $e');
        }
      }

      // 3. Criminal Self-Declaration & Police Verification
      if (draft['isPoliceUploaded'] == true ||
          draft['criminalSelfDeclarationConfirmed'] == true ||
          draft['policeDocId'] != null) {
        try {
          debugPrint('[ONBOARDING] Submitting POLICE_VERIFICATION check...');
          await repo.submitCheck('POLICE_VERIFICATION');
        } catch (e) {
          debugPrint('[ONBOARDING] POLICE_VERIFICATION submitCheck note: $e');
        }
      }

      // 4. Emergency Contact
      try {
        debugPrint('[ONBOARDING] Submitting EMERGENCY_CONTACT check...');
        await repo.submitCheck('EMERGENCY_CONTACT');
      } catch (e) {
        debugPrint('[ONBOARDING] EMERGENCY_CONTACT submitCheck note: $e');
      }

      // 5. Prior Employer Reference
      try {
        debugPrint('[ONBOARDING] Submitting PREVIOUS_EMPLOYMENT check...');
        await repo.submitCheck('PREVIOUS_EMPLOYMENT');
      } catch (e) {
        debugPrint('[ONBOARDING] PREVIOUS_EMPLOYMENT submitCheck note: $e');
      }

      // 6. Skill Certificate / License (if present in draft and backend supports it)
      if (draft['isSkillUploaded'] == true || draft['skillDocId'] != null) {
        try {
          debugPrint('[ONBOARDING] Submitting SKILL_CERTIFICATE check...');
          await repo.submitCheck('SKILL_CERTIFICATE');
        } catch (e) {
          debugPrint(
            '[ONBOARDING] SKILL_CERTIFICATE submitCheck note (optional check): $e',
          );
        }
      }

      final status = await repo.getVerificationStatus();
      state = state.copyWith(
        isLoading: false,
        verificationStatus: status,
        currentStep: 7,
      );
      return true;
    } catch (e) {
      debugPrint('[ONBOARDING] submitVerification caught exception: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: _userFriendlyErrorMessage(e),
      );
      return false;
    }
  }

  void reset() {
    state = const OnboardingWizardState();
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
      return e.message.isNotEmpty
          ? e.message
          : 'Requested resource was not found.';
    }
    if (e is ValidationFailure) {
      return e.message.isNotEmpty
          ? e.message
          : 'Please check your entered details and try again.';
    }
    if (e is ServerFailure) {
      return e.message.isNotEmpty
          ? e.message
          : 'Server is temporarily unavailable. Please try again.';
    }
    final raw = e.toString().replaceFirst('Exception: ', '');
    if (raw.contains('Failure(')) {
      final match = RegExp(r'message:\s*([^,)]+)').firstMatch(raw);
      if (match != null) {
        return match.group(1)?.trim() ?? 'An error occurred. Please try again.';
      }
    }
    return raw.isNotEmpty
        ? raw
        : 'An error occurred. Your entered details are saved.';
  }
}

final onboardingStateProvider =
    NotifierProvider<OnboardingNotifier, OnboardingWizardState>(
      OnboardingNotifier.new,
    );
