import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/worker_home_screen.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/domain/repositories/jobs_repository.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';
import 'package:sevanest_worker_app/features/ratings/data/repositories/ratings_repository_impl.dart';
import 'package:sevanest_worker_app/features/ratings/domain/repositories/ratings_repository.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_message_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/domain/repositories/support_repository.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';

class _StubDraftStorage implements LocalDraftStorage {
  @override
  Future<void> clearOnboardingDraft() async {}
  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => null;
  @override
  Future<String?> getPreferredLanguage() async => 'en';
  @override
  Future<bool> isFirstLaunchCompleted() async => true;
  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {}
  @override
  Future<void> setFirstLaunchCompleted() async {}
  @override
  Future<void> setPreferredLanguage(String lang) async {}
}

class _StubOnboardingRepo implements OnboardingRepository {
  @override
  Future<void> clearDraft() async {}
  @override
  Future<void> confirmDocumentUpload(String documentId) async {}
  @override
  Future<void> confirmPhotoUpload(String photoId) async {}
  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  }) async {}
  @override
  Future<Map<String, dynamic>?> getDraft() async => null;
  @override
  Future<String?> getPhotoUrl() async => null;
  @override
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  }) async => null;
  @override
  Future<WorkerProfileModel?> getProfile() async =>
      const WorkerProfileModel(name: 'Test Worker');
  @override
  Future<List<Map<String, dynamic>>> getReferences() async => const [];
  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async =>
      const [];
  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async =>
      null;
  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [];
  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(
    String categoryId,
  ) async => null;
  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'VERIFIED',
        applicationStatus: 'ACTIVE',
      );
  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async => const DocumentUploadInstructionModel(
    documentId: 'doc',
    checkType: 'IDENTITY',
    uploadUrl: '',
    httpMethod: 'PUT',
    contentType: 'image/jpeg',
    maxBytes: 1000,
  );
  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async => const DocumentUploadInstructionModel(
    documentId: 'photo',
    checkType: 'PHOTO',
    uploadUrl: '',
    httpMethod: 'PUT',
    contentType: 'image/jpeg',
    maxBytes: 1000,
  );
  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async => null;
  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {}
  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => const WorkerProfileModel(name: 'Test Worker');
  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}
  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {}
  @override
  Future<void> submitProfileForVerification([
    Map<String, dynamic>? data,
  ]) async {}
  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}
  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {}
  @override
  Future<void> updateRoles(List<String> categoryIds) async {}
  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {}
}

class _StubJobsRepo implements JobsRepository {
  @override
  Future<JobOpportunityModel> acceptJob(String jobId) =>
      throw UnimplementedError();
  @override
  Future<void> declineJob(String jobId, {String? reason}) async {}
  @override
  Future<JobOpportunityModel?> getJobDetails(String jobId) async => null;
  @override
  Future<List<JobOpportunityModel>> getOpportunities() async => const [];
}

class _StubBookingsRepo implements WorkBookingRepository {
  @override
  Future<WorkBookingModel> cancelBooking(
    String bookingId, {
    required String reason,
  }) => throw UnimplementedError();
  @override
  Future<bool> checkIn(String bookingId) async => true;
  @override
  Future<bool> checkOut(String bookingId) async => true;
  @override
  void clearCache() {}
  @override
  Future<WorkBookingModel> completeBooking(String bookingId) =>
      throw UnimplementedError();
  @override
  Future<WorkBookingModel?> getBookingById(String id) async => null;
  @override
  Future<List<WorkBookingModel>> getBookings() async => const [];
  @override
  Future<WorkBookingModel> proposeSlot(
    String bookingId, {
    required String proposedAt,
    String? note,
  }) => throw UnimplementedError();
}

class _StubSupportRepo implements SupportRepository {
  @override
  Future<SupportTicketModel> createTicket({
    required String category,
    String? subject,
    required String description,
    String? bookingReference,
  }) => throw UnimplementedError();
  @override
  Future<List<SupportCategoryModel>> getCategories() async => const [];
  @override
  Future<SupportTicketModel?> getTicketById(String id) async => null;
  @override
  Future<List<SupportTicketMessageModel>> getTicketMessages(
    String ticketId,
  ) async => const [];
  @override
  Future<List<SupportTicketModel>> getTickets({String? statusFilter}) async =>
      const [];
  @override
  Future<SupportTicketMessageModel> postTicketMessage(
    String ticketId,
    String body,
  ) => throw UnimplementedError();
}

