import 'package:flutter/foundation.dart';

@immutable
class WagePaymentViewModel {
  final String id;
  final String bookingId;
  final int amountMinor;
  final String currency;
  final String periodLabel;
  final String method;
  final String referenceText;
  final String recordedAt;

  const WagePaymentViewModel({
    required this.id,
    required this.bookingId,
    required this.amountMinor,
    required this.currency,
    required this.periodLabel,
    required this.method,
    required this.referenceText,
    required this.recordedAt,
  });

  double get amountRupees => amountMinor / 100.0;

  factory WagePaymentViewModel.fromJson(Map<String, dynamic> json) {
    return WagePaymentViewModel(
      id: json['id'] as String? ?? '',
      bookingId: json['bookingId'] as String? ?? '',
      amountMinor: (json['amountMinor'] as num?)?.toInt() ?? 0,
      currency: json['currency'] as String? ?? 'INR',
      periodLabel: json['periodLabel'] as String? ?? '',
      method: json['method'] as String? ?? 'BANK_TRANSFER',
      referenceText: json['referenceText'] as String? ?? '',
      recordedAt: json['recordedAt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'bookingId': bookingId,
    'amountMinor': amountMinor,
    'currency': currency,
    'periodLabel': periodLabel,
    'method': method,
    'referenceText': referenceText,
    'recordedAt': recordedAt,
  };
}

@immutable
class EarningsTotalsViewModel {
  final String currency;
  final int amountMinor;
  final int paymentCount;

  const EarningsTotalsViewModel({
    this.currency = 'INR',
    this.amountMinor = 0,
    this.paymentCount = 0,
  });

  double get totalRupees => amountMinor / 100.0;

  factory EarningsTotalsViewModel.fromJson(Map<String, dynamic> json) {
    return EarningsTotalsViewModel(
      currency: json['currency'] as String? ?? 'INR',
      amountMinor: (json['amountMinor'] as num?)?.toInt() ?? 0,
      paymentCount: (json['paymentCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'currency': currency,
    'amountMinor': amountMinor,
    'paymentCount': paymentCount,
  };
}

@immutable
class EarningsPageMetaModel {
  final int page;
  final int limit;
  final int total;

  const EarningsPageMetaModel({
    this.page = 1,
    this.limit = 20,
    this.total = 0,
  });

  factory EarningsPageMetaModel.fromJson(Map<String, dynamic> json) {
    return EarningsPageMetaModel(
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'page': page,
    'limit': limit,
    'total': total,
  };
}

@immutable
class WorkerEarningsViewModel {
  final List<WagePaymentViewModel> data;
  final EarningsPageMetaModel meta;
  final EarningsTotalsViewModel totals;

  const WorkerEarningsViewModel({
    this.data = const [],
    this.meta = const EarningsPageMetaModel(),
    this.totals = const EarningsTotalsViewModel(),
  });

  factory WorkerEarningsViewModel.fromJson(Map<String, dynamic> json) {
    final list = json['data'];
    return WorkerEarningsViewModel(
      data: list is List
          ? list
              .map((e) => WagePaymentViewModel.fromJson(e as Map<String, dynamic>))
              .toList()
          : const [],
      meta: json['meta'] is Map<String, dynamic>
          ? EarningsPageMetaModel.fromJson(json['meta'] as Map<String, dynamic>)
          : const EarningsPageMetaModel(),
      totals: json['totals'] is Map<String, dynamic>
          ? EarningsTotalsViewModel.fromJson(json['totals'] as Map<String, dynamic>)
          : const EarningsTotalsViewModel(),
    );
  }

  Map<String, dynamic> toJson() => {
    'data': data.map((e) => e.toJson()).toList(),
    'meta': meta.toJson(),
    'totals': totals.toJson(),
  };
}

