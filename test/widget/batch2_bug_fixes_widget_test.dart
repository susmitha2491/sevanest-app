import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/document_validation_utils.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step1_profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step2_kyc_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step4_reference_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step5_roles_languages_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class MockImagePickerPlatform extends ImagePickerPlatform {
  String? returnPath;
  ImageSource? lastSource;

  @override
  Future<LostDataResponse> getLostData() async => LostDataResponse.empty();

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    lastSource = source;
    if (returnPath != null) return XFile(returnPath!);
    return null;
  }
}

File createTempTestImageFile(String name, int sizeBytes) {
  final tempDir = Directory.systemTemp.createTempSync('photo_test_');
  final file = File('${tempDir.path}/$name');
  // Valid 1x1 PNG header so Flutter's FileImage decodes cleanly
  const pngHeader = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
    0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ];
  final bytes = Uint8List(sizeBytes);
  for (var i = 0; i < pngHeader.length && i < sizeBytes; i++) {
    bytes[i] = pngHeader[i];
  }
  file.writeAsBytesSync(bytes);
  return file;
}

Future<void> pumpWithRealIo(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

class MockBatch2OnboardingRepo implements OnboardingRepository {
  List<String> lastUpdatedRoles = [];
  Map<String, dynamic>? lastUpdatedStepData;
  Map<String, dynamic>? savedDraft;

  @override
  Future<WorkerProfileModel?> getProfile() async => null;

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
  }) async {
    lastUpdatedStepData = stepData;
  }

  @override
  Future<void> updateRoles(List<String> categoryIds) async {
    lastUpdatedRoles = categoryIds;
  }

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async => const DocumentUploadInstructionModel(
    documentId: 'photo_mock',
    checkType: 'PHOTO',
    uploadUrl: 'https://mock.upload/photo',
    httpMethod: 'PUT',
    contentType: 'image/jpeg',
    maxBytes: 10485760,
  );

  @override
  Future<void> confirmPhotoUpload(String photoId) async {}

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async => const DocumentUploadInstructionModel(
    documentId: 'doc_mock',
    checkType: 'IDENTITY',
    uploadUrl: 'https://mock.upload/doc',
    httpMethod: 'PUT',
    contentType: 'application/pdf',
    maxBytes: 10485760,
  );

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {}

  @override
  Future<void> confirmDocumentUpload(String documentId) async {}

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
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [
    {'id': 'cat-1', 'name': 'House Cleaning', 'code': 'CLEANING'},
    {'id': 'cat-2', 'name': 'Cooking & Chef', 'code': 'COOKING'},
    {'id': 'cat-3', 'name': 'Elderly Care', 'code': 'ELDERLY'},
  ];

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
  Future<Map<String, dynamic>?> getServiceCategoryById(String categoryId) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {}

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'NOT_STARTED',
        requiredChecks: [],
        checks: [],
      );

  @override
  Future<Map<String, dynamic>?> getDraft() async => savedDraft;

  @override
  Future<void> saveDraft(Map<String, dynamic> data) async {
    savedDraft = data;
  }

  @override
  Future<void> clearDraft() async {
    savedDraft = null;
  }

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => const WorkerProfileModel(id: 'wp_1', name: 'Test Worker');
}

class TestOnboardingNotifier extends OnboardingNotifier {
  final OnboardingWizardState _initial;
  TestOnboardingNotifier(this._initial);

  @override
  OnboardingWizardState build() => _initial;
}

