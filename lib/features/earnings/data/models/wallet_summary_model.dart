import 'package:flutter/foundation.dart';

@immutable
class WalletSummaryModel {
  final int availableBalanceMinor;
  final int pendingEarningsMinor;
  final int totalEarningsMinor;
  final int totalPaidMinor;
  final String currency;
  final String? updatedAt;

  const WalletSummaryModel({
    this.availableBalanceMinor = 0,
    this.pendingEarningsMinor = 0,
    this.totalEarningsMinor = 0,
    this.totalPaidMinor = 0,
    this.currency = 'INR',
    this.updatedAt,
  });

  double get availableBalanceRupees => availableBalanceMinor / 100.0;
  double get pendingEarningsRupees => pendingEarningsMinor / 100.0;
  double get totalEarningsRupees => totalEarningsMinor / 100.0;
  double get totalPaidRupees => totalPaidMinor / 100.0;

  factory WalletSummaryModel.fromJson(Map<String, dynamic> json) {
    int parseMinor(dynamic primary, dynamic fallback) {
      if (primary is num) return primary.toInt();
      if (fallback is num) return fallback.toInt();
      if (primary is String) return int.tryParse(primary) ?? 0;
      if (fallback is String) return int.tryParse(fallback) ?? 0;
      return 0;
    }

    return WalletSummaryModel(
      availableBalanceMinor: parseMinor(json['availableBalanceMinor'], json['availableBalance']),
      pendingEarningsMinor: parseMinor(json['pendingEarningsMinor'], json['pendingEarnings']),
      totalEarningsMinor: parseMinor(json['totalEarningsMinor'], json['totalEarnings']),
      totalPaidMinor: parseMinor(json['totalPaidMinor'], json['totalPaid']),
      currency: json['currency'] as String? ?? 'INR',
      updatedAt: json['updatedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'availableBalanceMinor': availableBalanceMinor,
    'pendingEarningsMinor': pendingEarningsMinor,
    'totalEarningsMinor': totalEarningsMinor,
    'totalPaidMinor': totalPaidMinor,
    'currency': currency,
    if (updatedAt != null) 'updatedAt': updatedAt,
  };

  WalletSummaryModel copyWith({
    int? availableBalanceMinor,
    int? pendingEarningsMinor,
    int? totalEarningsMinor,
    int? totalPaidMinor,
    String? currency,
    String? updatedAt,
  }) {
    return WalletSummaryModel(
      availableBalanceMinor: availableBalanceMinor ?? this.availableBalanceMinor,
      pendingEarningsMinor: pendingEarningsMinor ?? this.pendingEarningsMinor,
      totalEarningsMinor: totalEarningsMinor ?? this.totalEarningsMinor,
      totalPaidMinor: totalPaidMinor ?? this.totalPaidMinor,
      currency: currency ?? this.currency,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

