import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';

/// Resolves the correct onboarding entry point for a draft worker profile.
abstract final class OnboardingFlow {
  static bool _hasItems(Object? value) => value is List && value.isNotEmpty;

  static bool _hasValue(Object? value) =>
      value != null && value.toString().trim().isNotEmpty;

  static String resumeRoute(
    Map<String, dynamic>? draft,
    WorkerProfileModel? profile,
  ) {
    final data = draft ?? const <String, dynamic>{};

    if (data['kycUploaded'] == true) return RouteNames.kycSuccess;
    if (_hasValue(data['kycFrontPath']) && _hasValue(data['kycBackPath'])) {
      return RouteNames.kycUpload;
    }
    if (_hasItems(data['timeWindows'])) {
      return RouteNames.kycUpload;
    }
    if (_hasItems(data['shifts']) || _hasValue(data['salaryCadence'])) {
      return RouteNames.availability;
    }
    if (_hasItems(data['areaIds']) && _hasValue(data['engagementPreference'])) {
      return RouteNames.availability;
    }
    if (_hasItems(data['areaIds']) || _hasValue(data['engagementPreference'])) {
      return RouteNames.workPreferences;
    }
    if (_hasItems(data['languages']) || _hasValue(data['experienceYears'])) {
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
        (profile?.name.trim().isNotEmpty == true &&
            profile!.name.toLowerCase() != 'worker')) {
      return RouteNames.address;
    }
    if (data['profilePhotoConfirmed'] == true ||
        _hasValue(data['profilePhotoPath'])) {
      return RouteNames.personalDetails;
    }
    return RouteNames.profilePhoto;
  }
}