class _StubWorkProfileRepo implements WorkProfileRepository {
  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => const [];
  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [];
  @override
  Future<WorkProfileModel> getWorkProfile() async =>
      const WorkProfileModel(name: 'Test Worker');
  @override
  Future<void> updateAvailability({
    required String engagementPreference,
    required List<String> areaIds,
    required List<Map<String, dynamic>> timeWindows,
  }) async {}
  @override
  Future<void> updateProfile({
    required int experienceYears,
    required List<String> languages,
    required int expectedSalary,
  }) async {}
  @override
  Future<void> updateRoles(List<String> categoryIds) async {}
}

class _StubRatingsRepo implements RatingsRepository {
  @override
  Future<RatingItemModel?> getRatingForBooking(String bookingId) async => null;
  @override
  Future<List<RatingItemModel>> getRatingsList({
    int page = 1,
    int limit = 20,
  }) async => const [];
  @override
  Future<RatingSummaryModel> getRatingSummary() async =>
      const RatingSummaryModel(overallScore: 0, totalReviews: 0);
}

class _StubNotificationsRepo implements NotificationsRepository {
  @override
  Future<void> acknowledgeNotification(
    String id, {
    String eventType = 'RECEIVED',
  }) async {}
  @override
  Future<List<NotificationItemModel>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? unreadOnly,
  }) async => const [];
  @override
  Future<int> getUnreadCount() async => 0;
  @override
  Future<void> markAllAsRead() async {}
  @override
  Future<void> markAsRead(String id) async {}
  @override
  Future<void> registerDeviceToken(String token, {String? platform}) async {}
  @override
  Future<dynamic> sendTestPushNotification({
    required String token,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async => null;
  @override
  Future<void> unbindDeviceToken() async {}
}

Widget _wrapWithOverrides(Widget child) {
  return ProviderScope(
    overrides: [
      draftStorageProvider.overrideWithValue(_StubDraftStorage()),
      onboardingRepositoryProvider.overrideWithValue(_StubOnboardingRepo()),
      jobsRepositoryProvider.overrideWithValue(_StubJobsRepo()),
      workBookingRepositoryProvider.overrideWithValue(_StubBookingsRepo()),
      supportRepositoryProvider.overrideWithValue(_StubSupportRepo()),
      workProfileRepositoryProvider.overrideWithValue(_StubWorkProfileRepo()),
      ratingsRepositoryProvider.overrideWithValue(_StubRatingsRepo()),
      notificationsRepositoryProvider.overrideWithValue(
        _StubNotificationsRepo(),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  group('WorkerHomeScreen stability and layout tests', () {
    testWidgets(
      'clamps out-of-range initialTabIndex without crashing IndexedStack',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithOverrides(const WorkerHomeScreen(initialTabIndex: -2)),
        );
        await tester.pumpAndSettle();

        IndexedStack stack = tester.widget<IndexedStack>(
          find.byType(IndexedStack),
        );
        expect(stack.index, 0);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        await tester.pumpWidget(
          _wrapWithOverrides(const WorkerHomeScreen(initialTabIndex: 99)),
        );
        await tester.pumpAndSettle();

        stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
        expect(stack.index, 3);
      },
    );

    testWidgets(
      'updates active tab via didUpdateWidget and injects bottom clearance for floating bar',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithOverrides(const WorkerHomeScreen(initialTabIndex: 0)),
        );
        await tester.pumpAndSettle();

        var stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
        expect(stack.index, 0);

        final BuildContext stackContext = tester.element(
          find.byType(IndexedStack),
        );
        expect(MediaQuery.paddingOf(stackContext).bottom, greaterThanOrEqualTo(80));

        await tester.pumpWidget(
          _wrapWithOverrides(const WorkerHomeScreen(initialTabIndex: 2)),
        );
        await tester.pumpAndSettle();

        stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
        expect(stack.index, 2);
      },
    );
  });
}

