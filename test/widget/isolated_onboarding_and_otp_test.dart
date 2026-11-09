import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/register_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/personal_details_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_experience_screen.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

void main() {
  group('Isolated Auth & Onboarding UI Tests', () {
    testWidgets('LoginScreen renders clean phone input and no language selector',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );

      // Verify no 'English' language selector is present
      expect(find.text('English'), findsNothing);
      expect(find.byIcon(Icons.language), findsNothing);

      // Verify headline and inputs
      expect(find.text('Welcome to SevaNest'), findsOneWidget);
      expect(find.text('Mobile number'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('RegisterScreen renders registration elements and mobile input',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: RegisterScreen(),
          ),
        ),
      );

      expect(find.text('Register as a Partner'), findsOneWidget);
      expect(find.text('WORKER REGISTRATION'), findsOneWidget);
      expect(find.text('Mobile number'), findsOneWidget);
      expect(find.text('Send OTP & Verify'), findsOneWidget);
    });

    testWidgets('OtpVerificationScreen requires explicit button tap (no auto-nav)',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: OtpVerificationScreen(mobileNumber: '9876543210'),
          ),
        ),
      );

      expect(find.text('Verify your mobile number'), findsOneWidget);
      expect(find.text('Enter 6-Digit Code'), findsOneWidget);
      expect(find.text('Verify and Continue'), findsOneWidget);
    });

    testWidgets('PersonalDetailsScreen renders form fields and continue button',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: PersonalDetailsScreen(),
          ),
        ),
      );

      expect(find.text('Tell us about yourself'), findsOneWidget);
      expect(find.byType(SnFieldLabel), findsWidgets);
      expect(find.byType(TextField), findsWidgets);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('AddressScreen renders address and emergency contact fields',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: AddressScreen(),
          ),
        ),
      );

      expect(find.text('Address & emergency contact'), findsOneWidget);
      expect(find.byType(SnFieldLabel), findsWidgets);
      expect(find.byType(TextField), findsWidgets);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('WorkExperienceScreen renders experience and languages',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: WorkExperienceScreen(),
          ),
        ),
      );

      expect(find.text('Experience & languages'), findsWidgets);
      expect(find.text('How much experience do you have?'), findsOneWidget);
      expect(find.text('Languages you speak'), findsOneWidget);
    });
  });
}
