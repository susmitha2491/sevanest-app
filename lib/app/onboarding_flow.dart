import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

/// Resolves the correct onboarding entry point for a draft worker profile.
abstract final class OnboardingFlow {
  static bool _hasItems(Object? value) => value is List && value.isNotEmpty;

  static bool _hasValue(Object? value) =>
      value != null && value.toString().trim().isNotEmpty;

  static String resumeRoute(
    Map<String, dynamic>? draft,
    WorkerProfileModel? profile, {
    String? remotePhotoUrl,
    VerificationStatusModel? verificationStatus,
  }) {
    final data = draft ?? const <String, dynamic>{};

    if (data['kycUploaded'] == true) return RouteNames.kycSuccess;

    final hasUploadedIdentityDoc =
        verificationStatus?.checks.any(
          (c) =>
              c.checkType.toUpperCase() == 'IDENTITY' &&
              c.documents.isNotEmpty,
        ) ??
        false;
    if (hasUploadedIdentityDoc ||
        (_hasValue(data['kycFrontPath']) && _hasValue(data['kycBackPath'])) ||
        data['isAadhaarUploaded'] == true) {
      return RouteNames.kycUpload;
    }

    if (_hasItems(data['timeWindows']) ||
        profile?.expectedSalary != null) {
      return RouteNames.kycUpload;
    }
    if (_hasItems(data['shifts']) ||
        _hasValue(data['salaryCadence']) ||
        _hasValue(data['salaryPeriod'])) {
      return RouteNames.availability;
    }
    if (_hasItems(data['areaIds']) && _hasValue(data['engagementPreference'])) {
      return RouteNames.availability;
    }
    if (_hasItems(data['areaIds']) || _hasValue(data['engagementPreference'])) {
      return RouteNames.workPreferences;
    }
    if (_hasItems(data['languages']) ||
        _hasValue(data['experienceYears']) ||
        (profile?.languages.isNotEmpty ?? false) ||
        profile?.experienceMonths != null) {
      return RouteNames.workPreferences;
    }
    if (_hasItems(data['roleCategoryIds']) ||
        (profile?.categoryIds.isNotEmpty ?? false)) {
      return RouteNames.workExperience;
    }
    if (data['address'] is Map || profile?.address != null) {
      return RouteNames.workProfile;
    }
    if (_hasValue(data['dateOfBirth']) ||
        _hasValue(profile?.dateOfBirth) ||
        (profile?.name.trim().isNotEmpty == true &&
            profile!.name.toLowerCase() != 'worker')) {
      return RouteNames.address;
    }
    if (data['profilePhotoConfirmed'] == true ||
        _hasValue(data['profilePhotoUrl']) ||
        _hasValue(remotePhotoUrl) ||
        (profile?.hasProfilePhoto ?? false)) {
      return RouteNames.personalDetails;
    }
    return RouteNames.profilePhoto;
  }
}
