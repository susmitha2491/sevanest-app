import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_model.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_summary_model.dart';
import 'package:sevanest_worker_app/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/state/attendance_state.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/domain/repositories/jobs_repository.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/state/jobs_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/state/work_profile_state.dart';

class MockWorkProfileRepository implements WorkProfileRepository {
  WorkProfileModel profile = const WorkProfileModel(
    name: 'Lakshmi P.',
    categoryIds: ['cat-1'],
    categoryNames: ['Cook'],
    experienceYears: 6,
    areaIds: ['area-1'],
    areaNames: ['Jubilee Hills'],
    languages: ['Telugu', 'Hindi'],
    expectedSalary: 12000,
    engagementPreference: 'FULL_TIME',
  );

  @override
  Future<WorkProfileModel> getWorkProfile() async => profile;

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [
    {'id': 'cat-1', 'name': 'Cook'},
    {'id': 'cat-2', 'name': 'Housekeeping'},
  ];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => [
    {'id': 'area-1', 'name': 'Jubilee Hills'},
    {'id': 'area-2', 'name': 'Banjara Hills'},
  ];

  @override
  Future<void> updateRoles(List<String> categoryIds) async {
    profile = profile.copyWith(categoryIds: categoryIds);
  }

  @override
  Future<void> updateAvailability({
    required String engagementPreference,
    required List<String> areaIds,
    required List<Map<String, dynamic>> timeWindows,
  }) async {
    profile = profile.copyWith(
      engagementPreference: engagementPreference,
      areaIds: areaIds,
      timeWindows: timeWindows,
    );
  }

  @override
  Future<void> updateProfile({
    required int experienceYears,
    required List<String> languages,
    required int expectedSalary,
  }) async {
    profile = profile.copyWith(
      experienceYears: experienceYears,
      languages: languages,
      expectedSalary: expectedSalary,
    );
  }
}

class MockAttendanceRepository implements AttendanceRepository {
  List<AttendanceRecordModel> history = [];

  @override
  Future<List<AttendanceRecordModel>> getAttendanceHistory(
    String bookingId,
  ) async {
    return List.unmodifiable(history);
  }

  @override
  Future<bool> markAttendance(AttendanceRecordModel record) async {
    history.insert(0, record);
    return true;
  }

  @override
  Future<AttendanceSummaryModel?> getAttendanceSummary(
    String bookingId, {
    String? month,
  }) async => null;

  @override
  Future<AttendanceRecordModel?> checkIn(String bookingId) async {
    final rec = AttendanceRecordModel(
      id: 'att-${DateTime.now().millisecondsSinceEpoch}',
      bookingId: bookingId,
      bookingReference: '#BK-7821',
      date: DateTime.now(),
      status: 'PRESENT',
      idempotencyKey: 'idemp-${DateTime.now().millisecondsSinceEpoch}',
    );
    history.insert(0, rec);
    return rec;
  }

  @override
  Future<AttendanceRecordModel?> checkOut(String bookingId) async {
    final rec = AttendanceRecordModel(
      id: 'att-${DateTime.now().millisecondsSinceEpoch}',
      bookingId: bookingId,
      bookingReference: '#BK-7821',
      date: DateTime.now(),
      status: 'PRESENT',
      idempotencyKey: 'idemp-${DateTime.now().millisecondsSinceEpoch}',
    );
    history.insert(0, rec);
    return rec;
  }
}

class MockJobsRepository implements JobsRepository {
  List<JobOpportunityModel> items = [
    const JobOpportunityModel(
      id: 'job-1',
      bookingNumber: 'BK-7821',
      serviceTitle: 'Cook & Kitchen Helper',
      serviceCategory: 'Cook',
      customerName: 'Sunita R.',
      areaName: 'Jubilee Hills',
      city: 'Hyderabad',
      monthlyRate: 9500,
      engagementType: 'Residential Shift',
      timings: '07:00 AM - 11:00 AM',
      status: 'MATCHED',
    ),
    const JobOpportunityModel(
      id: 'job-2',
      bookingNumber: 'BK-7790',
      serviceTitle: 'Elder Care Companion',
      serviceCategory: 'Elderly Care',
      customerName: 'Rao Residence',
      areaName: 'Gachibowli',
      city: 'Hyderabad',
      monthlyRate: 14000,
      engagementType: 'Full-Time',
      timings: '09:00 AM - 05:00 PM',
      status: 'INTERVIEW_SET',
    ),
  ];

  @override
  Future<List<JobOpportunityModel>> getOpportunities() async => items;

