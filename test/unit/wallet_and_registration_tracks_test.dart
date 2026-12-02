import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/bank_account_entity.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_analytics_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_summary_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_transaction_item_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/withdrawal_models.dart';
import 'package:sevanest_worker_app/features/earnings/data/repositories/earnings_repository_impl.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

class _FakeTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}
  @override
  Future<String?> getAccessToken() async => 'test-bearer-token';
  @override
  Future<String?> getRefreshToken() async => 'test-refresh-token';
  @override
  Future<String?> getWorkerId() async => 'worker-test-uuid';
  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class _MockApiClient extends ApiClient {
  _MockApiClient() : super(tokenStorage: _FakeTokenStorage());

  String? lastGetPath;
  Map<String, dynamic>? lastGetQueryParams;
  String? lastPostPath;
  dynamic lastPostBody;
  String? lastPutPath;
  dynamic lastPutBody;
  String? lastDeletePath;

  dynamic mockGetResponse;
  dynamic mockPostResponse;
  dynamic mockPutResponse;
  dynamic mockDeleteResponse;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastGetPath = path;
    lastGetQueryParams = queryParams;
    return mockGetResponse;
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastPostPath = path;
    lastPostBody = body;
    return mockPostResponse;
  }

  @override
  Future<dynamic> put(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastPutPath = path;
    lastPutBody = body;
    return mockPutResponse;
  }

  @override
  Future<dynamic> delete(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastDeletePath = path;
    return mockDeleteResponse;
  }
}

