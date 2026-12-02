import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/bank_account_entity.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_analytics_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_summary_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_transaction_item_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/withdrawal_models.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/worker_earnings_view_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/repositories/earnings_repository_impl.dart';
import 'package:sevanest_worker_app/features/earnings/domain/repositories/earnings_repository.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/screens/bank_account_screen.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/screens/wallet_home_screen.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/screens/withdrawal_flow_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/personal_details_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

class _TestOnboardingNotifier extends OnboardingNotifier {
  final WorkerProfileModel _profile;
  _TestOnboardingNotifier(this._profile);

  @override
  OnboardingWizardState build() {
    return OnboardingWizardState(profile: _profile);
  }
}

class _TestAuthNotifier extends AuthNotifier {
  final AuthSession _session;
  _TestAuthNotifier(this._session);

  @override
  AuthState build() {
    return AuthState(session: _session);
  }
}

class _MockEarningsRepository implements EarningsRepository {
  WalletSummaryModel mockSummary = const WalletSummaryModel(
    availableBalanceMinor: 450000,
    pendingEarningsMinor: 50000,
    totalEarningsMinor: 500000,
    totalPaidMinor: 100000,
    currency: 'INR',
    updatedAt: '2026-11-06T12:00:00Z',
  );

  List<WorkerBankAccountModel> mockBankAccounts = [
    const WorkerBankAccountModel(
      id: 'acc-uuid-1',
      accountHolderName: 'Ramesh Kumar',
      bankName: 'State Bank of India',
      accountNumberMasked: '••••••••9012',
      ifscCode: 'SBIN0001234',
      verificationStatus: 'VERIFIED',
      isPrimary: true,
    ),
  ];

  WalletAnalyticsResponse mockAnalytics = const WalletAnalyticsResponse(
    period: 'THIS_MONTH',
    from: '2026-11-01',
    to: '2026-11-30',
    totalEarningsMinor: 450000,
    completedShiftsCount: 6,
    dailyEarnings: [
      DailyEarningsItem(
        date: '2026-11-05',
        earningsMinor: 150000,
        shiftsCount: 2,
      ),
    ],
    categoryBreakdown: [
      CategoryEarningsItem(
        categoryCode: 'COOK',
        categoryName: 'Cooking & Meal Prep',
        earningsMinor: 300000,
        completedShiftsCount: 4,
        percentage: 66.67,
      ),
    ],
  );

  @override
  Future<WorkerEarningsViewModel> getEarnings({int page = 1, int limit = 20}) async =>
      const WorkerEarningsViewModel();

  @override
  Future<WalletSummaryModel> getWalletSummary() async => mockSummary;

  @override
  Future<List<WorkerBankAccountModel>> listBankAccounts() async =>
      mockBankAccounts;

  @override
  Future<WorkerBankAccountModel> createBankAccount(
      CreateWorkerBankAccountDto dto) async {
    final newAcc = WorkerBankAccountModel(
      id: 'acc-${mockBankAccounts.length + 1}',
      accountHolderName: dto.accountHolderName,
      bankName: dto.bankName,
      accountNumberMasked: '••••••••${dto.accountNumber.substring(dto.accountNumber.length - 4)}',
      ifscCode: dto.ifscCode,
      verificationStatus: 'PENDING',
      isPrimary: dto.isPrimary,
    );
    mockBankAccounts.add(newAcc);
    return newAcc;
  }

  @override
  Future<WorkerBankAccountModel> updateBankAccount(
      String accountId, UpdateWorkerBankAccountDto dto) async {
    final idx = mockBankAccounts.indexWhere((a) => a.id == accountId);
    if (idx != -1) {
      final updated = mockBankAccounts[idx].copyWith(
        accountHolderName: dto.accountHolderName,
        bankName: dto.bankName,
        ifscCode: dto.ifscCode,
        isPrimary: dto.isPrimary,
      );
      mockBankAccounts[idx] = updated;
      return updated;
    }
    throw Exception('Bank account not found');
  }

  @override
  Future<void> deleteBankAccount(String accountId) async {
    mockBankAccounts.removeWhere((a) => a.id == accountId);
  }

  @override
  Future<WalletAnalyticsResponse> getWalletAnalytics({
    String period = 'THIS_MONTH',
    String? from,
    String? to,
  }) async =>
      mockAnalytics;

  @override
  Future<WalletTransactionPageResponse> getWalletTransactions({
    int page = 1,
    int limit = 20,
    String? type,
    String? status,
  }) async =>
      const WalletTransactionPageResponse(data: []);

  @override
  Future<WithdrawalRecordModel> requestWithdrawal(CreateWithdrawalDto dto) async {
    return WithdrawalRecordModel(
      id: 'wd-created-123',
      amountMinor: dto.amountMinor,
      currency: 'INR',
      status: 'REQUESTED',
      bankAccountId: dto.bankAccountId,
      bankAccountMasked: 'State Bank of India (••••••••9012)',
      failureReason: null,
      requestedAt: '2026-11-06T14:00:00Z',
    );
  }

  @override
  Future<PayoutPageResponse> listPayouts({
    int page = 1,
    int limit = 20,
    String? status,
  }) async =>
      const PayoutPageResponse(data: []);