  @override
  Future<JobOpportunityModel?> getJobDetails(String jobId) async {
    try {
      return items.firstWhere((j) => j.id == jobId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<JobOpportunityModel> acceptJob(String jobId) async {
    final match = items.firstWhere((j) => j.id == jobId);
    final updated = match.copyWith(
      workerRespondedAt: '2026-11-06T10:00:00.000Z',
    );
    items = items.map((j) => j.id == jobId ? updated : j).toList();
    return updated;
  }

  @override
  Future<void> declineJob(String jobId, {String? reason}) async {
    items = items
        .map((j) => j.id == jobId ? j.copyWith(status: 'DECLINED') : j)
        .toList();
  }
}

class MockWorkBookingRepository implements WorkBookingRepository {
  List<WorkBookingModel> bookings = [
    const WorkBookingModel(
      id: 'bk-7821',
      referenceId: '#BK-7821',
      title: 'Cook & Kitchen Helper',
      customerName: 'Sunita R. (Household Protected)',
      area: 'Jubilee Hills, Rd No. 36',
      scheduleTime: '7:00 AM – 11:00 AM',
      dateDescription: 'Tomorrow, Oct 24',
      monthlyRetainer: 9500,
      status: 'UPCOMING',
    ),
  ];

  @override
  Future<List<WorkBookingModel>> getBookings() async => bookings;

  @override
  Future<WorkBookingModel?> getBookingById(String id) async {
    try {
      return bookings.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> checkIn(String bookingId) async {
    bookings = bookings
        .map((b) => b.id == bookingId ? b.copyWith(status: 'IN_PROGRESS') : b)
        .toList();
    return true;
  }

  @override
  Future<bool> checkOut(String bookingId) async => true;

  @override
  Future<WorkBookingModel> proposeSlot(
    String bookingId, {
    required String proposedAt,
    String? note,
  }) async {
    return bookings.firstWhere((b) => b.id == bookingId);
  }

  @override
  Future<WorkBookingModel> completeBooking(String bookingId) async {
    final match = bookings
        .firstWhere((b) => b.id == bookingId)
        .copyWith(status: 'COMPLETED');
    bookings = bookings.map((b) => b.id == bookingId ? match : b).toList();
    return match;
  }

  @override
  Future<WorkBookingModel> cancelBooking(
    String bookingId, {
    required String reason,
  }) async {
    final match = bookings
        .firstWhere((b) => b.id == bookingId)
        .copyWith(status: 'CANCELLED');
    bookings = bookings.map((b) => b.id == bookingId ? match : b).toList();
    return match;
  }

  @override
  void clearCache() {
    bookings = [];
  }
}

void main() {
  group('Module 3: Work Profile State & Model Tests', () {
    late ProviderContainer container;
    late MockWorkProfileRepository repo;

    setUp(() {
      repo = MockWorkProfileRepository();
      container = ProviderContainer(
        overrides: [workProfileRepositoryProvider.overrideWithValue(repo)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test(
      'WorkProfileModel parses from JSON correctly and supports copyWith',
      () {
        final json = {
          'id': 'w-101',
          'name': 'Lakshmi P.',
          'categories': ['COOK', 'HOUSEKEEPING'],
          'categoryIds': ['cat-1', 'cat-2'],
          'categoryNames': ['Cook', 'Housekeeping'],
          'experienceYears': 6,
          'areas': ['Jubilee Hills', 'Banjara Hills'],
          'areaIds': ['area-1', 'area-2'],
          'languages': ['Telugu', 'Hindi'],
          'expectedSalary': 12000,
          'engagementPreference': 'FULL_TIME',
        };

        final model = WorkProfileModel.fromJson(json);
        expect(model.name, 'Lakshmi P.');
        expect(model.categoryIds.length, 2);
        expect(model.experienceYears, 6);
        expect(model.expectedSalary, 12000);

        final updated = model.copyWith(expectedSalary: 15000);
        expect(updated.expectedSalary, 15000);
        expect(updated.name, 'Lakshmi P.');
      },
    );

    test(
      'Loads work profile and enriches reference categories and areas',
      () async {
        final notifier = container.read(workProfileStateProvider.notifier);
        await notifier.loadData();
        final state = container.read(workProfileStateProvider);

        expect(state.isLoading, false);
        expect(state.profile.name, 'Lakshmi P.');
        expect(state.availableCategories.length, 2);
        expect(state.availableAreas.length, 2);
      },
    );

    test('Updates roles and categories through notifier', () async {
      final notifier = container.read(workProfileStateProvider.notifier);
      await notifier.loadData();

      final success = await notifier.updateRoles(['cat-1', 'cat-2']);
      expect(success, true);
      final state = container.read(workProfileStateProvider);
      expect(state.profile.categoryIds.length, 2);
      expect(state.successMessage, 'Roles updated successfully');
    });

    test(
      'Updates availability and engagement preference through notifier',
      () async {
        final notifier = container.read(workProfileStateProvider.notifier);
        await notifier.loadData();

        final success = await notifier.updateAvailability(
          engagementPreference: 'PART_TIME',
          areaIds: ['area-1'],
          timeWindows: [
            {'start': '07:00', 'end': '11:00'},
          ],
        );
        expect(success, true);
        final state = container.read(workProfileStateProvider);
        expect(state.profile.engagementPreference, 'PART_TIME');
        expect(state.successMessage, contains('preferences and areas updated'));
      },
    );

    test(
      'Updates profile experience and salary details through notifier',
      () async {
        final notifier = container.read(workProfileStateProvider.notifier);
        await notifier.loadData();

        final success = await notifier.updateProfileDetails(
          experienceYears: 7,
          languages: ['Telugu', 'Hindi', 'English'],
          expectedSalary: 14000,
        );
        expect(success, true);
        final state = container.read(workProfileStateProvider);
        expect(state.profile.experienceYears, 7);
        expect(state.profile.expectedSalary, 14000);
      },
    );
  });

  group('Module 4: Verification Status & Resubmission Tests', () {
    test(
      'VerificationStatusModel correctly parses checks and rejection remarks',
      () {
        final json = {
          'level': 'REJECTED',
          'requiredChecks': ['IDENTITY'],
          'checks': [
            {
              'checkType': 'IDENTITY',
              'status': 'REJECTED',
              'required': true,
              'remarks':
                  'Aadhaar front photo is blurry. Please upload a clear photo.',
              'documents': [
                {
                  'id': 'doc-1',
                  'status': 'REJECTED',
                  'contentType': 'image/jpeg',
                  'sizeBytes': 120000,
                  'submitted': true,
                },
              ],
            },
          ],
        };

        final status = VerificationStatusModel.fromJson(json);
        expect(status.level, 'REJECTED');
        expect(status.isVerified, false);
        expect(status.checks.first.status, 'REJECTED');
        expect(
          status.checks.first.remarks,
          contains('Aadhaar front photo is blurry'),
        );
      },
    );
  });

  group('Module 5: Jobs Opportunity List & Actions Tests', () {
    late ProviderContainer container;
    late MockJobsRepository repo;

    setUp(() {
      repo = MockJobsRepository();
      container = ProviderContainer(
        overrides: [jobsRepositoryProvider.overrideWithValue(repo)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('Loads job opportunities and filters by tab', () async {
      final notifier = container.read(jobsStateProvider.notifier);
      await notifier.loadOpportunities();
      final state = container.read(jobsStateProvider);
      expect(state.opportunities.length, 2);

      notifier.setFilter('NEW');
      final updatedState = container.read(jobsStateProvider);
      expect(updatedState.activeFilter, 'NEW');
      expect(updatedState.filteredOpportunities.length, 1);
      expect(updatedState.filteredOpportunities.first.id, 'job-1');

      notifier.setFilter('SCHEDULED');
      final scheduledState = container.read(jobsStateProvider);
      expect(scheduledState.filteredOpportunities.length, 1);
      expect(scheduledState.filteredOpportunities.first.id, 'job-2');
    });

    test(
      'Accepts an opportunity and records the backend response timestamp',
      () async {
        final notifier = container.read(jobsStateProvider.notifier);
        await notifier.loadOpportunities();

        final accepted = await notifier.acceptJob('job-1');
        expect(accepted != null, true);
        expect(accepted?.status, 'MATCHED');
        expect(accepted?.hasWorkerResponded, true);
        final state = container.read(jobsStateProvider);
        final stored = state.opportunities.firstWhere((j) => j.id == 'job-1');
        expect(stored.status, 'MATCHED');
        expect(stored.hasWorkerResponded, true);
      },
    );

    test('Declines an opportunity and updates status to DECLINED', () async {
      final notifier = container.read(jobsStateProvider.notifier);
      await notifier.loadOpportunities();

      await notifier.declineJob('job-1');
      final state = container.read(jobsStateProvider);
      expect(
        state.opportunities.firstWhere((j) => j.id == 'job-1').status,
        'DECLINED',
      );
    });
  });

  group('Module 6: Work, Attendance & Earnings Tests', () {
    late ProviderContainer container;
    late MockAttendanceRepository attendanceRepo;
    late MockWorkBookingRepository bookingRepo;

    setUp(() {
      attendanceRepo = MockAttendanceRepository();
      bookingRepo = MockWorkBookingRepository();
      container = ProviderContainer(
        overrides: [
          attendanceRepositoryProvider.overrideWithValue(attendanceRepo),
          workBookingRepositoryProvider.overrideWithValue(bookingRepo),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('WorkBookingModel serialization and copyWith', () {
      final booking = const WorkBookingModel(
        id: 'bk-7821',
        referenceId: '#BK-7821',
        title: 'Cook & Kitchen Helper',
        customerName: 'Sunita R.',
        area: 'Jubilee Hills',
        scheduleTime: '7:00 AM – 11:00 AM',
        dateDescription: 'Tomorrow, Oct 24',
        monthlyRetainer: 9500,
        status: 'UPCOMING',
      );

      final json = booking.toJson();
      expect(json['id'], 'bk-7821');
      expect(json['referenceId'], '#BK-7821');
      expect(json['monthlyRetainer'], 9500);

      final updated = booking.copyWith(status: 'IN_PROGRESS');
      expect(updated.status, 'IN_PROGRESS');
    });

    test('Work booking check-in updates status to IN_PROGRESS', () async {
      final notifier = container.read(workBookingStateProvider.notifier);
      await notifier.loadBookings();
      final initialState = container.read(workBookingStateProvider);
      expect(initialState.bookings.first.status, 'UPCOMING');

      final success = await notifier.checkIn('bk-7821');
      expect(success, true);
      final updatedState = container.read(workBookingStateProvider);
      expect(updatedState.bookings.first.status, 'IN_PROGRESS');
      expect(updatedState.selectedTab, 'In Progress');
    });

    test('Attendance validation fails if no status is selected', () {
      final notifier = container.read(attendanceStateProvider.notifier);
      final isValid = notifier.validateAll();
      expect(isValid, false);
      final state = container.read(attendanceStateProvider);
      expect(
        state.fieldErrors['status'],
        'Please select an attendance status before saving.',
      );
    });

    test(
      'Attendance validation fails if ABSENT/LEAVE has no reason or <5 chars',
      () {
        final notifier = container.read(attendanceStateProvider.notifier);
        notifier.setStatus('ABSENT');
        notifier.setNotes('Sick'); // 4 characters only
        final isValid = notifier.validateAll();
        expect(isValid, false);
        final state = container.read(attendanceStateProvider);
        expect(
          state.fieldErrors['notes'],
          'Reason must be at least 5 characters long.',
        );

        // Empty reason
        notifier.setNotes('');
        notifier.validateAll();
        final emptyState = container.read(attendanceStateProvider);
        expect(
          emptyState.fieldErrors['notes'],
          'Please enter a valid reason for absence or leave.',
        );
      },
    );

    test(
      'Multiple simultaneous attendance errors: future date and missing reason',
      () {
        final notifier = container.read(attendanceStateProvider.notifier);
        notifier.setStatus('ON_LEAVE');
        notifier.setNotes('');
        notifier.setDate(DateTime.now().add(const Duration(days: 2)));

        final isValid = notifier.validateAll();
        expect(isValid, false);

        final state = container.read(attendanceStateProvider);
        // Both errors exist together
        expect(state.fieldErrors.containsKey('notes'), true);
        expect(state.fieldErrors.containsKey('date'), true);
        expect(
          state.fieldErrors['date'],
          'Attendance cannot be logged for future dates.',
        );
        expect(
          state.fieldErrors['notes'],
          'Please enter a valid reason for absence or leave.',
        );

        // Correcting date clears date error while notes error persists
        notifier.setDate(DateTime.now());
        final intermediateState = container.read(attendanceStateProvider);
        expect(intermediateState.fieldErrors.containsKey('date'), false);
        expect(intermediateState.fieldErrors.containsKey('notes'), true);

        // Correcting notes clears notes error
        notifier.setNotes('Family function in village');
        final clearedState = container.read(attendanceStateProvider);
        expect(clearedState.fieldErrors.containsKey('notes'), false);
      },
    );

    test('Saves valid attendance record and prepends to history', () async {
      final notifier = container.read(attendanceStateProvider.notifier);
      notifier.setStatus('PRESENT');
      notifier.setNotes('On time shift');
      notifier.setDate(DateTime.now());

      final success = await notifier.saveAttendance();
      expect(success, true);
      final state = container.read(attendanceStateProvider);
      expect(state.saveSuccess, true);
      expect(state.history.length, 1);
      expect(state.history.first.status, 'PRESENT');
      expect(state.history.first.bookingReference, '#BK-7821');
    });
  });
}
