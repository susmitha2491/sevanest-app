import 'package:flutter/foundation.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/worker_earnings_view_model.dart';

@immutable
class CreateWithdrawalDto {
  final int amountMinor; // Minimum 10000 = ₹100.00
  final String bankAccountId;
  final String idempotencyKey;

  const CreateWithdrawalDto({
    required this.amountMinor,
    required this.bankAccountId,
    required this.idempotencyKey,
  });

  Map<String, dynamic> toJson() => {
    'amountMinor': amountMinor,
    'bankAccountId': bankAccountId,
    'idempotencyKey': idempotencyKey,
  };
}

@immutable
class WithdrawalRecordModel {
  final String id;
  final int amountMinor;
  final String currency;
  final String status; // 'REQUESTED', 'PROCESSING', 'PAID', 'FAILED', 'REJECTED', 'CANCELLED'
  final String bankAccountId;
  final String bankAccountMasked;
  final String? failureReason;
  final String requestedAt;
  final String? processedAt;

  const WithdrawalRecordModel({
    required this.id,
    required this.amountMinor,
    this.currency = 'INR',
    required this.status,
    required this.bankAccountId,
    required this.bankAccountMasked,
    this.failureReason,
    required this.requestedAt,
    this.processedAt,
  });

  double get amountRupees => amountMinor / 100.0;
  bool get isRequested => status.toUpperCase() == 'REQUESTED';
  bool get isProcessing => status.toUpperCase() == 'PROCESSING';
  bool get isPaid => status.toUpperCase() == 'PAID';
  bool get isFailed => status.toUpperCase() == 'FAILED' || status.toUpperCase() == 'REJECTED';
  bool get isCancelled => status.toUpperCase() == 'CANCELLED';

  String get displayStatus {
    switch (status.toUpperCase()) {
      case 'REQUESTED':
        return 'Withdrawal Requested';
      case 'PROCESSING':
        return 'Processing with Bank';
      case 'PAID':
        return 'Paid to Bank';
      case 'FAILED':
        return 'Transfer Failed';
      case 'REJECTED':
        return 'Rejected by Admin';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  factory WithdrawalRecordModel.fromJson(Map<String, dynamic> json) {
    return WithdrawalRecordModel(
      id: json['id'] as String? ?? '',
      amountMinor: (json['amountMinor'] as num?)?.toInt() ?? 0,
      currency: json['currency'] as String? ?? 'INR',
      status: (json['status'] as String? ?? 'REQUESTED').toUpperCase(),
      bankAccountId: json['bankAccountId'] as String? ?? '',
      bankAccountMasked: json['bankAccountMasked'] as String? ?? '',
      failureReason: json['failureReason'] as String?,
      requestedAt: json['requestedAt'] as String? ?? '',
      processedAt: json['processedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'amountMinor': amountMinor,
    'currency': currency,
    'status': status,
    'bankAccountId': bankAccountId,
    'bankAccountMasked': bankAccountMasked,
    if (failureReason != null) 'failureReason': failureReason,
    'requestedAt': requestedAt,
    if (processedAt != null) 'processedAt': processedAt,
  };
}

@immutable
class PayoutPageResponse {
  final List<WithdrawalRecordModel> data;
  final EarningsPageMetaModel meta;

  const PayoutPageResponse({
    this.data = const [],
    this.meta = const EarningsPageMetaModel(),
  });

  factory PayoutPageResponse.fromJson(Map<String, dynamic> json) {
    return PayoutPageResponse(
      data: (json['data'] as List<dynamic>?)
              ?.map((e) => WithdrawalRecordModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      meta: json['meta'] is Map<String, dynamic>
          ? EarningsPageMetaModel.fromJson(json['meta'] as Map<String, dynamic>)
          : const EarningsPageMetaModel(),
    );
  }
}

