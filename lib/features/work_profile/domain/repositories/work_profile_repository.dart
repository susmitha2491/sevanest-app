import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';

abstract interface class WorkProfileRepository {
  Future<WorkProfileModel> getWorkProfile();

  Future<void> updateRoles(List<String> categoryIds);

  Future<void> updateAvailability({
    required String engagementPreference,
    required List<String> areaIds,
    required List<Map<String, dynamic>> timeWindows,
  });

  Future<void> updateProfile({
    required int experienceYears,
    required List<String> languages,
    required int expectedSalary,
  });

  Future<List<Map<String, dynamic>>> getServiceCategories();

  Future<List<Map<String, dynamic>>> getServiceAreas();
}
