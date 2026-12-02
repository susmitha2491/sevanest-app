import 'package:sevanest_worker_app/features/earnings/data/models/bank_account_entity.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_analytics_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_summary_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_transaction_item_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/withdrawal_models.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/worker_earnings_view_model.dart';

abstract interface class EarningsRepository {
  /// Historical wage payments recorded by platform staff
  Future<WorkerEarningsViewModel> getEarnings({int page = 1, int limit = 20});

  /// Worker wallet summary (available balance, pending earnings, total earnings, total paid)
  Future<WalletSummaryModel> getWalletSummary();

  /// List saved bank accounts
  Future<List<WorkerBankAccountModel>> listBankAccounts();

  /// Create / link a new bank account
  Future<WorkerBankAccountModel> createBankAccount(CreateWorkerBankAccountDto dto);

  /// Update bank account details
  Future<WorkerBankAccountModel> updateBankAccount(
    String accountId,
    UpdateWorkerBankAccountDto dto,
  );

  /// Soft-delete a bank account
  Future<void> deleteBankAccount(String accountId);

  /// Analytics with period filters or custom range
  Future<WalletAnalyticsResponse> getWalletAnalytics({
    String period = 'THIS_MONTH',
    String? from,
    String? to,
  });

  /// Dedicated wallet ledger transactions
  Future<WalletTransactionPageResponse> getWalletTransactions({
    int page = 1,
    int limit = 20,
    String? type,
    String? status,
  });

  /// Request a withdrawal to a linked bank account
  Future<WithdrawalRecordModel> requestWithdrawal(CreateWithdrawalDto dto);

  /// List payout requests
  Future<PayoutPageResponse> listPayouts({
    int page = 1,
    int limit = 20,
    String? status,
  });

  /// Get single payout detail
  Future<WithdrawalRecordModel> getPayout(String payoutId);
}
