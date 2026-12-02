import 'package:flutter/foundation.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/worker_earnings_view_model.dart';

@immutable
class WalletLedgerTransactionModel {
  final String id;
  final int amountMinor;
  final String currency;
  final String type; // 'CREDIT' | 'DEBIT'
  final String status; // 'PENDING' | 'SETTLED' | 'FAILED' | 'REVERSED'
  final String description;
  final String referenceType;
  final String? referenceId;
  final String createdAt;

  const WalletLedgerTransactionModel({
    required this.id,
    required this.amountMinor,
    this.currency = 'INR',
    required this.type,
    required this.status,
    required this.description,
    required this.referenceType,
    this.referenceId,
    required this.createdAt,
  });

  double get amountRupees => amountMinor / 100.0;
  bool get isCredit => type.toUpperCase() == 'CREDIT';
  bool get isDebit => type.toUpperCase() == 'DEBIT';
  bool get isSettled => status.toUpperCase() == 'SETTLED';
  bool get isPending => status.toUpperCase() == 'PENDING';
  bool get isFailed => status.toUpperCase() == 'FAILED';

  factory WalletLedgerTransactionModel.fromJson(Map<String, dynamic> json) {
    return WalletLedgerTransactionModel(
      id: json['id'] as String? ?? '',
      amountMinor: (json['amountMinor'] as num?)?.toInt() ?? 0,
      currency: json['currency'] as String? ?? 'INR',
      type: (json['type'] as String? ?? 'CREDIT').toUpperCase(),
      status: (json['status'] as String? ?? 'SETTLED').toUpperCase(),
      description: json['description'] as String? ?? '',
      referenceType: json['referenceType'] as String? ?? '',
      referenceId: json['referenceId'] as String?,
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'amountMinor': amountMinor,
    'currency': currency,
    'type': type,
    'status': status,
    'description': description,
    'referenceType': referenceType,
    if (referenceId != null) 'referenceId': referenceId,
    'createdAt': createdAt,
  };
}

@immutable
class WalletTransactionPageResponse {
  final List<WalletLedgerTransactionModel> data;
  final EarningsPageMetaModel meta;

  const WalletTransactionPageResponse({
    this.data = const [],
    this.meta = const EarningsPageMetaModel(),
  });

  factory WalletTransactionPageResponse.fromJson(Map<String, dynamic> json) {
    final list = json['data'] ?? json['items'] ?? json['transactions'];
    return WalletTransactionPageResponse(
      data: (list as List<dynamic>?)
              ?.map((e) => WalletLedgerTransactionModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      meta: json['meta'] is Map<String, dynamic>
          ? EarningsPageMetaModel.fromJson(json['meta'] as Map<String, dynamic>)
          : const EarningsPageMetaModel(),
    );
  }
}

