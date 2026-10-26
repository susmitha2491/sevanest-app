import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';

class WorkProfileState {
  const WorkProfileState({
    this.profile = const WorkProfileModel(),
    this.availableCategories = const [],
    this.availableAreas = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.successMessage,
  });

  final WorkProfileModel profile;
  final List<Map<String, dynamic>> availableCategories;
  final List<Map<String, dynamic>> availableAreas;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? successMessage;

  WorkProfileState copyWith({
    WorkProfileModel? profile,
    List<Map<String, dynamic>>? availableCategories,
    List<Map<String, dynamic>>? availableAreas,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    String? successMessage,
    bool clearErrors = false,
  }) {
    return WorkProfileState(
      profile: profile ?? this.profile,
      availableCategories: availableCategories ?? this.availableCategories,
      availableAreas: availableAreas ?? this.availableAreas,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearErrors ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearErrors
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}

class WorkProfileNotifier extends Notifier<WorkProfileState> {
  @override
  WorkProfileState build() {
    return const WorkProfileState();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, clearErrors: true);
    final repository = ref.read(workProfileRepositoryProvider);
    try {
      final profileFuture = repository.getWorkProfile();
      final catsFuture = repository.getServiceCategories();
      final areasFuture = repository.getServiceAreas();

      final results = await Future.wait([
        profileFuture,
        catsFuture,
        areasFuture,
      ]);
      final profile = results[0] as WorkProfileModel;
      final categories = results[1] as List<Map<String, dynamic>>;
      final areas = results[2] as List<Map<String, dynamic>>;

      // Enrich category names if needed
      final catNames = <String>[];
      for (final id in profile.categoryIds) {
        final match = categories.firstWhere(
          (c) => c['id']?.toString() == id,
          orElse: () => <String, dynamic>{},
        );
        if (match['name'] != null) {
          catNames.add(match['name'].toString());
        }
      }

      final areaNames = <String>[];
      for (final id in profile.areaIds) {
        final match = areas.firstWhere(
          (a) => a['id']?.toString() == id,
          orElse: () => <String, dynamic>{},
        );
        if (match['name'] != null) {
          areaNames.add(match['name'].toString());
        }
      }

      final enriched = profile.copyWith(
        categoryNames: catNames.isNotEmpty ? catNames : profile.categoryNames,
        areaNames: areaNames.isNotEmpty ? areaNames : profile.areaNames,
      );

      state = state.copyWith(
        isLoading: false,
        profile: enriched,
        availableCategories: categories,
        availableAreas: areas,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load work profile: $e',
      );
    }
  }

  Future<bool> updateRoles(List<String> categoryIds) async {
    state = state.copyWith(isSaving: true, clearErrors: true);
    final repository = ref.read(workProfileRepositoryProvider);
    try {
      await repository.updateRoles(categoryIds);
      final updatedCats = <String>[];
      for (final id in categoryIds) {
        final match = state.availableCategories.firstWhere(
          (c) => c['id']?.toString() == id,
          orElse: () => <String, dynamic>{},
        );
        if (match['name'] != null) updatedCats.add(match['name'].toString());
      }
      state = state.copyWith(
        isSaving: false,
        profile: state.profile.copyWith(
          categoryIds: categoryIds,
          categoryNames: updatedCats,
        ),
        successMessage: 'Roles updated successfully',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Failed to update roles: $e',
      );
      return false;
    }
  }

  Future<bool> updateAvailability({
    required String engagementPreference,
    required List<String> areaIds,
    required List<Map<String, dynamic>> timeWindows,
  }) async {
    state = state.copyWith(isSaving: true, clearErrors: true);
    final repository = ref.read(workProfileRepositoryProvider);
    try {
      await repository.updateAvailability(
        engagementPreference: engagementPreference,
        areaIds: areaIds,
        timeWindows: timeWindows,
      );
      final updatedAreaNames = <String>[];
      for (final id in areaIds) {
        final match = state.availableAreas.firstWhere(
          (a) => a['id']?.toString() == id,
          orElse: () => <String, dynamic>{},
        );
        if (match['name'] != null) {
          updatedAreaNames.add(match['name'].toString());
        }
      }
      state = state.copyWith(
        isSaving: false,
        profile: state.profile.copyWith(
          engagementPreference: engagementPreference,
          areaIds: areaIds,
          areaNames: updatedAreaNames,
          timeWindows: timeWindows,
        ),
        successMessage: 'Work preferences and areas updated successfully',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Failed to update preferences: $e',
      );
      return false;
    }
  }

  Future<bool> updateProfileDetails({
    required int experienceYears,
    required List<String> languages,
    required int expectedSalary,
  }) async {
    state = state.copyWith(isSaving: true, clearErrors: true);
    final repository = ref.read(workProfileRepositoryProvider);
    try {
      await repository.updateProfile(
        experienceYears: experienceYears,
        languages: languages,
        expectedSalary: expectedSalary,
      );
      state = state.copyWith(
        isSaving: false,
        profile: state.profile.copyWith(
          experienceYears: experienceYears,
          languages: languages,
          expectedSalary: expectedSalary,
        ),
        successMessage: 'Profile details updated successfully',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Failed to update profile details: $e',
      );
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(clearErrors: true);
  }
}

final workProfileStateProvider =
    NotifierProvider<WorkProfileNotifier, WorkProfileState>(
      WorkProfileNotifier.new,
    );