  @override
  Future<WithdrawalRecordModel> getPayout(String payoutId) async =>
      WithdrawalRecordModel(
        id: payoutId,
        amountMinor: 25000,
        currency: 'INR',
        status: 'REQUESTED',
        bankAccountId: 'acc-1',
        bankAccountMasked: '••••••••9012',
        failureReason: null,
        requestedAt: '2026-11-06T14:00:00Z',
      );
}

void main() {
  testWidgets('1. WalletHomeScreen displays live available balance, pending earnings, and category breakdown', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    final mockRepo = _MockEarningsRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          earningsRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(
          home: WalletHomeScreen(),
        ),
      ),
    );

    // Initial load
    await tester.pumpAndSettle();

    // Verify converted rupee amounts from paise (Available balance & Period earnings)
    expect(find.text('₹4500.00'), findsNWidgets(2));
    expect(find.text('₹500.00'), findsOneWidget); // Pending earnings
    expect(find.text('₹5000.00'), findsOneWidget); // Total earned

    // Verify primary bank card
    expect(find.text('State Bank of India'), findsOneWidget);
    expect(find.text('••••••••9012 • IFSC: SBIN0001234'), findsOneWidget);
    expect(find.text('VERIFIED'), findsOneWidget);

    // Verify category breakdown UI label mapping
    expect(find.text('Cooking & Meal Prep'), findsOneWidget);
    expect(find.text('₹3000.00 (66.7%)'), findsOneWidget);
  });

  testWidgets('2. BankAccountScreen lists bank accounts and displays Add Bank Account sheet with validation', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    final mockRepo = _MockEarningsRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          earningsRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(
          home: BankAccountScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify listed account
    expect(find.text('Saved Bank Accounts'), findsOneWidget);
    expect(find.text('State Bank of India'), findsOneWidget);
    expect(find.text('••••••••9012'), findsOneWidget);
    expect(find.text('Primary'), findsOneWidget);

    // Tap Add Account FAB
    final addFab = find.byType(FloatingActionButton);
    expect(addFab, findsOneWidget);
    await tester.tap(addFab);
    await tester.pumpAndSettle();

    // Verify Add Bank Account modal opened
    expect(find.text('Add Bank Account'), findsOneWidget);
    expect(find.text('Account Holder Name'), findsOneWidget);
    expect(find.text('IFSC Code'), findsOneWidget);

    // Tap Link Account without entering data to trigger field validators
    final linkButton = find.widgetWithText(ElevatedButton, 'Link Account');
    expect(linkButton, findsOneWidget);
    await tester.ensureVisible(linkButton);
    await tester.tap(linkButton);
    await tester.pumpAndSettle();

    expect(find.text('Account holder name is required'), findsOneWidget);
    expect(find.text('Bank name is required'), findsOneWidget);
    expect(find.text('Account number is required'), findsOneWidget);
    expect(find.text('IFSC code is required'), findsOneWidget);
  });

  testWidgets('3. WithdrawalFlowScreen enforces minimum ₹100 and confirms withdrawal with REQUESTED status', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    final mockRepo = _MockEarningsRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          earningsRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(
          home: WithdrawalFlowScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify balance display
    expect(find.text('₹4500.00'), findsOneWidget);
    expect(find.text('State Bank of India'), findsOneWidget);

    // Enter less than ₹100
    final amountField = find.byType(TextField);
    await tester.enterText(amountField, '50');
    final continueButton = find.widgetWithText(ElevatedButton, 'Continue to Review →');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    // Verify minimum validation error
    expect(find.text('Minimum withdrawal amount is ₹100.00 (10,000 paise)'), findsOneWidget);

    // Enter valid ₹250
    await tester.enterText(amountField, '250');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    // Review Step
    expect(find.text('Review Withdrawal'), findsOneWidget);
    expect(find.text('₹250.00'), findsOneWidget);
    expect(find.text('Confirm & Submit Request'), findsOneWidget);

    // Submit Request
    final confirmButton = find.widgetWithText(ElevatedButton, 'Confirm & Submit Request');
    await tester.ensureVisible(confirmButton);
    await tester.tap(confirmButton);
    await tester.pumpAndSettle();

    // Success Step (Truthful status, not "Paid")
    expect(find.text('Withdrawal Requested'), findsNWidgets(2));
    expect(find.text('Withdrawal Submitted'), findsOneWidget);
    expect(find.text('Back to Wallet'), findsOneWidget);
  });

  testWidgets('4. PersonalDetailsScreen restores Date of Birth and Gender and displays options', (tester) async {
    const testProfile = WorkerProfileModel(
      name: 'Pooja Verma',
      dateOfBirth: '1998-05-20',
      gender: 'FEMALE',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingStateProvider.overrideWith(
            () => _TestOnboardingNotifier(testProfile),
          ),
          authStateProvider.overrideWith(
            () => _TestAuthNotifier(
              const AuthSession(
                workerId: 'w-1',
                mobile: '9876543210',
                accessToken: 'tok',
                refreshToken: 'ref',
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          home: PersonalDetailsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify name restored
    expect(find.text('Pooja Verma'), findsOneWidget);
    // Verify date of birth restored and formatted
    expect(find.text('20/05/1998'), findsOneWidget);
    // Verify gender options exist
    expect(find.text('Female'), findsOneWidget);
    expect(find.text('Male'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);
    expect(find.text('Prefer not to say'), findsOneWidget);
  });
}
