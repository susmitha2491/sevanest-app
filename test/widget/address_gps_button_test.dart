import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/services/location_service.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class _MockAddressOnboardingRepo implements OnboardingRepository {
  Map<String, dynamic>? draft;
  Map<String, dynamic>? resolveResponse;

  @override
  Future<WorkerProfileModel?> getProfile() async => null;

  @override
  Future<void> createProfile({required String name, String? dateOfBirth, String? gender}) async {}

  @override
  Future<void> updateProfileStep(Map<String, dynamic> stepData, {String? defaultName}) async {}

  @override
  Future<Map<String, dynamic>?> getDraft() async => draft;

  @override
  Future<void> saveDraft(Map<String, dynamic> d) async {
    draft = d;
  }

  @override
  Future<void> clearDraft() async {
    draft = null;
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(level: 'BASIC', applicationStatus: 'DRAFT');

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async {
    return resolveResponse;
  }

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockLocationService extends LocationService {
  LocationCoordinates? mockCoords;
  LocationException? mockException;

  @override
  Future<LocationCoordinates> getCurrentPosition() async {
    if (mockException != null) {
      throw mockException!;
    }
    return mockCoords ?? const LocationCoordinates(latitude: 12.9352, longitude: 77.6245);
  }
}

void main() {
  testWidgets('Tapping GPS button on AddressScreen retrieves location and updates address fields',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockRepo = _MockAddressOnboardingRepo();
    mockRepo.resolveResponse = {
      'id': 'area_indiranagar',
      'name': 'Indiranagar',
      'city': 'Bengaluru',
      'pincode': '560038',
      'line': 'Near Metro Station',
    };

    final mockLocService = _MockLocationService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(mockRepo),
          locationServiceProvider.overrideWithValue(mockLocService),
        ],
        child: const MaterialApp(
          home: AddressScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify GPS button exists
    final gpsButton = find.byTooltip('Use current location');
    expect(gpsButton, findsOneWidget);

    // Tap GPS button
    await tester.tap(gpsButton);
    await tester.pumpAndSettle();

    // Verify fields populated
    expect(find.text('Indiranagar'), findsWidgets);
    expect(find.text('Bengaluru'), findsWidgets);
    expect(find.text('560038'), findsWidgets);
    expect(find.text('Near Metro Station'), findsWidgets);
    expect(find.text('Current location detected: Indiranagar, Bengaluru'), findsOneWidget);
  });

  testWidgets('Tapping GPS button shows error SnackBar when location permission is denied',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockRepo = _MockAddressOnboardingRepo();
    final mockLocService = _MockLocationService();
    mockLocService.mockException = const LocationException(
      LocationFailureReason.permissionDenied,
      'Location permission was denied. Please allow location access in your device settings.',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(mockRepo),
          locationServiceProvider.overrideWithValue(mockLocService),
        ],
        child: const MaterialApp(
          home: AddressScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final gpsButton = find.byTooltip('Use current location');
    await tester.tap(gpsButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Location permission was denied. Please allow location access in your device settings.'),
      findsOneWidget,
    );
  });
}
