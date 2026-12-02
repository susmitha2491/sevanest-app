import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/app/verification_route_guard.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/worker_home_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/verification_status_screen.dart';

class MockDemoOnboardingRepo implements OnboardingRepository {
  WorkerProfileModel? mockProfile = const WorkerProfileModel(
    id: 'worker_demo_01',
    name: 'Lakshmi Devi',
    onboardingStatus: 'SUBMITTED',
  );

  VerificationStatusModel? mockStatus = const VerificationStatusModel(
    level: 'VERIFIED',
    applicationStatus: 'VERIFIED',
    checks: [
      CheckViewModel(
        checkType: 'MOBILE_OTP',
        status: 'APPROVED',
        required: true,
      ),
      CheckViewModel(
        checkType: 'IDENTITY',
        status: 'APPROVED',
        required: true,
      ),
    ],
  );

  @override
  Future<WorkerProfileModel> getProfile() async => mockProfile!;

  @override
  Future<VerificationStatusModel> getVerificationStatus() async => mockStatus!;

  @override
  Future<Map<String, dynamic>?> getDraft() async => null;

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {}

  @override
  Future<void> clearDraft() async {}

  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  }) async {}

  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {}

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}

  @override
  Future<void> submitProfileForVerification([
    Map<String, dynamic>? payload,
  ]) async {}

  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {}

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => [];

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async {
    return const DocumentUploadInstructionModel(
      documentId: 'p1',
      checkType: 'PHOTO',
      uploadUrl: 'https://upload.example.com',
      httpMethod: 'PUT',
      contentType: 'image/jpeg',
      maxBytes: 5000000,
    );
  }

  @override
  Future<void> confirmPhotoUpload(String photoId) async {}

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async {
    return DocumentUploadInstructionModel(
      documentId: 'd1',
      checkType: checkType,
      uploadUrl: 'https://upload.example.com',
      httpMethod: 'PUT',
      contentType: contentType,
      maxBytes: 10000000,
    );
  }

  @override
  Future<void> confirmDocumentUpload(String documentId) async {}

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {}

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async => [];

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async => null;

  @override
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  }) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(
    String categoryId,
  ) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => mockProfile!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Worker Verification-to-Activation & Route Guard Security Tests', () {
    testWidgets(
      '1. VerificationStatusScreen strictly does NOT display the Explore App Demo bypass button',
      (tester) async {
        final mockRepo = MockDemoOnboardingRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(mockRepo),
            ],
            child: const MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: VerificationStatusScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // The temporary bypass button must NOT be present
        final demoBtn = find.byKey(const Key('exploreAppDemoButton'));
        expect(demoBtn, findsNothing);
        expect(find.text('Explore App Demo'), findsNothing);
      },
    );

    testWidgets(
      '2. VerificationRouteGuard strictly blocks access when status is VERIFIED (awaiting activation)',
      (tester) async {
        final mockRepo = MockDemoOnboardingRepo();
        mockRepo.mockStatus = const VerificationStatusModel(
          level: 'VERIFIED',
          applicationStatus: 'VERIFIED',
          checks: [
            CheckViewModel(
              checkType: 'IDENTITY',
              status: 'APPROVED',
              required: true,
            ),
          ],
        );

        final container = ProviderContainer(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: VerificationRouteGuard(
                featureName: 'the Worker Home Dashboard',
                child: WorkerHomeScreen(),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Should NOT render WorkerHomeScreen
        expect(find.byType(WorkerHomeScreen), findsNothing);

        // Must display Awaiting Operations Activation messaging
        expect(find.text('Awaiting Operations Activation'), findsOneWidget);
        expect(
          find.text('Status: Awaiting Operations Activation'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '3. VerificationRouteGuard strictly blocks access when status is UNDER_REVIEW',
      (tester) async {
        final mockRepo = MockDemoOnboardingRepo();
        mockRepo.mockStatus = const VerificationStatusModel(
          level: 'UNDER_REVIEW',
          applicationStatus: 'UNDER_REVIEW',
          checks: [],
        );

        final container = ProviderContainer(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: VerificationRouteGuard(
                featureName: 'Job Opportunities',
                child: WorkerHomeScreen(),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Should NOT render WorkerHomeScreen
        expect(find.byType(WorkerHomeScreen), findsNothing);
        expect(find.text('Verification Required'), findsOneWidget);
      },
    );

    testWidgets(
      '4. VerificationRouteGuard permits access to main shell when applicationStatus is ACTIVE',
      (tester) async {
        final mockRepo = MockDemoOnboardingRepo();
        mockRepo.mockStatus = const VerificationStatusModel(
          level: 'VERIFIED',
          applicationStatus: 'ACTIVE',
          checks: [],
        );

        final container = ProviderContainer(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: VerificationRouteGuard(
                featureName: 'the Worker Home Dashboard',
                child: Text('DASHBOARD_UNLOCKED'),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Child widget is permitted
        expect(find.text('DASHBOARD_UNLOCKED'), findsOneWidget);
      },
    );

    testWidgets(
      '5. VerificationStatusScreen displays Awaiting Activation badge and Check Status Again button when status is VERIFIED',
      (tester) async {
        final mockRepo = MockDemoOnboardingRepo();
        mockRepo.mockStatus = const VerificationStatusModel(
          level: 'VERIFIED',
          applicationStatus: 'VERIFIED',
          checks: [
            CheckViewModel(
              checkType: 'IDENTITY',
              status: 'APPROVED',
              required: true,
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(mockRepo),
            ],
            child: const MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: VerificationStatusScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Status badge should indicate awaiting activation
        expect(find.text('VERIFIED • AWAITING ACTIVATION'), findsOneWidget);

        // Primary action should be Check status again, NOT Go to Jobs & Home
        expect(find.byKey(const Key('checkStatusAgainButton')), findsOneWidget);
        expect(find.text('Go to Jobs & Home'), findsNothing);
      },
    );

    testWidgets(
      '6. VerificationStatusScreen displays LIVE FOR WORK badge and Go to Jobs & Home button when status is ACTIVE',
      (tester) async {
        final mockRepo = MockDemoOnboardingRepo();
        mockRepo.mockStatus = const VerificationStatusModel(
          level: 'VERIFIED',
          applicationStatus: 'ACTIVE',
          checks: [
            CheckViewModel(
              checkType: 'IDENTITY',
              status: 'APPROVED',
              required: true,
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(mockRepo),
            ],
            child: const MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: VerificationStatusScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Status badge should indicate live for work
        expect(find.text('LIVE FOR WORK'), findsOneWidget);

        // Go to Jobs & Home button is available
        expect(find.text('Go to Jobs & Home'), findsOneWidget);
      },
    );
  });
}