Widget createTestApp(
  Widget child, {
  OnboardingRepository? repo,
  OnboardingWizardState? initialState,
}) {
  return ProviderScope(
    overrides: [
      onboardingRepositoryProvider.overrideWithValue(
        repo ?? MockBatch2OnboardingRepo(),
      ),
      if (initialState != null)
        onboardingStateProvider.overrideWith(
          () => TestOnboardingNotifier(initialState),
        ),
    ],
    child: MaterialApp(
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('BUG-002: Profile Photo Max 10MB Limit Widget Tests', () {
    testWidgets('Step 1 renders upload button and enforces empty validation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(OnboardingStep1ProfilePhotoScreen(onNext: () {})),
      );
      await tester.pumpAndSettle();

      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      expect(nextBtn, findsOneWidget);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Please upload or select a clear profile photo to continue.'),
        findsOneWidget,
      );
    });

    testWidgets('A 5MB image displays its actual size and is accepted upon Continue', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final original = ImagePickerPlatform.instance;
      final mock = MockImagePickerPlatform();
      ImagePickerPlatform.instance = mock;
      addTearDown(() => ImagePickerPlatform.instance = original);

      final tempFile = createTempTestImageFile('test_5mb.jpg', 5 * 1024 * 1024);
      addTearDown(() {
        try {
          if (tempFile.parent.existsSync()) {
            tempFile.parent.deleteSync(recursive: true);
          }
        } catch (_) {}
      });
      mock.returnPath = tempFile.path;

      bool nextCalled = false;
      await tester.pumpWidget(
        createTestApp(OnboardingStep1ProfilePhotoScreen(onNext: () => nextCalled = true)),
      );
      await tester.pumpAndSettle();

      final galleryBtn = find.widgetWithText(OutlinedButton, 'From Gallery');
      await tester.ensureVisible(galleryBtn);
      await tester.tap(galleryBtn);
      await pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('selectedPhotoSizeText')), findsOneWidget);
      expect(find.text('Selected image size: 5.0 MB'), findsOneWidget);
      expect(find.text('Photo looks good!'), findsOneWidget);

      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      expect(nextCalled, isTrue);
    });

    testWidgets('A 10MB image displays its actual size and is accepted', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final original = ImagePickerPlatform.instance;
      final mock = MockImagePickerPlatform();
      ImagePickerPlatform.instance = mock;
      addTearDown(() => ImagePickerPlatform.instance = original);

      final tempFile = createTempTestImageFile(
        'test_10mb.jpg',
        DocumentValidationUtils.maxFileSize10Mb,
      );
      addTearDown(() {
        try {
          if (tempFile.parent.existsSync()) {
            tempFile.parent.deleteSync(recursive: true);
          }
        } catch (_) {}
      });
      mock.returnPath = tempFile.path;

      bool nextCalled = false;
      await tester.pumpWidget(
        createTestApp(OnboardingStep1ProfilePhotoScreen(onNext: () => nextCalled = true)),
      );
      await tester.pumpAndSettle();

      final galleryBtn = find.widgetWithText(OutlinedButton, 'From Gallery');
      await tester.ensureVisible(galleryBtn);
      await tester.tap(galleryBtn);
      await pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('selectedPhotoSizeText')), findsOneWidget);
      expect(find.text('Selected image size: 10.0 MB'), findsOneWidget);
      expect(find.text('Photo looks good!'), findsOneWidget);

      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      expect(nextCalled, isTrue);
    });

    testWidgets(
      'An image larger than 10MB displays its actual size and is rejected, blocking Continue',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final original = ImagePickerPlatform.instance;
        final mock = MockImagePickerPlatform();
        ImagePickerPlatform.instance = mock;
        addTearDown(() => ImagePickerPlatform.instance = original);

        final tempFile = createTempTestImageFile(
          'test_12_5mb.jpg',
          (12.5 * 1024 * 1024).round(),
        );
        addTearDown(() {
          try {
            if (tempFile.parent.existsSync()) {
              tempFile.parent.deleteSync(recursive: true);
            }
          } catch (_) {}
        });
        mock.returnPath = tempFile.path;

        bool nextCalled = false;
        await tester.pumpWidget(
          createTestApp(OnboardingStep1ProfilePhotoScreen(onNext: () => nextCalled = true)),
        );
        await tester.pumpAndSettle();

        final galleryBtn = find.widgetWithText(OutlinedButton, 'From Gallery');
        await tester.ensureVisible(galleryBtn);
        await tester.tap(galleryBtn);
        await pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('selectedPhotoSizeText')), findsOneWidget);
        expect(find.text('Selected image size: 12.5 MB'), findsOneWidget);
        expect(
          find.text('Image size exceeds the 10MB limit. Please select a smaller image.'),
          findsWidgets,
        );
        expect(find.text('Photo looks good!'), findsNothing);

        final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(nextCalled, isFalse);
      },
    );

    testWidgets(
      'Selecting a new image updates the displayed size and removing clears it',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final original = ImagePickerPlatform.instance;
        final mock = MockImagePickerPlatform();
        ImagePickerPlatform.instance = mock;
        addTearDown(() => ImagePickerPlatform.instance = original);

        final temp5mb = createTempTestImageFile('test_5mb.jpg', 5 * 1024 * 1024);
        final temp8mb = createTempTestImageFile('test_8mb.jpg', 8 * 1024 * 1024);
        addTearDown(() {
          try {
            if (temp5mb.parent.existsSync()) {
              temp5mb.parent.deleteSync(recursive: true);
            }
          } catch (_) {}
          try {
            if (temp8mb.parent.existsSync()) {
              temp8mb.parent.deleteSync(recursive: true);
            }
          } catch (_) {}
        });

        await tester.pumpWidget(
          createTestApp(OnboardingStep1ProfilePhotoScreen(onNext: () {})),
        );
        await tester.pumpAndSettle();

        // 1. Pick 5MB image
        mock.returnPath = temp5mb.path;
        final galleryBtn = find.widgetWithText(OutlinedButton, 'From Gallery');
        await tester.ensureVisible(galleryBtn);
        await tester.tap(galleryBtn);
        await pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(find.text('Selected image size: 5.0 MB'), findsOneWidget);

        // 2. Pick 8MB image -> size immediately updates
        mock.returnPath = temp8mb.path;
        await tester.ensureVisible(galleryBtn);
        await tester.tap(galleryBtn);
        await pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(find.text('Selected image size: 8.0 MB'), findsOneWidget);
        expect(find.text('Selected image size: 5.0 MB'), findsNothing);

        // 3. Remove photo -> size text is cleared
        final removeBtn = find.widgetWithText(TextButton, 'Remove photo');
        expect(removeBtn, findsOneWidget);
        await tester.ensureVisible(removeBtn);
        await tester.tap(removeBtn);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('selectedPhotoSizeText')), findsNothing);
        expect(find.text('Photo guidelines'), findsOneWidget);
      },
    );

    testWidgets('Both Gallery and Take Photo follow the same size validation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final original = ImagePickerPlatform.instance;
      final mock = MockImagePickerPlatform();
      ImagePickerPlatform.instance = mock;
      addTearDown(() => ImagePickerPlatform.instance = original);

      final tempOversized = createTempTestImageFile(
        'test_20mb.jpg',
        20 * 1024 * 1024,
      );
      addTearDown(() {
        try {
          if (tempOversized.parent.existsSync()) {
            tempOversized.parent.deleteSync(recursive: true);
          }
        } catch (_) {}
      });
      mock.returnPath = tempOversized.path;

      await tester.pumpWidget(
        createTestApp(OnboardingStep1ProfilePhotoScreen(onNext: () {})),
      );
      await tester.pumpAndSettle();

      // Test Take Photo (Camera)
      final takePhotoBtn = find.widgetWithText(OutlinedButton, 'Take Photo');
      await tester.ensureVisible(takePhotoBtn);
      await tester.tap(takePhotoBtn);
      await pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      expect(mock.lastSource, equals(ImageSource.camera));
      expect(find.text('Selected image size: 20.0 MB'), findsOneWidget);
      expect(
        find.text('Image size exceeds the 10MB limit. Please select a smaller image.'),
        findsWidgets,
      );

      // Remove photo to reset
      final removeBtn = find.widgetWithText(TextButton, 'Remove photo');
      await tester.ensureVisible(removeBtn);
      await tester.tap(removeBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('selectedPhotoSizeText')), findsNothing);

      // Test From Gallery
      final galleryBtn = find.widgetWithText(OutlinedButton, 'From Gallery');
      await tester.ensureVisible(galleryBtn);
      await tester.tap(galleryBtn);
      await pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      expect(mock.lastSource, equals(ImageSource.gallery));
      expect(find.text('Selected image size: 20.0 MB'), findsOneWidget);
      expect(
        find.text('Image size exceeds the 10MB limit. Please select a smaller image.'),
        findsWidgets,
      );
    });
  });

  group('BUG-003 & BUG-004: Aadhaar PDF Only and Required KYC Asterisks', () {
    testWidgets('Displays visible red asterisk beside all required KYC document labels', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(OnboardingStep2KycScreen(onNext: () {})),
      );
      await tester.pumpAndSettle();

      // Check required labels exist
      expect(find.text('Identity Proof (Aadhaar / Gov ID)'), findsOneWidget);
      expect(find.text('Residential Address Proof'), findsOneWidget);
      expect(find.text('Criminal Record Self-Declaration'), findsOneWidget);

      // Verify red asterisks are present
      final redAsterisks = find.byWidgetPredicate((widget) {
        if (widget is Text && widget.data == '*') {
          return widget.style?.color == AppColors.error;
        }
        return false;
      });
      // At least 3 red asterisks for Identity, Address, and Criminal declaration
      expect(redAsterisks, findsAtLeastNWidgets(3));
    });

    testWidgets('Rejects non-PDF Aadhaar file upon submission', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const initialState = OnboardingWizardState(
        draftData: {
          'isAadhaarUploaded': true,
          'aadhaarFileName': 'aadhaar_photo.jpg',
          'criminalSelfDeclarationConfirmed': true,
        },
      );

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep2KycScreen(onNext: () {}),
          initialState: initialState,
        ),
      );
      await tester.pumpAndSettle();

      final checkbox = find.byKey(const Key('criminalDeclarationCheckbox'));
      if (checkbox.evaluate().isNotEmpty) {
        await tester.tap(checkbox);
        await tester.pumpAndSettle();
      }

      // Tap Next with non-PDF aadhaar
      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(
        find.text(DocumentValidationUtils.invalidPdfFormatMessage),
        findsOneWidget,
      );
    });
  });

  group('BUG-008: Work Reference Document Optional & PDF Enforcement', () {
    testWidgets('Work Reference is strictly optional and allows proceeding without file', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool nextCalled = false;
      await tester.pumpWidget(
        createTestApp(
          OnboardingStep4ReferenceScreen(
            onNext: () {
              nextCalled = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Reference document title shows optional
      expect(
        find.text('Reference / Experience Letter (Optional)'),
        findsOneWidget,
      );

      // Fill in employer details
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Rajesh Sharma',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        '9876543210',
      );
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'Previous Employer',
      );
      await tester.pumpAndSettle();

      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      // Proceeded without uploading reference document
      expect(nextCalled, isTrue);
    });
  });

  group('BUG-009: Your Services "Other" Option & Custom Input', () {
    testWidgets('Selecting "Other" displays custom service text field', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep5RolesLanguagesScreen(onNext: () {}),
        ),
      );
      await tester.pumpAndSettle();

      final otherServiceChip = find.byKey(const Key('otherServiceChip'));
      expect(otherServiceChip, findsOneWidget);

      // Tap Other service chip
      await tester.ensureVisible(otherServiceChip);
      await tester.tap(otherServiceChip);
      await tester.pumpAndSettle();

      // Input field appears
      final inputField = find.byKey(const Key('otherServiceInputField'));
      expect(inputField, findsOneWidget);

      // Tap Next while custom service is empty
      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please specify your other service.'), findsOneWidget);
    });

    testWidgets('Entering custom service preserves other selected roles on submission', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool nextCalled = false;
      final repo = MockBatch2OnboardingRepo();

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep5RolesLanguagesScreen(
            onNext: () {
              nextCalled = true;
            },
          ),
          repo: repo,
        ),
      );
      await tester.pumpAndSettle();

      // House Cleaning is selected by default; also select Other
      final otherChip = find.byKey(const Key('otherServiceChip'));
      await tester.ensureVisible(otherChip);
      await tester.tap(otherChip);
      await tester.pumpAndSettle();

      // Enter custom service name
      final inputField = find.byKey(const Key('otherServiceInputField'));
      await tester.enterText(inputField, 'Pet Care');
      await tester.pumpAndSettle();

      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(nextCalled, isTrue);
      // Valid backend category ID is sent to updateRoles
      expect(repo.lastUpdatedRoles, contains('cat-1')); // House Cleaning
      // Custom non-UUID slug is not sent in categoryIds to avoid UUID validation error (BUG-017)
      expect(repo.lastUpdatedRoles.contains('cat-pet-care'), isFalse);
    });
  });

  group('BUG-010: Languages Multi-Option and "Other" Custom Language', () {
    testWidgets('Languages Spoken displays more than 7 languages plus Other', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep5RolesLanguagesScreen(onNext: () {}),
        ),
      );
      await tester.pumpAndSettle();

      // Verify extended languages
      expect(find.widgetWithText(FilterChip, 'Gujarati'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Malayalam'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Punjabi'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Urdu'), findsOneWidget);

      // Verify Other language chip
      final otherLanguageChip = find.byKey(const Key('otherLanguageChip'));
      expect(otherLanguageChip, findsOneWidget);
    });

    testWidgets('Selecting Other language displays input and validates non-empty', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep5RolesLanguagesScreen(onNext: () {}),
        ),
      );
      await tester.pumpAndSettle();

      final otherLanguageChip = find.byKey(const Key('otherLanguageChip'));
      await tester.ensureVisible(otherLanguageChip);
      await tester.tap(otherLanguageChip);
      await tester.pumpAndSettle();

      // Custom language input appears
      final inputField = find.byKey(const Key('otherLanguageInputField'));
      expect(inputField, findsOneWidget);

      // Submit while empty
      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please specify your other language.'), findsOneWidget);
    });

    testWidgets('Submitting custom language preserves existing languages and derives code', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool nextCalled = false;
      final repo = MockBatch2OnboardingRepo();

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep5RolesLanguagesScreen(
            onNext: () {
              nextCalled = true;
            },
          ),
          repo: repo,
        ),
      );
      await tester.pumpAndSettle();

      // Select Other language
      final otherLanguageChip = find.byKey(const Key('otherLanguageChip'));
      await tester.ensureVisible(otherLanguageChip);
      await tester.tap(otherLanguageChip);
      await tester.pumpAndSettle();

      final inputField = find.byKey(const Key('otherLanguageInputField'));
      await tester.enterText(inputField, 'Konkani');
      await tester.pumpAndSettle();

      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(nextCalled, isTrue);
      final submittedLangs = repo.lastUpdatedStepData?['languages'] as List?;
      expect(submittedLangs, isNotNull);
      expect(submittedLangs, contains('hi')); // Default Hindi preserved
      expect(submittedLangs, contains('en')); // Default English preserved
      expect(submittedLangs, contains('ko')); // Custom Konkani included
    });
  });
}
