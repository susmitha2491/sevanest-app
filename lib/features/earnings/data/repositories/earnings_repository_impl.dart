import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/bank_account_entity.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_analytics_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_summary_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_transaction_item_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/withdrawal_models.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/worker_earnings_view_model.dart';
import 'package:sevanest_worker_app/features/earnings/domain/repositories/earnings_repository.dart';

final earningsRepositoryProvider = Provider<EarningsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return EarningsRepositoryImpl(apiClient: apiClient);
});

class EarningsRepositoryImpl implements EarningsRepository {
  final ApiClient apiClient;

  EarningsRepositoryImpl({required this.apiClient});

  @override
  Future<WorkerEarningsViewModel> getEarnings({int page = 1, int limit = 20}) async {
    final response = await apiClient.get(
      '/api/v1/workers/me/earnings',
      queryParams: {
        'page': page,
        'limit': limit,
      },
      requiresAuth: true,
    );

    if (response is Map<String, dynamic>) {
      return WorkerEarningsViewModel.fromJson(response);
    }
    return const WorkerEarningsViewModel();
  }

  @override
  Future<WalletSummaryModel> getWalletSummary() async {
    try {
      final response = await apiClient.get(
        '/api/v1/workers/me/wallet/summary',
        requiresAuth: true,
      );

      if (response is Map<String, dynamic>) {
        final json = (response['data'] is Map<String, dynamic>)
            ? response['data'] as Map<String, dynamic>
            : response;
        return WalletSummaryModel.fromJson(json);
      }
    } catch (_) {
      // Gracefully handles 404 or backend startup delays
    }
    return const WalletSummaryModel();
  }

  @override
  Future<List<WorkerBankAccountModel>> listBankAccounts() async {
    final response = await apiClient.get(
      '/api/v1/workers/me/bank-accounts',
      requiresAuth: true,
    );

    if (response is List) {
      return response
          .whereType<Map<String, dynamic>>()
          .map(WorkerBankAccountModel.fromJson)
          .toList();
    } else if (response is Map<String, dynamic>) {
      final dataList = response['data'] ?? response['items'];
      if (dataList is List) {
        return dataList
            .whereType<Map<String, dynamic>>()
            .map(WorkerBankAccountModel.fromJson)
            .toList();
      }
    }
    return const [];
  }

  @override
  Future<WorkerBankAccountModel> createBankAccount(CreateWorkerBankAccountDto dto) async {
    final response = await apiClient.post(
      '/api/v1/workers/me/bank-accounts',
      body: dto.toJson(),
      requiresAuth: true,
    );

    if (response is Map<String, dynamic>) {
      final json = (response['data'] is Map<String, dynamic>)
          ? response['data'] as Map<String, dynamic>
          : response;
      return WorkerBankAccountModel.fromJson(json);
    }
    throw Exception('Failed to parse bank account creation response');
  }

  @override
  Future<WorkerBankAccountModel> updateBankAccount(
    String accountId,
    UpdateWorkerBankAccountDto dto,
  ) async {
    final response = await apiClient.put(
      '/api/v1/workers/me/bank-accounts/$accountId',
      body: dto.toJson(),
      requiresAuth: true,
    );

    if (response is Map<String, dynamic>) {
      final json = (response['data'] is Map<String, dynamic>)
          ? response['data'] as Map<String, dynamic>
          : response;
      return WorkerBankAccountModel.fromJson(json);
    }
    throw Exception('Failed to parse bank account update response');
  }

  @override
  Future<void> deleteBankAccount(String accountId) async {
    await apiClient.delete(
      '/api/v1/workers/me/bank-accounts/$accountId',
      requiresAuth: true,
    );
  }

  @override
  Future<WalletAnalyticsResponse> getWalletAnalytics({
    String period = 'THIS_MONTH',
    String? from,
    String? to,
  }) async {
    final queryParams = <String, dynamic>{'period': period};
    if (from != null && from.isNotEmpty) queryParams['from'] = from;
    if (to != null && to.isNotEmpty) queryParams['to'] = to;

    final response = await apiClient.get(
      '/api/v1/workers/me/wallet/analytics',
      queryParams: queryParams,
      requiresAuth: true,
    );

    if (response is Map<String, dynamic>) {
      final json = (response['data'] is Map<String, dynamic>)
          ? response['data'] as Map<String, dynamic>
          : response;
      return WalletAnalyticsResponse.fromJson(json);
    }
    return const WalletAnalyticsResponse();
  }

  @override
  Future<WalletTransactionPageResponse> getWalletTransactions({
    int page = 1,
    int limit = 20,
    String? type,
    String? status,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'limit': limit,
    };
    if (type != null && type.isNotEmpty && type != 'ALL') {
      queryParams['type'] = type;
    }
    if (status != null && status.isNotEmpty && status != 'ALL') {
      queryParams['status'] = status;
    }

    final response = await apiClient.get(
      '/api/v1/workers/me/wallet/transactions',
      queryParams: queryParams,
      requiresAuth: true,
    );

    if (response is Map<String, dynamic>) {
      return WalletTransactionPageResponse.fromJson(response);
    }
    return const WalletTransactionPageResponse();
  }

  @override
  Future<WithdrawalRecordModel> requestWithdrawal(CreateWithdrawalDto dto) async {
    final response = await apiClient.post(
      '/api/v1/workers/me/wallet/withdrawals',
      body: dto.toJson(),
      requiresAuth: true,
    );

    if (response is Map<String, dynamic>) {
      final json = (response['data'] is Map<String, dynamic>)
          ? response['data'] as Map<String, dynamic>
          : response;
      return WithdrawalRecordModel.fromJson(json);
    }
    throw Exception('Failed to parse withdrawal response');
  }

  @override
  Future<PayoutPageResponse> listPayouts({
    int page = 1,
    int limit = 20,
    String? status,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'limit': limit,
    };
    if (status != null && status.isNotEmpty && status != 'ALL') {
      queryParams['status'] = status;
    }

    final response = await apiClient.get(
      '/api/v1/workers/me/wallet/payouts',
      queryParams: queryParams,
      requiresAuth: true,
    );

    if (response is Map<String, dynamic>) {
      return PayoutPageResponse.fromJson(response);
    }
    return const PayoutPageResponse();
  }

  @override
  Future<WithdrawalRecordModel> getPayout(String payoutId) async {
    final response = await apiClient.get(
      '/api/v1/workers/me/wallet/payouts/$payoutId',
      requiresAuth: true,
    );

    if (response is Map<String, dynamic>) {
      final json = (response['data'] is Map<String, dynamic>)
          ? response['data'] as Map<String, dynamic>
          : response;
      return WithdrawalRecordModel.fromJson(json);
    }
    throw Exception('Failed to parse payout detail response');
  }
}