void main() {
  group('Track 1: Worker Wallet Summary Contract & Calculations', () {
    test('WalletSummaryModel parses minor units and converts to rupees accurately', () {
      final json = {
        'availableBalanceMinor': 450000,
        'pendingEarningsMinor': 50000,
        'totalEarningsMinor': 500000,
        'totalPaidMinor': 100000,
        'currency': 'INR',
        'updatedAt': '2026-11-06T12:00:00Z',
      };

      final model = WalletSummaryModel.fromJson(json);

      expect(model.availableBalanceMinor, 450000);
      expect(model.availableBalanceRupees, 4500.0);
      expect(model.pendingEarningsMinor, 50000);
      expect(model.pendingEarningsRupees, 500.0);
      expect(model.totalEarningsMinor, 500000);
      expect(model.totalEarningsRupees, 5000.0);
      expect(model.totalPaidMinor, 100000);
      expect(model.totalPaidRupees, 1000.0);
      expect(model.currency, 'INR');
      expect(model.updatedAt, '2026-11-06T12:00:00Z');
    });

    test('EarningsRepositoryImpl.getWalletSummary calls GET /api/v1/workers/me/wallet/summary', () async {
      final client = _MockApiClient();
      client.mockGetResponse = {
        'availableBalanceMinor': 250000,
        'pendingEarningsMinor': 75000,
        'totalEarningsMinor': 325000,
        'totalPaidMinor': 0,
        'currency': 'INR',
        'updatedAt': '2026-11-06T10:00:00Z',
      };

      final repo = EarningsRepositoryImpl(apiClient: client);
      final summary = await repo.getWalletSummary();

      expect(client.lastGetPath, '/api/v1/workers/me/wallet/summary');
      expect(summary.availableBalanceRupees, 2500.0);
      expect(summary.pendingEarningsRupees, 750.0);
    });
  });

  group('Track 2: Bank Account Management Contract & Validation', () {
    test('IFSC code regex validates uppercase Indian IFSC format correctly', () {
      final ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');

      expect(ifscRegex.hasMatch('SBIN0004210'), isTrue);
      expect(ifscRegex.hasMatch('HDFC0001234'), isTrue);
      expect(ifscRegex.hasMatch('ICIC0000001'), isTrue);

      // Rejects lowercase
      expect(ifscRegex.hasMatch('sbin0004210'), isFalse);
      // Rejects 5th digit not 0
      expect(ifscRegex.hasMatch('SBIN1004210'), isFalse);
      // Rejects too short or long
      expect(ifscRegex.hasMatch('SBIN00421'), isFalse);
      expect(ifscRegex.hasMatch('SBIN000042100'), isFalse);
    });

    test('Account number regex validates 9 to 18 digits numeric', () {
      final accRegex = RegExp(r'^\d{9,18}$');

      expect(accRegex.hasMatch('123456789'), isTrue); // 9 digits
      expect(accRegex.hasMatch('123456789012'), isTrue); // 12 digits
      expect(accRegex.hasMatch('123456789012345678'), isTrue); // 18 digits

      expect(accRegex.hasMatch('12345678'), isFalse); // 8 digits (too short)
      expect(accRegex.hasMatch('1234567890123456789'), isFalse); // 19 digits (too long)
      expect(accRegex.hasMatch('12345ABCD678'), isFalse); // Contains letters
    });

    test('EarningsRepositoryImpl CRUD operations call correct endpoints', () async {
      final client = _MockApiClient();
      final repo = EarningsRepositoryImpl(apiClient: client);

      // 1. List
      client.mockGetResponse = [
        {
          'id': 'acc-1',
          'accountHolderName': 'Ramesh Kumar',
          'bankName': 'State Bank of India',
          'accountNumberMasked': '••••••••9012',
          'ifscCode': 'SBIN0001234',
          'verificationStatus': 'VERIFIED',
          'isPrimary': true,
        }
      ];
      final accounts = await repo.listBankAccounts();
      expect(client.lastGetPath, '/api/v1/workers/me/bank-accounts');
      expect(accounts.length, 1);
      expect(accounts.first.isVerified, isTrue);
      expect(accounts.first.isPrimary, isTrue);

      // 2. Create
      client.mockPostResponse = {
        'id': 'acc-2',
        'accountHolderName': 'Ramesh Kumar',
        'bankName': 'HDFC Bank',
        'accountNumberMasked': '••••••••4321',
        'ifscCode': 'HDFC0001234',
        'verificationStatus': 'PENDING',
        'isPrimary': false,
      };
      const createDto = CreateWorkerBankAccountDto(
        accountHolderName: 'Ramesh Kumar',
        bankName: 'HDFC Bank',
        accountNumber: '123456784321',
        ifscCode: 'HDFC0001234',
      );
      final created = await repo.createBankAccount(createDto);
      expect(client.lastPostPath, '/api/v1/workers/me/bank-accounts');
      expect(created.id, 'acc-2');
      expect(created.isPending, isTrue);

      // 3. Update
      client.mockPutResponse = {
        'id': 'acc-2',
        'accountHolderName': 'Ramesh Kumar Updated',
        'bankName': 'HDFC Bank',
        'accountNumberMasked': '••••••••4321',
        'ifscCode': 'HDFC0001234',
        'verificationStatus': 'PENDING',
        'isPrimary': true,
      };
      final updated = await repo.updateBankAccount(
        'acc-2',
        const UpdateWorkerBankAccountDto(isPrimary: true),
      );
      expect(client.lastPutPath, '/api/v1/workers/me/bank-accounts/acc-2');
      expect(updated.isPrimary, isTrue);

      // 4. Delete
      client.mockDeleteResponse = {};
      await repo.deleteBankAccount('acc-2');
      expect(client.lastDeletePath, '/api/v1/workers/me/bank-accounts/acc-2');
    });
  });

  group('Track 3: Earnings Analytics Contract & Category Mapping', () {
    test('WalletAnalyticsResponse parses period, daily earnings, and categories', () {
      final json = {
        'period': 'THIS_MONTH',
        'from': '2026-11-01',
        'to': '2026-11-30',
        'currency': 'INR',
        'totalEarningsMinor': 450000,
        'completedShiftsCount': 6,
        'dailyEarnings': [
          {'date': '2026-11-04', 'earningsMinor': 150000, 'shiftsCount': 2},
          {'date': '2026-11-05', 'earningsMinor': 300000, 'shiftsCount': 4},
        ],
        'categoryBreakdown': [
          {
            'categoryCode': 'HOUSE_MAID',
            'categoryName': 'House Cleaning',
            'earningsMinor': 300000,
            'completedShiftsCount': 4,
            'percentage': 66.67,
          },
          {
            'categoryCode': 'COOK',
            'categoryName': 'Cooking & Meal Prep',
            'earningsMinor': 150000,
            'completedShiftsCount': 2,
            'percentage': 33.33,
          },
        ],
      };

      final response = WalletAnalyticsResponse.fromJson(json);

      expect(response.totalEarningsRupees, 4500.0);
      expect(response.completedShiftsCount, 6);
      expect(response.dailyEarnings.length, 2);
      expect(response.dailyEarnings[0].earningsRupees, 1500.0);
      expect(response.categoryBreakdown.length, 2);
      expect(response.categoryBreakdown[0].displayLabel, 'House Cleaning');
      expect(response.categoryBreakdown[1].displayLabel, 'Cooking & Meal Prep');
    });

    test('CategoryEarningsItem maps all required system categories accurately', () {
      expect(CategoryEarningsItem.resolveCategoryLabel('HOUSE_MAID'), 'House Cleaning');
      expect(CategoryEarningsItem.resolveCategoryLabel('COOK'), 'Cooking & Meal Prep');
      expect(CategoryEarningsItem.resolveCategoryLabel('DRIVER'), 'Family Driver');
      expect(CategoryEarningsItem.resolveCategoryLabel('BABYSITTER'), 'Child Supervision');
      expect(CategoryEarningsItem.resolveCategoryLabel('ELDERLY_CARE_HELPER'), 'Elderly Care');
      expect(CategoryEarningsItem.resolveCategoryLabel('CLEANING_HELPER'), 'Cleaning Helper');
    });

    test('EarningsRepositoryImpl.getWalletAnalytics transmits period and date ranges', () async {
      final client = _MockApiClient();
      client.mockGetResponse = {
        'period': 'CUSTOM',
        'from': '2026-11-01',
        'to': '2026-11-15',
        'currency': 'INR',
        'totalEarningsMinor': 200000,
        'completedShiftsCount': 3,
        'dailyEarnings': [],
        'categoryBreakdown': [],
      };

      final repo = EarningsRepositoryImpl(apiClient: client);
      await repo.getWalletAnalytics(
        period: 'CUSTOM',
        from: '2026-11-01',
        to: '2026-11-15',
      );

      expect(client.lastGetPath, '/api/v1/workers/me/wallet/analytics');
      expect(client.lastGetQueryParams?['period'], 'CUSTOM');
      expect(client.lastGetQueryParams?['from'], '2026-11-01');
      expect(client.lastGetQueryParams?['to'], '2026-11-15');
    });
  });

  group('Track 4: Wallet Transactions Ledger', () {
    test('WalletLedgerTransactionModel parses ledger data and identifies credit vs debit', () {
      final creditJson = {
        'id': 'tx-101',
        'amountMinor': 120000,
        'currency': 'INR',
        'type': 'CREDIT',
        'status': 'SETTLED',
        'description': 'Booking wage payout for BK-123',
        'referenceType': 'BOOKING_PAYOUT',
        'referenceId': 'bk-123',
        'createdAt': '2026-11-05T14:30:00Z',
      };

      final debitJson = {
        'id': 'tx-102',
        'amountMinor': 50000,
        'currency': 'INR',
        'type': 'DEBIT',
        'status': 'SETTLED',
        'description': 'Withdrawal payout to HDFC',
        'referenceType': 'WITHDRAWAL',
        'referenceId': 'wd-89',
        'createdAt': '2026-11-06T09:00:00Z',
      };

      final creditTxn = WalletLedgerTransactionModel.fromJson(creditJson);
      final debitTxn = WalletLedgerTransactionModel.fromJson(debitJson);

      expect(creditTxn.isCredit, isTrue);
      expect(creditTxn.isDebit, isFalse);
      expect(creditTxn.amountRupees, 1200.0);
      expect(creditTxn.isSettled, isTrue);

      expect(debitTxn.isDebit, isTrue);
      expect(debitTxn.amountRupees, 500.0);
    });

    test('EarningsRepositoryImpl.getWalletTransactions sends pagination and filter parameters', () async {
      final client = _MockApiClient();
      client.mockGetResponse = {
        'data': [
          {
            'id': 'tx-1',
            'amountMinor': 80000,
            'currency': 'INR',
            'type': 'CREDIT',
            'status': 'SETTLED',
            'description': 'Shift wage',
            'referenceType': 'SHIFT',
            'createdAt': '2026-11-05T10:00:00Z',
          }
        ],
        'meta': {'page': 1, 'limit': 20, 'total': 1},
      };

      final repo = EarningsRepositoryImpl(apiClient: client);
      final page = await repo.getWalletTransactions(
        page: 2,
        limit: 10,
        type: 'CREDIT',
        status: 'SETTLED',
      );

      expect(client.lastGetPath, '/api/v1/workers/me/wallet/transactions');
      expect(client.lastGetQueryParams?['page'], 2);
      expect(client.lastGetQueryParams?['limit'], 10);
      expect(client.lastGetQueryParams?['type'], 'CREDIT');
      expect(client.lastGetQueryParams?['status'], 'SETTLED');
      expect(page.data.length, 1);
    });
  });

  group('Track 5: Withdrawal Requests Contract & Idempotency', () {
    test('CreateWithdrawalDto serializes amountMinor in integer paise and idempotencyKey', () {
      const dto = CreateWithdrawalDto(
        amountMinor: 25000,
        bankAccountId: 'bank-acc-uuid-1',
        idempotencyKey: 'req-wd-test-12345',
      );

      final json = dto.toJson();
      expect(json['amountMinor'], 25000);
      expect(json['bankAccountId'], 'bank-acc-uuid-1');
      expect(json['idempotencyKey'], 'req-wd-test-12345');
    });

    test('WithdrawalRecordModel maps statuses without prematurely claiming PAID', () {
      final requestedJson = {
        'id': 'wd-1',
        'amountMinor': 15000,
        'currency': 'INR',
        'status': 'REQUESTED',
        'bankAccountId': 'acc-1',
        'bankAccountMasked': 'State Bank of India (••••••••9012)',
        'failureReason': null,
        'requestedAt': '2026-11-06T11:00:00Z',
        'processedAt': null,
      };

      final record = WithdrawalRecordModel.fromJson(requestedJson);
      expect(record.isRequested, isTrue);
      expect(record.isPaid, isFalse);
      expect(record.displayStatus, 'Withdrawal Requested');
      expect(record.amountRupees, 150.0);
    });

    test('EarningsRepositoryImpl.requestWithdrawal calls POST /api/v1/workers/me/wallet/withdrawals', () async {
      final client = _MockApiClient();
      client.mockPostResponse = {
        'id': 'wd-res-1',
        'amountMinor': 20000,
        'currency': 'INR',
        'status': 'REQUESTED',
        'bankAccountId': 'acc-1',
        'bankAccountMasked': '••••••••9012',
        'failureReason': null,
        'requestedAt': '2026-11-06T12:00:00Z',
        'processedAt': null,
      };

      final repo = EarningsRepositoryImpl(apiClient: client);
      final resp = await repo.requestWithdrawal(
        const CreateWithdrawalDto(
          amountMinor: 20000,
          bankAccountId: 'acc-1',
          idempotencyKey: 'test-idemp-1',
        ),
      );

      expect(client.lastPostPath, '/api/v1/workers/me/wallet/withdrawals');
      expect(client.lastPostBody['amountMinor'], 20000);
      expect(resp.isRequested, isTrue);
    });
  });

  group('Track 6: Payout History & Details Inspection', () {
    test('EarningsRepositoryImpl.listPayouts and getPayout hit live payout endpoints', () async {
      final client = _MockApiClient();
      final repo = EarningsRepositoryImpl(apiClient: client);

      // List payouts
      client.mockGetResponse = {
        'data': [
          {
            'id': 'payout-1',
            'amountMinor': 30000,
            'currency': 'INR',
            'status': 'PAID',
            'bankAccountId': 'acc-1',
            'bankAccountMasked': '••••••••9012',
            'failureReason': null,
            'requestedAt': '2026-11-05T10:00:00Z',
            'processedAt': '2026-11-05T12:00:00Z',
          }
        ],
        'meta': {'page': 1, 'limit': 20, 'total': 1},
      };

      final page = await repo.listPayouts(status: 'PAID');
      expect(client.lastGetPath, '/api/v1/workers/me/wallet/payouts');
      expect(client.lastGetQueryParams?['status'], 'PAID');
      expect(page.data.first.isPaid, isTrue);

      // Get payout detail
      client.mockGetResponse = {
        'id': 'payout-1',
        'amountMinor': 30000,
        'currency': 'INR',
        'status': 'PAID',
        'bankAccountId': 'acc-1',
        'bankAccountMasked': '••••••••9012',
        'failureReason': null,
        'requestedAt': '2026-11-05T10:00:00Z',
        'processedAt': '2026-11-05T12:00:00Z',
      };

      final detail = await repo.getPayout('payout-1');
      expect(client.lastGetPath, '/api/v1/workers/me/wallet/payouts/payout-1');
      expect(detail.id, 'payout-1');
    });
  });

  group('Track 7: Date of Birth and Gender Registration Integration', () {
    test('WorkerProfileModel correctly parses and serializes dateOfBirth and gender', () {
      final json = {
        'id': 'w-99',
        'name': 'Sunita Devi',
        'mobile': '+919876543210',
        'dateOfBirth': '1995-08-15',
        'gender': 'FEMALE',
      };

      final model = WorkerProfileModel.fromJson(json);
      expect(model.name, 'Sunita Devi');
      expect(model.dateOfBirth, '1995-08-15');
      expect(model.gender, 'FEMALE');

      final output = model.toJson();
      expect(output['dateOfBirth'], '1995-08-15');
      expect(output['gender'], 'FEMALE');
    });

    test('OnboardingNotifier maps gender UI labels to backend contract uppercase enums', () {
      expect(OnboardingNotifier.mapGenderToBackend('Female'), 'FEMALE');
      expect(OnboardingNotifier.mapGenderToBackend('Male'), 'MALE');
      expect(OnboardingNotifier.mapGenderToBackend('Other'), 'OTHER');
      expect(OnboardingNotifier.mapGenderToBackend('Prefer not to say'), 'PREFER_NOT_TO_SAY');

      // Round-trip back to UI labels
      expect(OnboardingNotifier.mapGenderFromBackend('FEMALE'), 'Female');
      expect(OnboardingNotifier.mapGenderFromBackend('MALE'), 'Male');
      expect(OnboardingNotifier.mapGenderFromBackend('OTHER'), 'Other');
      expect(OnboardingNotifier.mapGenderFromBackend('PREFER_NOT_TO_SAY'), 'Prefer not to say');
    });
  });
}
