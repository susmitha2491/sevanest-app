import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/register_screen.dart';

void main() {
  group('Mobile Number Input Single-Border UI Verification Tests', () {
    testWidgets('LoginScreen: Mobile input has exactly ONE border and no inner TextFormField border',
        (WidgetTester tester) async {
      tester.binding.window.physicalSizeTestValue = const Size(1080, 2400);
      tester.binding.window.devicePixelRatioTestValue = 2.0;
      addTearDown(() {
        tester.binding.window.clearPhysicalSizeTestValue();
        tester.binding.window.clearDevicePixelRatioTestValue();
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find TextField
      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);

      final textField = tester.widget<TextField>(textFieldFinder);
      final inputDecoration = textField.decoration!;

      // Verify all inner borders of TextField are explicitly InputBorder.none
      expect(inputDecoration.border, equals(InputBorder.none));
      expect(inputDecoration.enabledBorder, equals(InputBorder.none));
      expect(inputDecoration.focusedBorder, equals(InputBorder.none));
      expect(inputDecoration.errorBorder, equals(InputBorder.none));
      expect(inputDecoration.focusedErrorBorder, equals(InputBorder.none));
      expect(inputDecoration.disabledBorder, equals(InputBorder.none));
      expect(inputDecoration.filled, isFalse);

      // Verify initial unfocused outer container border is normal (borderLight)
      final phoneInputContainerFinder = find.ancestor(
        of: textFieldFinder,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).border != null,
        ),
      ).first;

      Container container = tester.widget<Container>(phoneInputContainerFinder);
      BoxDecoration decoration = container.decoration as BoxDecoration;
      Border border = decoration.border as Border;
      expect(border.top.color, equals(AppColors.borderLight));
      expect(border.top.width, equals(1.0));

      // Tap to focus the text field
      await tester.tap(textFieldFinder);
      await tester.pumpAndSettle();

      // When focused, outer container border must update to focused color (AppColors.navy, 1.6)
      container = tester.widget<Container>(phoneInputContainerFinder);
      decoration = container.decoration as BoxDecoration;
      border = decoration.border as Border;
      expect(border.top.color, equals(AppColors.navy));
      expect(border.top.width, equals(1.6));

      // Enter an invalid Indian mobile number
      await tester.enterText(textFieldFinder, '2582555333');
      await tester.pump();

      // Tap "Continue"
      final continueButton = find.text('Continue');
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pumpAndSettle();

      // Error message should appear
      expect(find.text('Please enter a valid Indian mobile number.'), findsOneWidget);

      // When invalid, the outer container border must turn red (AppColors.error, 1.5)
      container = tester.widget<Container>(phoneInputContainerFinder);
      decoration = container.decoration as BoxDecoration;
      border = decoration.border as Border;
      expect(border.top.color, equals(AppColors.error));
      expect(border.top.width, equals(1.5));

      // Inner text field must STILL have InputBorder.none (no double/overlapping border)
      final postErrorField = tester.widget<TextField>(textFieldFinder);
      expect(postErrorField.decoration!.border, equals(InputBorder.none));
      expect(postErrorField.decoration!.focusedBorder, equals(InputBorder.none));
      expect(postErrorField.decoration!.errorBorder, equals(InputBorder.none));
    });

    testWidgets('RegisterScreen: Mobile input has exactly ONE border and no inner TextFormField border',
        (WidgetTester tester) async {
      tester.binding.window.physicalSizeTestValue = const Size(1080, 2400);
      tester.binding.window.devicePixelRatioTestValue = 2.0;
      addTearDown(() {
        tester.binding.window.clearPhysicalSizeTestValue();
        tester.binding.window.clearDevicePixelRatioTestValue();
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFieldFinder = find.byKey(const Key('registerMobileInput'));
      expect(textFieldFinder, findsOneWidget);

      final textField = tester.widget<TextField>(find.descendant(
        of: textFieldFinder,
        matching: find.byType(TextField),
      ));
      final inputDecoration = textField.decoration!;

      expect(inputDecoration.border, equals(InputBorder.none));
      expect(inputDecoration.enabledBorder, equals(InputBorder.none));
      expect(inputDecoration.focusedBorder, equals(InputBorder.none));
      expect(inputDecoration.errorBorder, equals(InputBorder.none));
      expect(inputDecoration.focusedErrorBorder, equals(InputBorder.none));
      expect(inputDecoration.disabledBorder, equals(InputBorder.none));
      expect(inputDecoration.filled, isFalse);

      final phoneInputContainerFinder = find.ancestor(
        of: textFieldFinder,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).border != null,
        ),
      ).first;

      // Focus
      await tester.tap(textFieldFinder);
      await tester.pumpAndSettle();

      Container container = tester.widget<Container>(phoneInputContainerFinder);
      BoxDecoration decoration = container.decoration as BoxDecoration;
      Border border = decoration.border as Border;
      expect(border.top.color, equals(AppColors.navy));

      // Tap Send OTP without number
      final sendOtpButton = find.byKey(const Key('registerSendOtpButton'));
      await tester.ensureVisible(sendOtpButton);
      await tester.tap(sendOtpButton);
      await tester.pumpAndSettle();

      // Outer border must turn red
      container = tester.widget<Container>(phoneInputContainerFinder);
      decoration = container.decoration as BoxDecoration;
      border = decoration.border as Border;
      expect(border.top.color, equals(AppColors.error));
      expect(border.top.width, equals(1.5));
    });

    testWidgets('Small Android screen (320x568 compact): no overflow, proper alignment and spacing',
        (WidgetTester tester) async {
      tester.binding.window.physicalSizeTestValue = const Size(320, 568);
      tester.binding.window.devicePixelRatioTestValue = 1.0;
      addTearDown(() {
        tester.binding.window.clearPhysicalSizeTestValue();
        tester.binding.window.clearDevicePixelRatioTestValue();
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Trigger error state on small screen
      final continueButton = find.text('Continue');
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pumpAndSettle();

      // Ensure error is displayed and no RenderFlex overflow occurs
      expect(find.text('Please enter your mobile number'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
