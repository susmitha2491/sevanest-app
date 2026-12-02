import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/booking_decision_result_screen.dart';

void main() {
  const testJob = JobOpportunityModel(
    id: 'job_test_01',
    bookingNumber: 'BK-7821',
    serviceTitle: 'Cook & Kitchen Helper',
    serviceCategory: 'COOKING',
    customerName: 'Sunita R.',
    areaName: 'Jubilee Hills',
    city: 'Hyderabad',
    monthlyRate: 9500,
    engagementType: 'DAILY',
    timings: '7:00 AM – 11:00 AM',
    status: 'CONFIRMED',
    startDate: 'Tomorrow, Oct 24',
  );

  testWidgets('renders approved decision result screen correctly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: BookingDecisionResultScreen(
            job: testJob,
            resultType: DecisionResultType.approved,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Title & Subtitle
    expect(find.text('Request Approved'), findsOneWidget);
    expect(find.text('Your response has been recorded.'), findsOneWidget);

    // Verify Reassurance Banner
    expect(
      find.text(
        'This booking has been added to your schedule queue. Our system is syncing your availability in real time.',
      ),
      findsOneWidget,
    );

    // Verify Card Details
    expect(find.text('#BK-7821'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Cook & Kitchen Helper'), findsOneWidget);
    expect(find.text('Verified Household'), findsOneWidget);
    expect(find.text('(Household Protected)'), findsOneWidget);
    expect(find.text('Sunita R.'), findsNothing);

    // Verify What Happens Next
    expect(find.text('What happens next?'), findsOneWidget);
    expect(
      find.textContaining('customer will schedule an interview'),
      findsOneWidget,
    );

    // Verify Buttons
    expect(find.text('View Interview Requests'), findsOneWidget);
    expect(find.text('Back to Booking Requests'), findsOneWidget);
  });

  testWidgets('renders declined decision result screen with custom reason',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: BookingDecisionResultScreen(
            job: testJob,
            resultType: DecisionResultType.declined,
            reason: 'Schedule conflict with morning shift',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Title
    expect(find.text('Request Declined'), findsOneWidget);
    expect(find.text('Declined'), findsOneWidget);

    // Verify Reassurance Banner
    expect(
      find.text(
        'This booking offer has been declined and removed from your queue. Other available requests will continue to match your preferences.',
      ),
      findsOneWidget,
    );

    // Verify Reason Display
    expect(
      find.text('Reason: Schedule conflict with morning shift'),
      findsOneWidget,
    );

    // Verify Buttons
    expect(find.text('Back to Booking Requests'), findsOneWidget);
    expect(find.text('View My Work'), findsOneWidget);
  });
}
