import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_experience_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class _TestOnboardingRepository implements OnboardingRepository {
  Map<String, dynamic>? draft;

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
  }) async {}

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<Map<String, dynamic>?> getDraft() async => draft;

  @override
  Future<void> saveDraft(Map<String, dynamic> d) async {
    draft = Map<String, dynamic>.from(d);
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
  }) async =>
      null;

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => const [];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [];

  @override
  Future<void> updateRoles(List<String> roleCategoryIds) async {}

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<Widget> _buildScreen(
  WidgetTester tester,
  _TestOnboardingRepository repo,
) async {
  final container = ProviderContainer(
    overrides: [
      onboardingRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);
  await container.read(onboardingStateProvider.notifier).loadInitialProgress();
  return UncontrolledProviderScope(
    key: UniqueKey(),
    container: container,
    child: MaterialApp(
      theme: AppTheme.light,
      routes: {
        RouteNames.workProfile: (_) => const Scaffold(body: Text('Work Profile')),
        RouteNames.workPreferences: (_) =>
            const Scaffold(body: Text('Work Preferences')),
      },
      home: const WorkExperienceScreen(),
    ),
  );
}

void main() {
  group('WorkExperienceScreen category chip visibility and state', () {
    testWidgets(
      'both selected and unselected category chips display readable contrasting text',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repo = _TestOnboardingRepository()
          ..draft = {
            'roles': ['House Maid', 'Babysitter'],
          };

        await tester.pumpWidget(await _buildScreen(tester, repo));
        await tester.pumpAndSettle();

        final maidChipFinder =
            find.byKey(const ValueKey('experienceRoleChip_House Maid'));
        final babysitterChipFinder =
            find.byKey(const ValueKey('experienceRoleChip_Babysitter'));

        expect(maidChipFinder, findsOneWidget);
        expect(babysitterChipFinder, findsOneWidget);
        expect(find.text('House Maid'), findsOneWidget);
        expect(find.text('Babysitter'), findsOneWidget);

        // State 1: House Maid selected, Babysitter unselected
        var maidChip = tester.widget<ChoiceChip>(maidChipFinder);
        var babysitterChip = tester.widget<ChoiceChip>(babysitterChipFinder);

        expect(maidChip.selected, isTrue);
        expect(maidChip.selectedColor, AppColors.primaryLight);
        expect(maidChip.checkmarkColor, Colors.white);
        expect((maidChip.label as Text).style?.color, Colors.white);

        expect(babysitterChip.selected, isFalse);
        expect(babysitterChip.backgroundColor, Colors.white);
        expect(babysitterChip.side?.color, AppColors.lineStrong);
        expect((babysitterChip.label as Text).style?.color, AppColors.navy);

        // Switch to Babysitter
        await tester.tap(babysitterChipFinder);
        await tester.pumpAndSettle();

        // State 2: Babysitter selected, House Maid unselected & still readable
        maidChip = tester.widget<ChoiceChip>(maidChipFinder);
        babysitterChip = tester.widget<ChoiceChip>(babysitterChipFinder);

        expect(maidChip.selected, isFalse);
        expect((maidChip.label as Text).style?.color, AppColors.navy);
        expect(find.text('House Maid'), findsOneWidget);

        expect(babysitterChip.selected, isTrue);
        expect((babysitterChip.label as Text).style?.color, Colors.white);
        expect(find.text('Babysitter'), findsOneWidget);

        // Switch repeatedly between categories
        await tester.tap(maidChipFinder);
        await tester.pumpAndSettle();
        expect(tester.widget<ChoiceChip>(maidChipFinder).selected, isTrue);
        expect(find.text('Babysitter'), findsOneWidget);
      },
    );

    testWidgets(
      'preserves per-category experience and languages when switching and navigating back',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repo = _TestOnboardingRepository()
          ..draft = {
            'roles': ['House Maid', 'Babysitter'],
          };

        await tester.pumpWidget(await _buildScreen(tester, repo));
        await tester.pumpAndSettle();

        // Select 1-2 years for House Maid
        await tester.tap(find.text('1-2 years'));
        await tester.pumpAndSettle();
        expect(find.text('House Maid (2y)'), findsOneWidget);

        // Switch to Babysitter -> 1-2 years should not remain falsely active for Babysitter
        await tester.tap(
          find.byKey(const ValueKey('experienceRoleChip_Babysitter')),
        );
        await tester.pumpAndSettle();

        // Select 3-5 years for Babysitter
        await tester.tap(find.text('3-5 years'));
        await tester.pumpAndSettle();
        expect(find.text('Babysitter (4y)'), findsOneWidget);
        expect(find.text('House Maid (2y)'), findsOneWidget);

        // Switch back to House Maid -> its 1-2 years selection is preserved
        await tester.tap(
          find.byKey(const ValueKey('experienceRoleChip_House Maid')),
        );
        await tester.pumpAndSettle();
        expect(find.text('House Maid (2y)'), findsOneWidget);
        expect(find.text('Babysitter (4y)'), findsOneWidget);

        // Select Hindi language
        await tester.tap(find.text('Hindi'));
        await tester.pumpAndSettle();

        // Navigate backward via header back button and verify draft preserves values
        await tester.tap(find.byKey(const Key('onboardingHeaderBackButton')));
        await tester.pumpAndSettle();

        expect(repo.draft?['roleExperiences'], {'House Maid': 2, 'Babysitter': 4});
        expect(repo.draft?['languages'], contains('hi'));
        expect(find.text('Work Profile'), findsOneWidget);

        // Re-mount WorkExperienceScreen (simulating returning forward)
        await tester.pumpWidget(await _buildScreen(tester, repo));
        await tester.pumpAndSettle();
        expect(find.text('House Maid (2y)'), findsOneWidget);
        expect(find.text('Babysitter (4y)'), findsOneWidget);
      },
    );

    testWidgets(
      'supports 0, 1, and multiple wrapped categories across portrait sizes without overflow',
      (tester) async {
        final sizes = <Size>[
          const Size(320, 640),
          const Size(360, 800),
          const Size(412, 915),
        ];

        for (final size in sizes) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          // Neither category selected
          final emptyRepo = _TestOnboardingRepository()..draft = {'roles': []};
          await tester.pumpWidget(await _buildScreen(tester, emptyRepo));
          await tester.pumpAndSettle();
          expect(find.byType(ChoiceChip), findsNothing);
          expect(tester.takeException(), isNull);

          // Single category selected
          final singleRepo = _TestOnboardingRepository()
            ..draft = {
              'roles': ['House Maid'],
            };
          await tester.pumpWidget(await _buildScreen(tester, singleRepo));
          await tester.pumpAndSettle();
          expect(find.byType(ChoiceChip), findsNothing);
          expect(tester.takeException(), isNull);

          // Multiple categories wrapping cleanly on narrow screens
          final multiRepo = _TestOnboardingRepository()
            ..draft = {
              'roles': [
                'House Maid',
                'Babysitter',
                'Cook / Chef',
                'Elder Care',
              ],
            };
          await tester.pumpWidget(await _buildScreen(tester, multiRepo));
          await tester.pumpAndSettle();

          expect(find.text('House Maid'), findsOneWidget);
          expect(find.text('Babysitter'), findsOneWidget);
          expect(find.text('Cook / Chef'), findsOneWidget);
          expect(find.text('Elder Care'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
      },
    );
  });
}
